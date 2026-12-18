#!/bin/bash
# lib/logs.sh  -  cuanto duran los logs y que se guarda mas tiempo.
#
# Lo cargan instalador.sh y diagnostico.sh despues de lib/comun.sh, de donde
# sale _instalar_si_cambio. No se ejecuta solo.
#
# LA IDEA, en dos niveles segun el valor de cada log
#
#   Ruido (el journal completo):  un mes y un tope de 500 MB, el que llegue
#       primero. Alcanza para diagnosticar algo de esta semana.
#   Valioso (errores y arranques): un ano, en /var/lib/pi-errores. Pesa unos
#       pocos MB porque guarda solo los errores y una marca por arranque.
#
# Pi-hole ya rota solo su log de consultas cada dia y guarda cinco
# (/etc/logrotate.d/pihole), y Caddy rota el suyo. No se tocan.
#
# POR QUE NO log2ram: en un SSD sobra, y encima los logs recientes viven en RAM,
# asi que un corte de luz se lleva justo los que explican el corte. Mas aun:
# cuando el log de un dia supera el espacio que se le dio, log2ram deja de
# volcar a disco sin avisar, y los logs de semanas viven solo en RAM.

# Instala el tope del journal y el archivo de errores. Se puede correr las
# veces que quieras: solo toca lo que cambio.
logs_aplicar() {
    local cambio=0

    _instalar_si_cambio "$REPO/systemd/pi-errores.service" /etc/systemd/system/pi-errores.service && cambio=1
    _instalar_si_cambio "$REPO/systemd/pi-errores.timer"   /etc/systemd/system/pi-errores.timer   && cambio=1
    chmod +x "$REPO/errores.sh" 2>/dev/null
    [ "$cambio" = "1" ] && sudo systemctl daemon-reload >/dev/null 2>&1
    sudo systemctl enable --now pi-errores.timer >/dev/null 2>&1 || return 1

    # ORDEN IMPORTANTE: primero se archivan los errores y recien despues se
    # pone el tope de un mes al journal. La primera corrida recorre todo el
    # journal que haya, y el tope borra lo mas viejo en cuanto se aplica: si
    # fuera al reves, los errores de hace mas de un mes se perderian justo al
    # instalar lo que sirve para no perderlos.
    # Si el archivo falla, no se aplica el tope y no se pierde nada.
    sudo systemctl start pi-errores.service >/dev/null 2>&1 || return 1

    sudo mkdir -p /etc/systemd/journald.conf.d || return 1
    if _instalar_si_cambio "$REPO/systemd/journald-pi-services.conf" \
            /etc/systemd/journald.conf.d/pi-services.conf; then
        # journald lee su configuracion solo al arrancar.
        sudo systemctl restart systemd-journald >/dev/null 2>&1
    fi
    return 0
}

# Verdadero si el tope del journal y el archivo de errores estan puestos.
logs_aplicados() {
    [ -f /etc/systemd/journald.conf.d/pi-services.conf ] \
        && systemctl is-enabled pi-errores.timer >/dev/null 2>&1
}
