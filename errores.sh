#!/bin/bash
# errores.sh  -  guarda los errores del sistema en un archivo que dura un ano.
#
# Lo corre el timer pi-errores todos los dias y a los tres minutos de cada
# arranque. Uso a mano:  ./errores.sh [carpeta]
#
# POR QUE EXISTE
#   El journal guarda un mes y se recorta por tamano, y los logs de texto son
#   ruido casi todos. Lo que vale la pena conservar mucho tiempo es poco:
#   los errores y los arranques. Eso es lo que no estaba el dia que la mini PC
#   quedo sin servicios despues de un corte de luz.
#
# QUE GUARDA, un archivo por mes (AAAA-MM.log)
#   - una marca por cada arranque, con la ultima linea que dejo el arranque
#     anterior. Si fue un corte de luz, esa linea es la hora del corte.
#   - los mensajes de prioridad "error" o peor, sin repetir los de la corrida
#     anterior (se acuerda de donde quedo con un cursor).
#
# QUE NO USA: logrotate. Fue justamente logrotate el que se murio en silencio
# en marzo (docs/MANTENIMIENTO.md). Esto se recorta solo, con find.
set -u

DEST="${1:-/var/lib/pi-errores}"
CONSERVAR_DIAS="${ERRORES_DIAS:-400}"

mkdir -p "$DEST" || exit 1
archivo="$DEST/$(date +%Y-%m).log"
cursor="$DEST/cursor"
arranque_guardado="$DEST/ultimo-arranque"
arranque_actual=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)

# Arranque nuevo: se anota cuando empezo y como termino el anterior.
if [ -n "$arranque_actual" ] && [ "$arranque_actual" != "$(cat "$arranque_guardado" 2>/dev/null)" ]; then
    inicio=$(uptime -s 2>/dev/null)
    # La ultima linea del arranque anterior. Se busca por su identificador, que
    # esta guardado de la corrida anterior, y no con "journalctl -b -1": cuando
    # el journal tiene archivos viejos o con la hora corrida, -b -1 puede
    # senalar al arranque actual y mentir sobre la hora del corte.
    anterior_id=$(cat "$arranque_guardado" 2>/dev/null | tr -d '-')
    if [ -n "$anterior_id" ]; then
        anterior=$(journalctl _BOOT_ID="$anterior_id" -n 1 -o short-iso --no-pager -q 2>/dev/null)
    else
        anterior=$(journalctl -b -1 -n 1 -o short-iso --no-pager -q 2>/dev/null | grep -v '^-- ')
    fi
    {
        echo "=== ARRANQUE  $inicio  ==="
        # Solo vale si es anterior a este arranque; si no, mejor decir que no se sabe.
        t_ant=$(date -d "${anterior%% *}" +%s 2>/dev/null)
        t_ini=$(date -d "$inicio" +%s 2>/dev/null)
        if [ -n "$anterior" ] && [ -n "$t_ant" ] && [ -n "$t_ini" ] && [ "$t_ant" -lt "$t_ini" ]; then
            echo "    el arranque anterior termino con:  $anterior"
        else
            echo "    (no se pudo saber como termino el arranque anterior)"
        fi
    } >> "$archivo"
    echo "$arranque_actual" > "$arranque_guardado"
fi

# Errores nuevos desde la ultima corrida. Se descarta el ruido conocido, que
# es del firmware o se repite en cada arranque y no dice nada:
#   - ACPI ... Error: avisos del BIOS de la mini PC, inofensivos.
#   - "Failed to suspend device" / "hub ...: activate": el hub USB del disco
#     reintentando; el fallo real ("device not accepting address") si se guarda.
#
# Lo que queda se COLAPSA: el mismo mensaje (ignorando numeros) se guarda una
# sola vez por corrida y al final se anota cuantas veces mas se repitio y hasta
# cuando. Sin esto, un driver de WiFi con problemas escribio 52.000 lineas
# identicas en un mes, y las pocas que importaban quedaban enterradas.
#
# Cada linea va al archivo del mes que dice su propia fecha, asi la primera
# corrida (que recorre todo el journal) no mete meses viejos en el actual.
journalctl -p err --cursor-file="$cursor" -o short-iso --no-pager -q 2>/dev/null \
    | grep -vE 'ACPI (BIOS )?Error|usb [0-9.-]+: Failed to suspend device|hub [0-9.-]+:1\.0: activate' \
    | awk -v dest="$DEST" '
        {
            msg = $0; sub(/^[^ ]+ [^ ]+ /, "", msg)
            clave = msg; gsub(/[0-9]+/, "#", clave)
            mes = substr($1, 1, 7)
            if (!(clave in cuenta)) { cuenta[clave] = 1; print $0 >> (dest "/" mes ".log"); next }
            cuenta[clave]++; ultimo[clave] = $1; ejemplo[clave] = msg
        }
        END {
            for (c in cuenta) if (cuenta[c] > 1)
                printf "    ^ %d veces mas hasta %s: %s\n", cuenta[c] - 1, ultimo[c], substr(ejemplo[c], 1, 110) >> (dest "/" substr(ultimo[c], 1, 7) ".log")
        }'

# Vence a los 400 dias por defecto (un ano y un poco, para cruzar una fecha).
find "$DEST" -maxdepth 1 -name '20??-??.log' -mtime +"$CONSERVAR_DIAS" -delete 2>/dev/null

exit 0
