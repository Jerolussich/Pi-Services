#!/bin/bash
# ==============================================================================
#  lib/das_cortes.sh  ·  Que el DAS se recupere solo cuando el disco se corta
#
#  No se ejecuta solo: lo carga comun.sh, y `pi remontar-das` lo carga solo.
#
#  QUE PASA CUANDO EL ENCLOSURE SE DESCONECTA
#
#  Un disco USB que se corta un segundo -un cable, un corte de energia del
#  enclosure, alguien que lo toca- desaparece del sistema y vuelve con OTRO
#  nombre: era sdb, ahora es sdc. Lo que quedaba montado seguia apuntando a
#  sdb1, que ya no existe, y el sintoma era una trampa:
#
#    - el montaje de /mnt/das se caia, y la carpeta quedaba como una carpeta
#      comun en la tarjeta del sistema;
#    - /mnt/disk1 seguia "montado" sobre un disco muerto, con errores de
#      lectura en cada acceso;
#    - los contenedores conservaban su montaje viejo, asi que Jellyfin veia la
#      biblioteca vacia y las descargas fallaban;
#    - el diagnostico decia "no hay disco externo conectado", que es
#      justamente lo que NO pasaba: el disco estaba enchufado y sano.
#
#  Y el disco no volvia solo: hacia falta desmontar lo viejo, montarlo de nuevo
#  y reiniciar a mano lo que lo usaba.
#
#  QUE HACE ESTO
#
#  Mira si el montaje quedo apuntando a un disco que ya no existe. Si el disco
#  esta de vuelta, para lo que lo usa, lo monta bien, verifica, y lo levanta.
#  Si todavia no volvio, espera: no hay nada que arreglar hasta que vuelva.
#
#  LA REGLA QUE IMPORTA: si despues de montar el DAS no esta usable, los
#  contenedores NO se levantan. Un qBittorrent que arranca sin el disco escribe
#  las descargas en la tarjeta del sistema hasta llenarla, y una tarjeta llena
#  es lo que corrompe el sistema de archivos. Parado es el estado seguro.
#
#  Las funciones de arriba (das_roto y las que usa) no dependen de nada: las
#  carga el timer cada minuto sin pagar el costo de cargar el instalador entero.
# ==============================================================================

# Los discos del conjunto, tal como los declara el fstab: "punto uuid" por linea.
das_ramas() {
    awk '$1 ~ /^UUID=/ && $2 ~ /^\/mnt\/disk[0-9]+$/ { sub(/^UUID=/, "", $1); print $2, $1 }' \
        /etc/fstab 2>/dev/null
}

# Donde se junta todo, segun el fstab. Es la verdad de lo que se monta, mas que
# DAS_ROOT: aquel es lo que ven los contenedores, este es lo que hay que armar.
das_raiz_fstab() {
    awk '$3 == "fuse.mergerfs" { print $2; exit }' /etc/fstab 2>/dev/null
}

# En que estado esta un disco del conjunto:
#
#   ok          montado, y es el disco que debe ser
#   sinmontar   el disco esta, pero nadie lo monto
#   renombrado  esta montado desde un nombre que ya no es el suyo (sdb -> sdc)
#   roto        montado, pero el sistema de archivos se apago por un error
#   ausente     el disco no esta conectado ahora mismo
#
# Se pregunta por UUID y no por nombre: el nombre es justo lo que cambia.
das_rama_estado() {
    local punto="$1" uuid="$2" real="" fuente opciones
    [ -e "/dev/disk/by-uuid/$uuid" ] && real=$(readlink -f "/dev/disk/by-uuid/$uuid" 2>/dev/null)
    fuente=$(findmnt -rno SOURCE "$punto" 2>/dev/null)

    if [ -z "$fuente" ]; then
        [ -n "$real" ] && echo "sinmontar" || echo "ausente"
        return 0
    fi

    # Montado desde un nodo que ya no existe: el disco se fue.
    if [ ! -b "$fuente" ]; then
        [ -n "$real" ] && echo "renombrado" || echo "ausente"
        return 0
    fi
    if [ -n "$real" ] && [ "$fuente" != "$real" ]; then
        echo "renombrado"
        return 0
    fi

    # ext4 marca "shutdown" cuando deja de confiar en el disco. Con el mismo
    # nombre y todo, ya no sirve para nada hasta volver a montarlo.
    opciones=$(findmnt -rno OPTIONS "$punto" 2>/dev/null)
    case ",$opciones," in
        *,shutdown,*) echo "roto"; return 0 ;;
    esac
    echo "ok"
}

