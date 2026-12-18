# Índice

Punto de entrada del repositorio. Desde acá llegás a cualquier cosa sin tener que recorrer carpetas.

---

## Empezar de cero

Instalá el sistema operativo, entrá por SSH, cloná el repo y corré:

```bash
./instalador.sh
```

**Dónde corre.** El proyecto nació en una **Raspberry Pi 5** con Raspberry Pi OS Lite de 64 bits, y también corre en una **máquina x86_64 con Ubuntu Server**. El instalador detecta la diferencia donde importa: `log2ram` solo tiene sentido si arrancás desde una microSD, y te pregunta antes de instalarlo.

Buena parte de esta documentación explica decisiones tomadas en la Pi, y las menciones a "la tarjeta" hay que leerlas en ese contexto: son ciertas ahí y no aplican si arrancás desde un disco.

Te muestra el estado de cada módulo, elegís cuáles querés (y hasta qué servicios sueltos dentro de cada uno), te pide los datos que necesita explicándote de dónde sacarlos, y levanta todo. Lo que no tengas a mano lo salteás y al final te dice exactamente qué quedó sin completar.

**Podés volver a correrlo cuando quieras** para sumar un módulo, completar un dato que salteaste o levantar un servicio que dejaste apagado. Detecta lo que ya funciona y no lo toca.

Cómo funciona por dentro: [INSTALADOR.md](INSTALADOR.md).

Si preferís entender antes de ejecutar, o hacerlo a mano:

| Para | Documento |
|---|---|
| Entender qué es cada cosa y por qué | [ARQUITECTURA.md](ARQUITECTURA.md) |
| Levantar, bajar y diagnosticar | [OPERACION.md](OPERACION.md) |
| Configurar cada servicio | el README de cada uno, abajo |
| Acceso remoto | [../TAILSCALE.md](../TAILSCALE.md) |
| Que no se vuelva a romper | [MANTENIMIENTO.md](MANTENIMIENTO.md) |
| Diagnosticar un problema | `pi estado`, explicado en [DIAGNOSTICO.md](DIAGNOSTICO.md) |
| Respaldos y logs | la sección de acá abajo |

## El comando `pi`

Todo lo de esta máquina, desde cualquier carpeta y sin acordarte de qué script era cuál.

```bash
pi              # cómo está la casa, y qué podés hacer
pi estado       # qué anda, qué no, y por qué
pi instalar     # agregar o completar servicios
pi movil        # las apps del celular, con sus datos
pi avisos       # el feed de eventos y los avisos al celular
pi respaldo     # guardar lo irrecuperable
pi actualizar   # qué hay de nuevo, y actualizarlo
pi seguridad    # firewall y fail2ban
pi puerto       # el puerto de torrents: ver cómo está y cambiarlo
```

No duplica lógica: resuelve dónde vive el repo, elige el script de siempre y le pasa los argumentos tal cual, así que `pi avisos --probar` **es** `./avisos.sh --probar`. Todo lo que aprenda cualquiera de esos scripts queda disponible ahí sin tocar nada.

`pi` a secas **no corre un diagnóstico nuevo**: lee el que el timer dejó en `/run` y te dice de cuándo es. Un diagnóstico completo tarda unos doce segundos, y el comando que uno tipea apenas entra tiene que contestar ya.

Lo instala el instalador como un enlace en `/usr/local/bin`, temprano en el flujo para que siga estando aunque la instalación se corte. Es un enlace y no una copia, así un `git pull` actualiza también el comando.

Hay además tres subcomandos internos que no salen en `pi ayuda` porque no son para tipear: `pi renovar-https` (lo llama el timer `pi-cert`), `pi renovar-puerto` (lo llama `pi-upnp`) y `pi aplicar-red-torrent` (lo llama `pi-torrent-red` al arrancar). Son los únicos que cargan las librerías en vez de delegar en un script. `pi remontar-das` sí sale en la ayuda, porque también se tipea: lo llama el timer `pi-das` cada minuto y vuelve a montar el DAS si el disco se cortó.

## Uso diario

Después de un reinicio **no hay nada que hacer**: Pi-hole y Tailscale son servicios del sistema y arrancan solos, y los contenedores tienen `restart: unless-stopped`.

Si igual querés levantar todo a mano, es un solo comando:

```bash
cd ~/pi-services && docker compose up -d
```

---

## Los servicios

Todo entra por Caddy en `http://<nombre>.pi` (puertos 80 y 443). Las únicas excepciones son Jellyfin (8096 y 7359/udp) y Seerr (5055), que tienen login propio y se publican porque las apps de tele conectan por IP, y el puerto de torrents de qBittorrent, que viene cerrado (ver [TORRENTS.md](TORRENTS.md)). La tabla completa de puertos, en [ARQUITECTURA.md](ARQUITECTURA.md#los-puertos-publicados).

### Red y acceso

| Servicio | URL | Qué hace | Documentación |
|---|---|---|---|
| Pi-hole | `pihole.pi` | DNS de la red y bloqueo de publicidad. Resuelve los nombres `*.pi` | nativo, no está en este repo |
| Caddy | interno | Proxy inverso: todo el tráfico HTTP entra por acá | [../caddy/README.md](../caddy/README.md) |
| Tailscale | interno | Acceso remoto sin abrir puertos | [../TAILSCALE.md](../TAILSCALE.md) |

### Panel y monitoreo

| Servicio | URL | Qué hace | Documentación |
|---|---|---|---|
| Homepage | `homepage.pi` | Panel de inicio con enlaces a todo | [../homepage/README.md](../homepage/README.md) |
| Grafana | `grafana.pi` | Tableros de métricas | [../monitoring/README.md](../monitoring/README.md) |
| Prometheus | `prometheus.pi` | Recolección y almacenamiento de métricas | [../monitoring/README.md](../monitoring/README.md) |

### Lectura

| Servicio | URL | Qué hace | Documentación |
|---|---|---|---|
| FreshRSS | `freshrss.pi` | Lector de RSS | [../news/README.md](../news/README.md) |
| Wallabag | `wallabag.pi` | Guardar artículos para leer después | [../news/wallabag/README.md](../news/wallabag/README.md) |
| News Filter | `news.pi` | Filtra noticias por palabras clave | [../news/README.md](../news/README.md) |

### Datos personales

| Servicio | URL | Qué hace | Documentación |
|---|---|---|---|
| Fitbit Exporter | `fitbit.pi` | Baja tus datos de salud de Fitbit | [../fitbit-exporter/README.md](../fitbit-exporter/README.md) |
| Finance Tracker | `finance.pi` | Lee los mails del banco y arma tus finanzas | [../finance/finance-tracker/README.md](../finance/finance-tracker/README.md) |

### Multimedia

| Servicio | URL | Qué hace | Documentación |
|---|---|---|---|
| Jellyfin | `jellyfin.pi` | Servidor multimedia | [../media/README.md](../media/README.md) |
| Seerr | `seerr.pi` | Pedir películas y series: buscás, apretás un botón y aparece | [../media/README.md](../media/README.md) |
| Radarr | `radarr.pi` | Automatiza películas | [../media/README.md](../media/README.md) |
| Sonarr | `sonarr.pi` | Automatiza series, con temporadas y calendario | [../media/README.md](../media/README.md) |
| Prowlarr | `prowlarr.pi` | Gestor de indexers | [../media/README.md](../media/README.md) |
| Bazarr | `bazarr.pi` | Subtítulos automáticos | [../media/README.md](../media/README.md) |
| Recyclarr | interno | Elige el mejor release según la guía de TRaSH, y se actualiza solo | [../media/README.md](../media/README.md) |
| qBittorrent | `qbit.pi` | Cliente de descargas | [../media/README.md](../media/README.md) |

### Casa

| Servicio | URL | Qué hace | Documentación |
|---|---|---|---|
| Home Assistant | `casa.pi` | Automatizar luces, sensores y enchufes de la casa | [../home/README.md](../home/README.md) |

### Infraestructura interna

| Servicio | Qué hace | Documentación |
|---|---|---|
| Ofelia | Programador de tareas de todos los contenedores | [../ofelia/README.md](../ofelia/README.md) |
| FlareSolverr | Resuelve el Cloudflare de los indexers que lo usan. Solo le habla Prowlarr, sin interfaz | [../media/README.md](../media/README.md) |
| Node Exporter | Métricas del sistema para Prometheus | [../monitoring/README.md](../monitoring/README.md) |
| Pi-hole Exporter | Métricas de Pi-hole para Prometheus | [../monitoring/README.md](../monitoring/README.md) |

### Fuera de servicio

| Servicio | Qué hacía | Documentación |
|---|---|---|
| Calibre | Biblioteca de libros. Se desinstaló el 20 de agosto de 2026 | [../calibre/README.md](../calibre/README.md) |

---

## Desde el celular

Todo se puede usar desde el navegador, pero para el día a día conviene tener las apps. Instalarlas nunca fue el problema: el problema es que cada una pide una dirección y una clave distinta, guardadas en cinco lugares distintos y ninguna a la vista.

```bash
./movil.sh           # te va preguntando de a una, como en el instalador
./movil.sh --todo    # todos los datos de una, sin preguntar
```

Te ofrece solo las apps que sirven para lo que tenés **corriendo**, te dice para qué sirve cada una y, si la querés, te muestra los datos ya resueltos: la clave de Radarr sale de su XML, la de Bazarr de su YAML, la de Seerr de su JSON, la de Pi-hole del `.env` de monitoring. Nunca se copian a ningún lado, se leen en el momento. Las ocho apps que conoce: la homepage como app, Home Assistant, Jellyfin, ntfy, Helmarr (solo iOS), Pi-hole Remote (solo iOS), Wallabag y un lector de RSS para FreshRSS.

Después pregunta si te quedó funcionando y lo anota con la fecha en `datos/movil-estado`. Con eso la próxima corrida no te vuelve a ofrecer lo que ya tenés andando, y lo que quedó a medias se vuelve a ofrecer solo. Si insistís con una que figura como lista, te dice de cuándo es esa anotación.

El instalador ofrece esto mismo al terminar, justo después de decirte las direcciones de cada servicio.

**Siempre el nombre, nunca la IP con el puerto.** Las direcciones que te da van por Caddy, en el puerto 80 y con el nombre `.pi`. La IP con el puerto interno es lo que dice cualquier tutorial de internet y lo que **no** funciona acá: esos puertos están cerrados a la red de casa a propósito, y el síntoma de equivocarse es un tiempo de espera agotado que parece culpa de la app. Las excepciones son Jellyfin (`IP:8096`) y Seerr (`IP:5055`), que sí se publican para las apps de tele.

---

## Lo que corre solo

Hay varias cosas que pasan sin que las pidas, y están acá porque son justamente las que uno olvida que existen hasta que las necesita. Unas corren siempre (el diagnóstico cada hora, el feed, el respaldo y Recyclarr), otras dependen de lo que hayas elegido (los avisos al celular, el certificado HTTPS, el permiso UPnP) y hay una tarea de arranque que no es periódica (`pi-torrent-red`).

Las instala y las programa el instalador, salvo el límite a los logs de Docker, que hoy hay que poner a mano (ver más abajo). Los horarios salen de [`ajustes.conf`](../ajustes.conf), un solo archivo, y no de las unidades de systemd. Los timers son `pi-estado`, `pi-respaldo`, `pi-media` (solo con avisos), `pi-cert` (solo con HTTPS), `pi-upnp` (solo con UPnP) y `pi-das` (solo si hay un DAS configurado); se ven con `systemctl list-timers 'pi-*'`.

### Avisos al celular

Este **se elige**: es el módulo `Avisos` del menú del instalador, y no algo que pasa solo. Es lo único del repo que manda algo fuera de tu casa (los títulos pasan por ntfy.sh), así que se pregunta antes de crear nada.

Si lo activás: cada hora el diagnóstico revisa todo y, **si algo cambió de estado**, te llega una notificación al teléfono. Si no cambió nada, silencio. Son dos canales, `alertas` (suena, casi nunca habla) y `media` (silencioso, avisa cuando una película o una serie está lista).

```bash
./avisos.sh --canales     # los pasos para suscribirte, con tus nombres
./avisos.sh --probar      # una prueba a cada canal
./avisos.sh --apagar      # dejar de recibirlos, sin borrar los canales
```

Todo el detalle en [AVISOS.md](AVISOS.md).

### Feed de eventos

Lo que no merece interrumpirte pero sí recordarse: el respaldo que salió bien, la revisión de discos, las importaciones de anoche. En **`http://eventos.pi`** o con `./avisos.sh`.

No hay ningún servicio detrás: Caddy sirve una página estática y un archivo de texto que escribe el diagnóstico.

### Respaldo diario

| | |
|---|---|
| Qué corre | [`respaldo.sh`](../respaldo.sh) |
| Cuándo | todos los días a las **04:00** |
| Quién lo dispara | el timer `pi-respaldo` ([`systemd/`](../systemd/)) |
| Dónde deja el archivo | **`~/respaldos`** en la Pi, guarda los últimos 7 |
| Cuánto pesa | unos pocos megas como mucho |

Guarda lo irrecuperable y nada más: los `.env` con contraseñas y claves, los tokens de OAuth, y las bases de datos de cada servicio, incluidas las que viven dentro de los volúmenes de Docker.

```bash
systemctl list-timers pi-respaldo        # cuándo corre la próxima
cd ~/pi-services && ./respaldo.sh        # uno ahora mismo
cd ~/pi-services && ./respaldo.sh --listar   # qué capturaría
```

**Falta un paso que es tuyo:** bajarte una copia. Mientras viva en el mismo disco que lo generó, no es un respaldo.

```bash
scp jlussich@192.168.68.66:~/respaldos/pi-respaldo-*.tar.gz .
```

Adentro de cada `.tar.gz` hay un `MANIFIESTO.txt` con los pasos de restauración. El detalle completo está en [OPERACION.md](OPERACION.md).

### Renovación del certificado HTTPS

Si tu tailnet tiene los certificados habilitados, el instalador deja HTTPS de verdad en `https://<tu-máquina>.ts.net`, con candado y sin advertencias. El certificado lo emite Tailscale (es de Let's Encrypt), dura 90 días, y el timer `pi-cert` lo renueva los domingos.

Caddy se recarga **solo si el certificado cambió**, comparando su huella. Como Tailscale devuelve el mismo mientras le quede validez, la mayoría de las semanas no pasa nada, que es lo correcto.

**Lo que resuelve y lo que no.** El certificado vale para **un** nombre, el de la máquina en la tailnet. Los `.pi` de la red de casa siguen en HTTP, y no hay forma de arreglarlo: `.pi` no es un dominio real y ninguna autoridad puede firmarlo. Hacerlo con una autoridad propia obligaría a instalar su certificado raíz en cada teléfono, tele y computadora, y en el dispositivo que no la tenga ese servicio pasaría de "sin candado" a "sitio peligroso", que es peor. El detalle está en [../TAILSCALE.md](../TAILSCALE.md).

### Aviso al entrar por SSH

Cada hora corre el diagnóstico y deja el resultado en `/run`, que es RAM. Cuando entrás por SSH, si hay algo mal te lo muestra; si está todo bien, no molesta. Lo dispara el timer `pi-estado`, el mismo que manda los avisos y publica las métricas.

### Renovación del permiso UPnP

Solo si elegiste abrir el puerto de torrents por UPnP. `pi-upnp.timer` le renueva al router el permiso del puerto 6881 cada media hora (el permiso dura una). Si elegís cerrado u otra opción, el instalador lo desactiva. Ver [TORRENTS.md](TORRENTS.md).

### Recuperación del DAS si el disco se corta

Solo si hay un conjunto mergerfs en el `fstab`. `pi-das.timer` revisa cada minuto que el DAS siga bien montado; si el enclosure se desconectó y volvió (con otro nombre, que es lo que hace un disco USB), para lo que lo usa, lo monta bien, verifica y lo levanta de nuevo. Si no queda usable, no levanta nada. La revisión sana tarda menos de 50 milisegundos y no escribe nada. A diferencia de los demás, este horario no sale de `ajustes.conf`: un minuto es lo que hace que un corte dure poco. Ver [../media/DAS.md](../media/DAS.md#si-el-disco-se-desconecta).

### Aislamiento de qBittorrent al arrancar

Las reglas de iptables que le cierran a qBittorrent el acceso a la red local no sobreviven a un reinicio. `pi-torrent-red.service` las vuelve a poner en cada arranque, **después** de Docker (antes la cadena `DOCKER-USER` no existe), y se repite sola si Docker se reinicia. No tiene horario: es una tarea de arranque. Ver [TORRENTS.md](TORRENTS.md).

### Calidad de las descargas (Recyclarr)

Todos los días a las 5, después del respaldo, Recyclarr lee la guía de TRaSH y se la aplica al perfil Perfeccionista de Radarr y Sonarr: qué grupos preferir, cuáles descartar, qué HDR es real. No es un timer de systemd sino un contenedor con su propio programador (`CRON_SCHEDULE` en `media/docker-compose.yml`). Lo que hace y lo que no toca, en [../media/README.md](../media/README.md#recyclarr-la-guía-de-trash-aplicada-sola).

### Límite a los logs (se aplica a mano)

Docker guarda los logs de cada contenedor **sin ningún límite de fábrica**. Un contenedor en bucle de reinicio puede escribir toda la noche y llenar el disco, y un disco lleno corrompe bases de datos al escribir.

El límite está escrito en [`docker/daemon.json`](../docker/daemon.json): 5 MB por archivo, 3 archivos, o sea 15 MB por contenedor y unos 360 MB de techo entre los 24. **Pero el instalador no lo copia**: hay que ponerlo a mano (`sudo cp docker/daemon.json /etc/docker/daemon.json && sudo systemctl restart docker`) y recrear los contenedores para que lo tomen. El tope del journal de systemd (un mes y 500 MB) sí lo pone el instalador: ver [Cuánto duran los logs](MANTENIMIENTO.md#cuánto-duran-los-logs).

El porqué y los detalles, en [../docker/README.md](../docker/README.md).

```bash
du -sh /var/lib/docker/containers    # cuánto ocupan hoy
journalctl --disk-usage              # y el journal
```

---

## Documentos por tema

### Operación

- [OPERACION.md](OPERACION.md): levantar, bajar, actualizar (y qué versión corre cada cosa), ver logs, backups
- [DIAGNOSTICO.md](DIAGNOSTICO.md): qué revisa `pi estado`, qué arregla, y cómo se calcula el score
- [ARQUITECTURA.md](ARQUITECTURA.md): cómo encaja todo, decisiones de diseño y por qué
- [AVISOS.md](AVISOS.md): notificaciones al celular, feed de eventos, métricas propias y el score de salud

### Multimedia

- [../media/README.md](../media/README.md): el stack completo y su configuración paso a paso
- [TORRENTS.md](TORRENTS.md): el puerto de torrents: abrirlo o no, qué implica, y cómo queda aislado qBittorrent
- [../media/DAS.md](../media/DAS.md): los dos discos unidos con mergerfs
- [../media/JELLYFIN-PLUGINS.md](../media/JELLYFIN-PLUGINS.md): plugins, cuáles son nativos y cuáles no
- [PLAN-MEDIA.md](PLAN-MEDIA.md): plan de implementación, con el orden y las dependencias

### Casa

- [../home/README.md](../home/README.md): Home Assistant, por qué es el único en la red del host y qué deja hecho el instalador

### Mantenimiento

- [MANTENIMIENTO.md](MANTENIMIENTO.md): salud del Pi, corrupción de la SD, backups y endurecimiento
- [INCIDENTE-2026-08-20.md](INCIDENTE-2026-08-20.md): qué pasó el 20 de agosto de 2026, la causa raíz y todo lo que se reparó

---

## Dónde está cada cosa

```
pi-services/
├── docs/                      ← estás acá
├── docker-compose.yml         ← agrega todos los servicios con include
├── setup-security.sh          ← UFW y fail2ban
├── TAILSCALE.md
│
├── respaldo.sh                ← respaldo diario de lo irrecuperable
├── diagnostico.sh             ← que anda, que no, y por que
├── avisos.sh                  ← el feed de eventos y los avisos al celular
├── movil.sh                   ← las apps del celular, con sus datos
├── actualizar.sh              ← que hay de nuevo, y actualizarlo con criterio
├── pi                         ← el comando que engloba todo lo de arriba
├── ajustes.conf               ← horarios y umbrales, el unico lugar donde se tocan
├── lib/comun.sh               ← lo que el instalador y el diagnostico saben en comun
├── lib/avisos.sh              ← las cuatro salidas de un hallazgo
├── lib/movil.sh               ← el catalogo de apps y de donde sale cada clave
├── lib/jellyfin_plugins.sh    ← la seleccion de plugins y como se instalan
├── lib/actualizar.sh          ← comparar huellas contra lo publicado
├── lib/https.sh               ← el certificado de Tailscale y su renovacion
├── lib/discos.sh              ← preparar el disco del DAS: formatear, montar, mergerfs
├── lib/das_cortes.sh          ← volver a montar el DAS solo si el disco se corta (`pi remontar-das`)
├── lib/torrents.sh            ← el puerto de torrents: red aparte, firewall, UPnP y `pi puerto`
├── lib/indexers.sh            ← los indexers de Prowlarr que el instalador ofrece, explicados
├── lib/subtitulos.sh          ← los proveedores de subtitulos de Bazarr que el instalador ofrece
├── motd/                      ← el aviso al entrar por SSH, si hay algo mal
├── systemd/                   ← los timers y tareas de arranque (pi-upnp solo si elegís UPnP; pi-torrent-red aísla a qBittorrent; pi-das vuelve a montar el DAS si el disco se corta), que instala el instalador
├── docker/                    ← daemon.json, el limite a los logs (se aplica a mano)
├── datos/                     ← se genera sola, no se versiona: feed, estado de los avisos, metricas lentas
│
├── caddy/                     ← proxy inverso, la puerta de entrada
├── homepage/                  ← panel de inicio
├── monitoring/                ← Prometheus, Grafana y exporters
├── media/                     ← Jellyfin, Seerr, Radarr, Sonarr, Prowlarr, Bazarr, qBittorrent, Recyclarr
│   └── recyclarr/             ← qué formatos de la guía de TRaSH se aplican, y por qué
├── home/                      ← Home Assistant, la automatizacion de la casa
├── news/                      ← FreshRSS, Wallabag, news-filter
├── finance/                   ← lector de mails del banco
├── fitbit-exporter/           ← datos de salud
├── ofelia/                    ← programador de tareas
├── calibre/                   ← fuera de servicio desde el 20/8/2026
```

Cada carpeta de servicio sigue el mismo patrón:

```
<servicio>/
├── docker-compose.yml
├── .env                       ← nunca se versiona
├── .env.example               ← plantilla con las variables que hacen falta
└── README.md                  ← qué hace y cómo configurarlo
```

Si abrís una carpeta que no conocés, el `README.md` de adentro te dice todo. Si querés saber qué variables necesita, mirá el `.env.example`.