# Los problemas del DAS, uno por linea con el formato "estado punto".
# Sin salida = todo bien. Tambien cuenta como problema que el conjunto no este
# montado cuando los discos si lo estan.
das_problemas() {
    local punto uuid est raiz salida=""
    raiz=$(das_raiz_fstab)
    [ -n "$raiz" ] || return 0     # sin DAS configurado no hay nada que vigilar

    while read -r punto uuid; do
        [ -n "$punto" ] || continue
        est=$(das_rama_estado "$punto" "$uuid")
        [ "$est" = "ok" ] || salida+="$est $punto"$'\n'
    done < <(das_ramas)

    if [ -z "$salida" ] && ! mountpoint -q "$raiz" 2>/dev/null; then
        salida="sinconjunto $raiz"$'\n'
    fi
    printf '%s' "$salida"
}

das_roto() { [ -n "$(das_problemas)" ]; }

# El DAS esta configurado en este equipo (hay conjunto en el fstab).
das_configurado() { [ -n "$(das_raiz_fstab)" ]; }

# ── Los contenedores que usan el DAS ──────────────────────────────────────────

# Solo los que lo tienen montado: tocar a los demas seria parar servicios que
# no tienen nada que ver con el disco.
das_contenedores_que_lo_usan() {
    local raiz="$1" n
    $DOCKER ps --format '{{.Names}}' 2>/dev/null | while read -r n; do
        $DOCKER inspect "$n" --format '{{range .Mounts}}{{.Source}}{{"\n"}}{{end}}' 2>/dev/null \
            | grep -q "^${raiz}\(/\|\$\)" && echo "$n"
    done
}

# ── Recuperarlo ───────────────────────────────────────────────────────────────

# Monta un punto del fstab por su unidad de systemd (mnt-das.mount) y no con
# `mount` a secas.
#
# Con `mount`, mergerfs queda como hijo del proceso que lo lanzo, o sea dentro
# del servicio pi-das. Ese servicio es un oneshot, y cuando termina systemd
# mata todo lo que quedo en su cgroup: mergerfs incluido. /mnt/das se
# desmontaba solo unos segundos despues de "arreglarse", el timer lo veia roto
# al minuto siguiente, lo volvia a montar, y asi en bucle, reiniciando
# Jellyfin, Radarr, Sonarr, qBittorrent y el resto cada minuto.
#
# Pasaba solo desde el timer: las pruebas a mano, por SSH, no tienen ese
# servicio alrededor, y ahi mergerfs sobrevive. Por eso no se vio antes.
#
# Con la unidad, mergerfs pertenece a mnt-das.mount, que vive aparte. El mount
# a secas queda de respaldo por si la unidad no existe.
das_montar_punto() {
    local punto="$1" unidad
    unidad=$(systemd-escape -p --suffix=mount "$punto" 2>/dev/null)
    [ -n "$unidad" ] && sudo systemctl start "$unidad" >/dev/null 2>&1
    findmnt -rn "$punto" >/dev/null 2>&1 || sudo mount "$punto" >/dev/null 2>&1
}

# das_remontar [--silencioso] [--forzar]
#
# Con --silencioso no dice nada si el DAS esta bien (es lo que usa el timer, una
# vez por minuto). Sin eso, tambien avisa que esta bien.
#
# Con --forzar lo remonta aunque este bien. Sirve para probar todo el camino sin
# desenchufar nada, y para refrescar a los contenedores si alguna vez quedaron
# mirando un montaje viejo. Cuesta un par de minutos sin multimedia.
das_remontar() {
    local silencioso=0 forzar=0 raiz probs punto uuid usan lock est a ahora registro recientes
    for a in "$@"; do
        case "$a" in
            --silencioso) silencioso=1 ;;
            --forzar)     forzar=1 ;;
        esac
    done

    raiz=$(das_raiz_fstab)
    if [ -z "$raiz" ]; then
        [ "$silencioso" = "1" ] || aviso "No hay un DAS configurado en este equipo (no hay conjunto mergerfs en el fstab)."
        return 0
    fi

    # Un solo remontaje a la vez. Si el timer y alguien a mano coinciden, el
    # segundo no debe desmontar lo que el primero esta montando.
    mkdir -p /run/pi-services 2>/dev/null
    lock=/run/pi-services/das.lock
    exec 9>"$lock" 2>/dev/null || lock=""
    if [ -n "$lock" ] && ! flock -n 9; then
        [ "$silencioso" = "1" ] || info "Ya hay otro remontaje en curso."
        return 0
    fi

    probs=$(das_problemas)
    [ -z "$probs" ] && [ "$forzar" = "1" ] && probs="forzado $raiz"
    if [ -z "$probs" ]; then
        rm -f /run/pi-services/das-ausente /run/pi-services/das-freno 2>/dev/null
        [ "$silencioso" = "1" ] || ok "El DAS esta bien: $raiz montado, $(df -h --output=avail "$raiz" 2>/dev/null | tail -1 | tr -d ' ') libres."
        return 0
    fi

    # El disco no esta: no hay nada que remontar todavia. Se anota una sola vez
    # para que el feed no se llene con una linea por minuto mientras tanto.
    if grep -q '^ausente ' <<<"$probs"; then
        if [ ! -e /run/pi-services/das-ausente ]; then
            : > /run/pi-services/das-ausente
            evento "disco" "El disco del DAS se desconecto. Espero a que vuelva para montarlo."
            notificar mal "El disco del DAS se desconecto" "Reconectalo y se monta solo en un minuto. Mientras tanto no hay peliculas ni descargas."
        fi
        if [ "$silencioso" != "1" ]; then
            aviso "El disco no esta conectado ahora mismo."
            info "Cuando vuelva a aparecer se monta solo, o corre de nuevo: ${B}pi remontar-das${N}"
        fi
        return 0
    fi

    # El disco volvio pero USB todavia esta asentandose, y el sistema crea
    # los nombres de a poco. Esperar un momento y confirmar que el problema
    # sigue: remontar a mitad de eso es pelear con el sistema.
    [ "$silencioso" = "1" ] && sleep 15
    probs=$(das_problemas)
    [ -z "$probs" ] && [ "$forzar" = "1" ] && probs="forzado $raiz"
    [ -n "$probs" ] || return 0

    # Freno. Si ya remonto tres veces en diez minutos y sigue "roto", una cuarta
    # no lo arregla: cada vuelta para y reinicia los contenedores, y repetirlo
    # cada minuto es peor que el problema. Se detiene, avisa una vez, y espera a
    # que alguien mire. A mano (--forzar) no frena.
    ahora=$(date +%s)
    registro=/run/pi-services/das-remontes
    if [ "$forzar" != "1" ]; then
        recientes=$(awk -v lim=$((ahora - 600)) '$1 > lim' "$registro" 2>/dev/null | wc -l)
        if [ "${recientes:-0}" -ge 3 ]; then
            if [ ! -e /run/pi-services/das-freno ]; then
                : > /run/pi-services/das-freno
                evento "disco" "El DAS se remonto 3 veces en 10 minutos y sigue fallando. Dejo de insistir."
                notificar mal "El DAS no se estabiliza" "Lo remonte 3 veces en 10 minutos y se vuelve a caer. Dejo de insistir para no reiniciar todo en bucle. Mira: pi remontar-das"
            fi
            [ "$silencioso" = "1" ] || aviso "Ya lo remonte 3 veces en 10 minutos y sigue fallando; no insisto. Mira ${B}sudo dmesg | tail${N}, y para forzarlo: ${B}pi remontar-das --forzar${N}"
            return 1
        fi
    fi
    echo "$ahora" >> "$registro" 2>/dev/null

    [ "$silencioso" = "1" ] || {
        aviso "El montaje del DAS quedo apuntando a un disco que ya no existe:"
        while read -r est punto; do [ -n "$est" ] && info "$punto  ($est)"; done <<<"$probs"
    }

    usan=$(das_contenedores_que_lo_usan "$raiz" | tr '\n' ' ')
    evento "disco" "El DAS se habia cortado. Lo vuelvo a montar y reinicio: ${usan:-nada}"

    [ "$silencioso" = "1" ] || [ -z "$usan" ] || info "Paro lo que lo usa: $usan"
    # shellcheck disable=SC2086
    [ -z "$usan" ] || timeout 180 $DOCKER stop $usan >/dev/null 2>&1

    # De arriba hacia abajo: primero el conjunto, despues los discos. Con -l
    # como segunda opcion, que suelta el montaje aunque algo lo tenga ocupado
    # (un disco muerto deja procesos colgados que impiden el desmontaje normal).
    if mountpoint -q "$raiz" 2>/dev/null; then
        sudo umount "$raiz" 2>/dev/null || sudo umount -l "$raiz" 2>/dev/null
    fi
    while read -r punto uuid; do
        [ -n "$punto" ] || continue
        if findmnt -rno SOURCE "$punto" >/dev/null 2>&1; then
            sudo umount "$punto" 2>/dev/null || sudo umount -l "$punto" 2>/dev/null
        fi
    done < <(das_ramas)
    sleep 2

    # Montarlo de nuevo, por UUID, tal como lo dice el fstab.
    while read -r punto uuid; do
        [ -n "$punto" ] || continue
        das_montar_punto "$punto"
    done < <(das_ramas)
    das_montar_punto "$raiz"

    # Verificar antes de levantar nada. Esto es lo que impide que qBittorrent
    # arranque y llene la tarjeta del sistema.
    if [ -n "$(das_problemas)" ] || ! mountpoint -q "$raiz" 2>/dev/null || ! ls "$raiz" >/dev/null 2>&1; then
        notificar mal "No pude volver a montar el DAS" "Quedo parado lo que lo usa, a proposito. Mira: pi remontar-das"
        evento "disco" "No pude volver a montar el DAS. Dejo parado lo que lo usa para que no escriba en la tarjeta."
        falla "No quedo montado. No levanto los contenedores: escribirian en la tarjeta del sistema."
        info "Paro: ${usan:-nada}"
        info "Revisa con ${B}pi estado${N} y con ${B}sudo dmesg | tail${N}"
        return 1
    fi

    # shellcheck disable=SC2086
    [ -z "$usan" ] || $DOCKER start $usan >/dev/null 2>&1
    rm -f /run/pi-services/das-ausente /run/pi-services/das-freno 2>/dev/null

    evento "disco" "DAS montado de nuevo en $raiz."
    notificar bien "El DAS volvio" "Se desconecto y lo monte de nuevo. Reinicie: ${usan:-nada}."
    ok "DAS montado de nuevo en $raiz, $(df -h --output=avail "$raiz" 2>/dev/null | tail -1 | tr -d ' ') libres."
    [ -z "$usan" ] || info "Levantados de nuevo: $usan"
    return 0
}
