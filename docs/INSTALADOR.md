# El instalador

`instalador.sh` levanta el Pi por módulos. No es un script lineal: mira el estado real del equipo y se adapta a lo que ya está hecho.

<table>
  <tr>
    <td width="50%" align="center"><img src="img/instalador-menu.png" alt="El menú: qué anda, qué falta y qué querés instalar" width="100%"><br><sub>El menú: qué anda, qué falta y qué querés instalar</sub></td>
    <td width="50%" align="center"><img src="img/instalador-puerto.png" alt="Una decisión de seguridad, explicada antes de preguntar" width="100%"><br><sub>Una decisión de seguridad, explicada antes de preguntar</sub></td>
  </tr>
</table>

```bash
cd ~/pi-services && ./instalador.sh
```

---

## La idea

Un script de instalación común te obliga a decidir todo de entrada y correrlo de una sola vez. Este funciona distinto: **podés instalar dos módulos hoy y volver en un mes a sumar un tercero.** Detecta lo que ya funciona, no lo repite, y solo te pide los datos que le falten.

Tampoco te hace copiar y pegar comandos. Si necesita una contraseña o un token, te lo pide en el momento y te explica de dónde sacarlo. Y si no lo tenés a mano, apretás Enter, el módulo se instala igual, y al final te dice con precisión qué quedó sin completar.

Y no se queda en levantar contenedores: **también los configura**. Deja a Jellyfin con tu usuario y sus dos bibliotecas, a Radarr y Sonarr apuntando a sus carpetas y hablando con qBittorrent, a Prowlarr enlazado con los dos, y a Seerr listo para que pidas una película con un botón. Hasta te crea las cuentas de FreshRSS y Wallabag. Todo eso antes de que abras el navegador por primera vez.

---

## Los pasos

### 0. Antes de empezar

Comprueba cinco cosas **antes de hacerte contestar nada**: `sudo`, espacio libre, memoria, salida a internet y que el reloj esté sincronizado.

No están ahí por prolijidad. Ninguna de las cinco rompe nada en el momento: rompen mucho más adelante y con un error que no se parece a la causa.

| Si falta | Cuándo lo notarías |
|---|---|
| Internet | la primera imagen de Docker falla, diez minutos después de que contestaste todas las preguntas |
| Espacio | las imágenes se bajan a medias y dejan capas escritas por la mitad, que después rompen contenedores de formas difíciles de rastrear |
| Reloj en hora | fallan certificados y APIs que firman por tiempo, y el error te habla de TLS |

La salida a internet se prueba con **HTTPS contra el mismo servidor del que sale Docker**, no con un `ping`: una red puede tener ICMP abierto y HTTPS bloqueado, y el ping te diría que todo está bien.

**Solo aborta por lo que hace imposible seguir** (sin `sudo`, sin internet, sin espacio). La memoria justa y el reloj desincronizado se avisan y la instalación sigue: es tu máquina y sabés cosas que el script no. Y cuando aborta, muestra igual el resultado de los cinco, para que veas de una todo lo que falta en vez de arreglar uno y volver a chocar con el siguiente.

Si pasa el chequeo, lo primero que hace, antes de preguntar nada, es dejar el comando `pi` como un enlace en `/usr/local/bin`. Va temprano a propósito: si la instalación se corta a la mitad, el comando ya quedó puesto y se puede usar para ver qué pasó. Es un enlace y no una copia, así un `git pull` actualiza también el comando.

### 1. Diagnóstico

Antes de preguntarte nada, revisa el equipo y clasifica cada módulo en tres estados:

| | Significa |
|---|---|
| **● funcionando** | todos sus contenedores arriba y todos sus datos cargados |
| **◐ incompleto** | levanta pero le falta algo, y te dice qué |
| **○ sin instalar** | no está |

La distinción entre "funcionando" e "incompleto" importa: un módulo puede tener todos sus contenedores corriendo y aun así no servir de nada porque le falta un token. El instalador mira las dos cosas.

Para los módulos de Docker cuenta contenedores efectivamente corriendo. Para los nativos (Pi-hole, Tailscale, firewall) consulta systemd y, en el caso de Pi-hole, hasta cuenta cuántos dominios tiene bloqueados para distinguir "instalado" de "instalado y con listas cargadas".

Y después del resumen te dice **exactamente qué datos faltan**, no solo cuántos, separando dos casos que son muy distintos:

```
━━━ Datos que faltan en lo que ya tenes levantado ━━━

! Estos servicios estan corriendo pero no pueden hacer su trabajo
  hasta que cargues estos datos.

  Datos personales · Fitbit y el lector del banco
     · Token de OAuth de Fitbit
           va en:  fitbit-exporter/tokens.json
           donde:  Se genera autorizando la app con tu cuenta de Fitbit
```

Lo que ya está corriendo y le falta un dato es **lo urgente**: el contenedor está ahí ocupando memoria y sin poder trabajar. Lo que todavía no levantaste es informativo, para que sepas qué te va a pedir si lo elegís.

Esto hace que correr el instalador sirva también solo para preguntar: entrás, mirás qué falta, y salís sin tocar nada dejando el menú en blanco.

**No mira solo variables de entorno.** Algunos servicios necesitan un archivo, no una variable: el token de OAuth de Fitbit, el de Microsoft Graph para el lector del banco, la lista de palabras clave del filtro. Sin contarlos, el instalador reportaría esos módulos como "funcionando" aunque no puedan hacer absolutamente nada, que es la peor forma de mentir.

Y los crea vacíos antes de levantar los contenedores, por una razón concreta: **si Compose monta un archivo que no existe, Docker crea un directorio con ese nombre**. El servicio después nunca puede escribir ahí y falla de una forma bastante difícil de rastrear. Si encuentra uno mal creado, lo corrige.

### 2. Elegís módulos

Un menú numerado con los trece módulos y su estado. Escribís los números separados por espacio, o usás dos atajos:

- **`todo`** para todos
- **`faltantes`** para solo lo incompleto o sin instalar

Si elegís algo que necesita Docker y el sistema base no está, lo agrega solo y te avisa. Lo mismo con Caddy: sin él no entrás a ningún servicio por su nombre, así que si elegiste servicios web te lo suma.

### 3. Elegís servicios sueltos

Acá está la parte fina. Un módulo agrupa varios contenedores, pero **no estás obligado a levantarlos todos**.

Si elegiste el módulo de noticias, te pregunta si querés los cuatro o solo algunos. Te muestra cada uno con lo que hace y si ya está corriendo:

```
  Noticias · FreshRSS, Wallabag y el filtro
     1) ● freshrss              Lector de RSS
     2) ○ wallabag              Guardar articulos para leer despues
     3) ○ news-filter           Filtra noticias por palabras clave
     4) ○ news-filter-ui        Panel para manejar las palabras clave

     Cuales (numeros, o Enter para todos):
```

Y si elegís una combinación que no cierra, te lo dice antes de hacer nada:

```
  ! news-filter necesita: freshrss wallabag
       lee de FreshRSS y guarda en Wallabag
```

No te lo impide, porque quizás los vas a levantar después. Solo te avisa.

Si no te interesa este nivel de detalle, la primera pregunta es "¿levantar todos los servicios de cada módulo?" y con un Enter salteás toda esta sección.

### 4. Pide los datos

Primero completa solo todo lo que puede deducir: rutas del repo, IP, tu usuario y grupo, zona horaria, y genera claves de sesión aleatorias. Eso no te lo pregunta.

Después te pide lo que sí necesita de vos, **de a uno**, y para cada dato te dice tres cosas: qué es, a qué archivo y variable va, y de dónde sacarlo.

```
  [2/3] Ruta de los exports de Fitbit
        modulo: Datos personales · Fitbit y el lector del banco
        archivo: monitoring/.env  ·  variable: FITBIT_EXPORTS_PATH
        La carpeta donde el exporter deja el SQLite que lee Grafana
        valor (Enter para saltear):
```

**Saltear siempre es una opción válida.** Enter y sigue.

#### Una sola contraseña

Las contraseñas no se piden una por una. Se pide **una sola vez, al principio**, y esa misma va a todos lados: la homepage, los paneles propios, y las cuentas que el instalador crea solo en Jellyfin, qBittorrent, Radarr, Sonarr, Prowlarr, Bazarr, Grafana y Pi-hole.

Es a propósito. La versión anterior pedía una contraseña por servicio y era fácil terminar con dos distintas sin darte cuenta: el hash de Caddy generado con una y los paneles con otra. Después no entrabas a la homepage y no había forma de saber por qué.

Si querés una distinta para algún servicio puntual, decís que sí a la pregunta que viene después y te la pide servicio por servicio, con Enter para usar la general en los que no te importe.

Se escriben ocultas y no quedan en el historial. La de Caddy además se convierte en hash bcrypt, con los `$` escapados como `$$`, que es el detalle que hace fallar la autenticación en silencio si se hace a mano.

**Una excepción, y es de qBittorrent, no del instalador:** rechaza contraseñas de menos de 6 caracteres. Si la tuya es más corta y elegiste el módulo de multimedia, te avisa en el momento de elegirla y te deja decidir: cambiarla por una de 6 o más y seguir teniendo una sola, o dejar la corta y ponerle una aparte solo a qBittorrent.

#### El disco del DAS

Si elegiste multimedia, antes de levantar nada el instalador comprueba que `/mnt/das` sea un disco de verdad y no una carpeta de la tarjeta del sistema. Se pregunta **antes** porque preguntada después llega tarde: los contenedores ya estarían arriba y qBittorrent ya podría estar escribiendo en la tarjeta, y una tarjeta llena es lo que la corrompe.

Si el disco no está usable, explica qué implica y ofrece cuatro caminos: preparar el disco que está conectado (lo formatea si hace falta, lo monta y arma el mergerfs; solo aparece si hay uno libre), configurar todo con las descargas en pausa, bajar igual, o no tocar multimedia todavía. Antes de borrar nada pide que escribas `FORMATEAR`. La preparación entera está en [`../media/DAS.md`](../media/DAS.md) y en [`lib/discos.sh`](../lib/discos.sh).

#### El puerto de torrents

Si elegiste multimedia con qBittorrent, el instalador te hace **una pregunta más**, que es de seguridad y no de contraseñas: ¿abrís el puerto 6881 para que otros se conecten a vos?

No lo pregunta a secas. Antes explica en pantalla:

- **qué ganás abriéndolo**: sembrar de verdad y llegar a torrents con pocos seeds. Y aclara lo que *no* cambia: la velocidad de los torrents populares, el espacio, y que el *ratio* solo importa en trackers privados. Ayuda sobre todo a los demás;
- **qué implica**: qBittorrent queda expuesto a internet, y tu IP no queda más visible de lo que ya está cuando descargás;
- **qué queda hecho de todos modos**, lo abras o no (red aparte, permisos recortados, firewall), y lo que ese blindaje no cubre.

Después ofrece tres opciones, y **Enter deja cerrado**:

| | |
|---|---|
| **1** | Cerrado (recomendado). Se descarga igual, casi no se siembra |
| **2** | Abierto, y la mini PC se lo pide al router por UPnP. No tocás el router, pero cualquier aparato de tu red podría pedirle lo mismo |
| **3** | Abierto, con el reenvío creado por vos en el router. El instalador te dice qué puerto y hacia qué IP |

Antes de aceptar la 2 consulta al router **sin cambiarle nada**. Si no contesta por UPnP, o si la IP que reporta es privada o compartida (el proveedor reparte una IP entre varios clientes, y entonces ningún reenvío sirve), no finge: pasa al reenvío manual o lo deja cerrado, y lo dice.

La respuesta queda en `media/.env` y **no se vuelve a preguntar** al correr el instalador de nuevo; para cambiarla está `pi puerto`. Todo el detalle, en [TORRENTS.md](TORRENTS.md).

### 5. Instala

En orden de dependencias. Para cada módulo:

- Si ya funcionaba, no lo toca.
- Si es de Docker, baja las imágenes que falten y levanta **solo** los servicios que elegiste, salteando los que ya estaban arriba. Antes de cada módulo se asegura de que existan las dos redes de Docker que los composes dan por hechas (`pi-services` y `pi-torrent`): si faltara una, el `up` falla recién al final y sin levantar nada. Después de levantar espera a que cada contenedor esté de verdad arriba, y si alguno no llegó dice por qué (en bucle, se cerró solo, nunca arrancó).
- Si es nativo, corre su instalación específica.

Al terminar cada módulo te dice cuántos contenedores quedaron arriba, y si alguno no levantó, cuál fue y con qué comando ver su log.

Con qBittorrent ya arriba, el instalador aplica además lo de [TORRENTS.md](TORRENTS.md): la regla de UFW que lo deja sin acceso al SSH y a los paneles de la máquina, las reglas de iptables que le cierran el router y la red local, el tope de subida, y recrea los contenedores que no tenían el blindaje nuevo (también los deja montando solo la carpeta de descargas). Si elegiste abrirlo, pide el puerto al router (UPnP) y comprueba desde afuera si se ve. Las reglas de iptables se vuelven a poner solas en cada arranque con `pi-torrent-red.service`.

Si elegiste Tailscale, al terminar su instalación el instalador intenta además dejar **HTTPS de verdad** en el nombre de la máquina dentro de la tailnet: si tu cuenta tiene los certificados habilitados emite el certificado, configura Caddy, abre el 443 y programa la renovación; si no los tiene, lo anota como pendiente. Ver [../TAILSCALE.md](../TAILSCALE.md).

### 6. Configura los servicios solo

Levantar un contenedor no alcanza. Jellyfin recién levantado te recibe con un asistente de cinco pantallas, Radarr no sabe dónde guardar las películas, y qBittorrent viene apuntando a una carpeta que en este stack no existe. Todo eso lo hace el instalador antes de que abras el navegador.

Las llamadas salen desde adentro de cada contenedor contra su propio `localhost`, porque casi ninguno publica su puerto al host (las excepciones son Jellyfin, Seerr y el puerto de torrents de qBittorrent). Casi todos traen `curl`; a los que no, el instalador los consulta desde el host por su IP de Docker.

| Servicio | Qué deja hecho |
|---|---|
| **Jellyfin** | Completa el asistente entero, crea tu usuario, arma las bibliotecas de Películas (`/media/movies`) y Series (`/media/tv`), activa VAAPI con lo que el chip sabe hacer de verdad (ver más abajo), te ofrece de a uno los plugins del catálogo oficial y le crea la clave que lee la homepage |
| **qBittorrent** | Lee la contraseña temporal del log, la reemplaza por la tuya, y corrige las rutas de descarga a `/data/downloads` |
| **Radarr** y **Sonarr** | Carpeta raíz (`/data/media/movies` y `/data/media/tv`), hardlinks activados, qBittorrent conectado, y el perfil de calidad **Perfeccionista** |
| **Prowlarr** | Lo enlaza con Radarr y Sonarr, así los indexers que cargues se sincronizan solos a los dos. Da de alta FlareSolverr y te ofrece de a uno una lista corta de indexers |
| **Bazarr** | Lo conecta a Radarr y a Sonarr, le crea el **perfil de idiomas** con Español e Inglés y te ofrece de a uno los proveedores de subtítulos |
| **Seerr** | Crea tu usuario contra Jellyfin, habilita las dos bibliotecas, y conecta Radarr y Sonarr pidiendo con el perfil Perfeccionista |
| **Homepage** | Lee las API keys de Radarr, Sonarr, Prowlarr y Seerr y las escribe en su `.env`, así los recuadros muestran datos en vivo |
| **Grafana** | Le pone la contraseña de admin, así no te pide cambiarla en el primer login |
| **Pi-hole** | Le pone la contraseña del panel y **genera su clave de API** para las métricas |
| **FreshRSS** | Hace el asistente entero, crea tu usuario y **habilita la API con su clave** |
| **Wallabag** | Le cambia la contraseña de fábrica y **le crea el cliente de API** que usa el filtro |
| **Home Assistant** | Deja `configuration.yaml` listo antes del primer arranque, abre su puerto solo para Caddy, **confirma la configuración del proxy** escribiendo su store (la única forma de hacerlo sin navegador), deja el **Bluetooth** del equipo andando si hay adaptador (instala `bluez`, ver [../home/README.md](../home/README.md#que-el-bluetooth-ande)) y, si le dejás crear las cuentas, crea tu usuario `admin` |

#### Antes de nada, te pregunta quién las crea

Cinco servicios traen asistente de bienvenida propio, y el instalador los puede saltear creando la cuenta por su API. Pero eso no siempre es lo que uno quiere: capaz preferís elegir tu propio usuario, o mirar cada pantalla para entender qué estás instalando.

Así que se pregunta, en vez de decidirlo por vos:

```
  Las cuentas de los servicios

    Estos traen su propio asistente de bienvenida, y los puedo saltear
    creando la cuenta por su API:

    · Jellyfin         el asistente de 5 pantallas, tu usuario y las bibliotecas
    · Seerr            el usuario, enlazado al de Jellyfin
    · FreshRSS         el asistente de 4 pantallas y la clave de API
    · Wallabag         la contrasena y el cliente de API
    · Home Assistant   el usuario administrador

    Todas quedan con usuario admin y la contrasena que elegiste.
       Si preferis crearlas vos, las salteo y te las dejo anotadas al final.

    1) Las crea el instalador
    2) Las creo yo, desde el navegador
    3) Elegir servicio por servicio

  ¿Cual? [1]:
```

Solo lista los que efectivamente levantaste, y si elegís crearlas vos, cada una queda anotada como pendiente con su URL. La opción 3 te pregunta uno por uno.

**Una aclaración importante:** esto es sobre *cuentas*, no sobre configuración. Aunque digas que las creás vos, el instalador igual deja andando lo que no es una decisión tuya: las rutas de descarga, los hardlinks, los enlaces entre servicios, el perfil de calidad, y que Home Assistant funcione detrás de Caddy.

#### Las tres cuentas que ya no tenés que crear

Este es el cambio que más se nota. Antes, tres servicios te cortaban la instalación a la mitad: para seguir había que abrir el navegador, crear una cuenta, y volver a pegar un token en un `.env`.

No eran elecciones tuyas. Eran trámites.

| | Antes | Ahora |
|---|---|---|
| **FreshRSS** | asistente de 4 pantallas + crear la clave de API | un comando: `do-install.php` y `create-user.php` con `--api-password` |
| **Wallabag** | cambiar la contraseña + crear el cliente de API a mano | contraseña por su consola, cliente escrito en su base y **comprobado pidiendo un token** |
| **Pi-hole** | pasar el panel a modo Expert y generar una app password | su propia API la genera, el instalador guarda el hash y se queda la clave |

La lista de "datos que te pido después de crear una cuenta" **quedó vacía**. Eran cinco.

Queda una excepción honesta: si FreshRSS **ya estaba instalado**, el instalador no lo toca. Su clave de API se guarda hasheada y no se puede releer ni cambiar desde afuera para un usuario que ya existe, así que en ese caso sigue siendo tuya y te lo dice.

#### Lo que te ofrece de a uno

Hay tres elecciones que eran pasos manuales y ahora se hacen desde el propio instalador, porque lo difícil nunca fue cargarlas sino saber cuál conviene. En los tres casos el catálogo es una lista corta con una línea de para qué sirve cada entrada, **todo lo demás se le pregunta al servicio en el momento** (si existe, si es público o privado, de qué dominio es) y Enter es no:

| Qué | Cuántas ofrece | Dónde vive la lista |
|---|---|---|
| **Indexers de Prowlarr** | 7: 1337x, The Pirate Bay, YTS, EZTV, Nyaa.si, Anime Tosho y SubsPlease | [`lib/indexers.sh`](../lib/indexers.sh) |
| **Proveedores de subtítulos de Bazarr** | 7: OpenSubtitles.com, Subtitulamos.tv, Subtis, subtítulos embebidos, YifySubtitles, Subf2m y SubDL | [`lib/subtitulos.sh`](../lib/subtitulos.sh) |
| **Plugins de Jellyfin** | 10 del catálogo oficial: la intersección entre su selección y lo que el servidor dice tener | [`lib/jellyfin_plugins.sh`](../lib/jellyfin_plugins.sh) |

Los que piden una cuenta (los indexers privados, OpenSubtitles.com, SubDL) te piden los datos, y si no los tenés a mano apretás Enter y queda anotado como pendiente con la dirección donde sacarla: nunca se deja algo activado a medias, que es peor que no tenerlo. Los indexers detrás de Cloudflare reciben solos la etiqueta `flaresolverr`. Los plugins que aceptes se instalan y Jellyfin se reinicia **una sola vez** al final.

#### El perfil de idiomas de Bazarr

Es el paso que más se olvida de todo el stack, y el que peor avisa: sin un perfil de idiomas, Bazarr corre, se ve sano, aparece conectado a Radarr y a Sonarr, y **no baja un solo subtítulo nunca**.

Queda creado con Español e Inglés. Qué idiomas querés es tuyo, así que el instalador te dice dónde cambiarlo en vez de dar por sentado que acertó.

#### El perfil de calidad

Radarr y Sonarr quedan con un perfil llamado **Perfeccionista**, que acepta todas las calidades y tiene el corte arriba de todo con la mejora automática activada. Traducido: agarra lo que haya, y cuando aparece una versión mejor la reemplaza sola.

Quedan afuera **BR-DISK** y **Raw-HD**, que son el disco entero sin comprimir: pesan decenas de gigas y en un Pi 5 obligan a transcodificar.

Al perfil se le suma además un formato personalizado, **Upscaled**, con puntaje `-10000`: rechaza los releases que dicen en el nombre que son reescalados con IA (`upscaled`, `AI`, `Topaz`). Un "4K" reescalado no es 4K, es un 1080p agrandado, y a veces con un HDR inventado. Lo que no atrapa es un reescalado que no lo declare en el título.

No lo escribe a mano. Le pide a cada servicio su propio esquema de calidades con `GET /qualityprofile/schema`, lo marca entero y devuelve el resultado. Así el perfil sale correcto aunque Radarr y Sonarr tengan listas distintas, que es el caso, y sigue saliendo correcto cuando una versión nueva agregue calidades.

Además del perfil, lo engancha con **Recyclarr**: lee las API keys de Radarr y Sonarr, las deja en `media/recyclarr/.env` sin mostrarlas, corre la primera sincronización con la guía de TRaSH y verifica que el perfil haya quedado con los formatos. Qué aplica y qué no, en [../media/README.md](../media/README.md#recyclarr-la-guía-de-trash-aplicada-sola).

#### Las claves de la homepage

Los recuadros de la homepage muestran datos en vivo (cuántas películas tenés, qué se está bajando) solo si tienen la API key del servicio. Copiarlas a mano son cuatro viajes de ida y vuelta entre paneles.

El instalador las lee de la configuración de cada servicio y las escribe en `homepage/.env`. **Vos nunca ves ni copiás una clave**, y si alguna vez regenerás una, volvés a correr el instalador y se actualiza sola.

Y a Radarr, Sonarr, Prowlarr y Bazarr **les pone contraseña**, que es más importante de lo que parece: los tres vienen de fábrica con `authenticationMethod: none`, y Caddy tampoco les pide nada porque se asume que traen la suya. Sin este paso quedan abiertos a cualquiera en tu red.

Dos reglas gobiernan todo el paso:

**No pisa nada.** Si algo ya está configurado, lo dice y sigue. Podés correr el instalador diez veces seguidas sin miedo.

**No deja un servicio peor de como lo encontró.** Si un paso falla, avisa con el error textual y lo anota como pendiente, en vez de romper. El caso más claro es Bazarr: después de ponerle contraseña **verifica que se pueda entrar**, y si el login no funciona se la saca, porque un hash mal calculado te dejaría afuera de tu propio Bazarr sin forma de volver.

El orden importa y no es casual: qBittorrent antes que Radarr, porque Radarr necesita su contraseña para conectarse; y Radarr antes que Prowlarr y Bazarr, porque los dos se enganchan contra él.

#### Las tareas programadas

Al final de este paso, y tengas lo que tengas levantado, el instalador programa lo automático: el diagnóstico cada hora (`pi-estado`), el respaldo diario (`pi-respaldo`), el aviso de importaciones agrupadas (`pi-media`, solo si hay canales de avisos), la renovación del certificado (`pi-cert`, solo si quedó HTTPS), la renovación del permiso UPnP (`pi-upnp`, solo si elegiste UPnP), la recuperación del DAS si el disco se corta (`pi-das`, solo si hay un DAS configurado: cada minuto comprueba que siga bien montado y, si el enclosure se desconectó y volvió, lo vuelve a montar), la tarea de arranque que vuelve a aislar a qBittorrent (`pi-torrent-red`), el mensaje de bienvenida del SSH y la carpeta en RAM donde el diagnóstico deja las métricas. Los horarios salen de [`../ajustes.conf`](../ajustes.conf): se cambian ahí y se aplican al volver a correr el instalador. Una cosa que **no** hace es copiar `docker/daemon.json`, el límite a los logs de Docker (ver [../docker/README.md](../docker/README.md)).

### 7. Te guía con lo que queda

Después de todo eso queda poco, y casi todo son **elecciones que son tuyas**: qué trackers usás, de qué sitios bajar los subtítulos, qué complementos querés en Jellyfin. Y un detalle de Home Assistant: el instalador le crea el usuario, pero **la ubicación en el mapa** la ponés vos al entrar la primera vez, porque es tu casa y no la va a inventar (de ahí salen el amanecer y el atardecer).

Son **hasta cuatro pantallas**. Antes eran seis, y la mitad eran cuentas que había que crear a mano solo para poder copiar un token de vuelta. Esas ya no están. Y no se anota como pendiente lo que el instalador ya hizo: si cargó los proveedores de Bazarr o los plugins de Jellyfin, esas pantallas ni aparecen.

Ojo con algo que hoy no es perfecto: la pantalla de Home Assistant y la de Prowlarr salen siempre que levantaste el módulo, aunque el instalador ya haya creado el usuario o cargado indexers. El texto de la de Home Assistant habla de crear la cuenta; si el instalador ya la creó, solo te queda la ubicación y podés saltearla con `s`.

```
  [2/4]  prowlarr   Cargar los indexers que uses
        http://prowlarr.pi

        1. Entra con admin y tu contrasena. Ya se la configure.
        2. Anda a Indexers, boton Add Indexer, y busca los que uses.
        3. Cada uno te pide sus datos: los publicos no piden nada, los
           privados piden la cuenta que tengas en ese tracker.
        4. No hace falta que los cargues tambien en Radarr. Ya enlace los
           dos: lo que agregues aca se le sincroniza a Radarr solo.

        Enter cuando termines (o 's' para saltear):
```

Los pasos también te dicen **qué no tenés que hacer**, que es igual de útil: no cargues los indexers en Radarr, porque Prowlarr se los sincroniza; no toques la pestaña de Radarr en Bazarr, porque ya está conectada; y no armes el perfil de idiomas, porque ya está.

Si algún dato quedara pendiente, el instalador te lo pide acá mismo, apenas terminás el paso del que sale, en el momento en que lo tenés en pantalla. Ese mecanismo sigue estando aunque hoy no lo use ninguno.

Saltear siempre es válido: apretás `s` y queda anotado como pendiente.

### 8. Resumen

Te muestra cómo quedó cada módulo elegido, y después tres listas:

**Datos que salteaste.** Cada uno con su archivo, su variable y de dónde sacarlo. Para cargarlos volvés a correr el instalador y te pide solo esos.

**Tareas pendientes.** Cosas que quedaron a medias, como aprobar la ruta en la consola de Tailscale, reiniciar para activar log2ram si lo instalaste, o terminar de configurar una app del celular que no te salió.

**Con qué entrás a cada cosa.** La lista de URLs de lo que instalaste, con el recordatorio de que el usuario es `admin` en todas y la contraseña es la que elegiste. FreshRSS y Wallabag van en ese grupo o aparte según quién haya creado la cuenta: si la creó el instalador entran con la misma contraseña, y solo si la creaste vos se listan aparte.

**Las apps del celular.** Cierra ofreciéndote las apps que sirven para lo que quedó corriendo, de a una y con los datos ya resueltos. Es la continuación natural de la lista de arriba: acabás de ver las direcciones, y esto es cómo no volver a escribirlas. Se puede retomar después con `./movil.sh`, y está explicado en [INDICE.md](INDICE.md#desde-el-celular).

### 9. Cómo quedó de verdad

Antes terminaba acá, diciendo "listo" sin haber comprobado **una sola** de las cosas que acababa de hacer. Cuando algo quedaba mal te enterabas al otro día, en el cartel de bienvenida, y para entonces ya no había forma de saber si había sido el instalador o algo que pasó después.

Ahora corre `./diagnostico.sh --breve` y te muestra lo que quedó mal, en el momento y con el contexto fresco.

**Delega en el diagnóstico en vez de repetir sus chequeos.** Eso importa por dos razones. La primera es que el diagnóstico ya sabe explicar cada hallazgo: qué implica, qué lo frena y qué te toca hacer a vos. La segunda es que si el diagnóstico aprende a mirar algo nuevo, la verificación lo hereda sola, sin que nadie tenga que acordarse de actualizar dos lugares.

Tené en cuenta que hay revisiones que corren cada varias horas, como la de los discos, y pueden no entrar en esa pasada.

---

## Las listas de bloqueo

El módulo de Pi-hole te deja elegir cuánto querés bloquear, en vez de imponerte una lista:

```
     HaGeZi publica varias, de menos a mas agresiva:

     1)  Light        ~60.000 dominios   lo minimo, no rompe nada
     2)  Multi        ~180.000           equilibrio para el dia a dia
     3)  Pro          ~250.000           agrega rastreo y telemetria
     4)  Pro++        ~300.000           suma telemetria de sistemas operativos
     5)  Ultimate     ~365.000           la mas estricta que hay
     6)  Otra URL     pegas la que quieras
     7)  Ninguna      dejar solo la que Pi-hole trae de fabrica
```

Podés elegir varias a la vez, o pegar la URL de cualquier lista que uses. Antes de meterla en la base **verifica que la URL responda**, así no te quedás con una lista rota que falla en silencio cada vez que actualiza.

Después te ofrece bloquear **dominios sueltos**, por ejemplo una red social. Lo hace con una expresión que agarra el dominio y todos sus subdominios, así bloquear `reddit.com` también cubre `www.reddit.com` y `old.reddit.com`.

Si ya tenías listas cargadas, primero te pregunta si querés tocarlas. Si le decís que no, no las toca.

Un aviso que el instalador te da y vale repetir: **cuanto más estricta la lista, más chances de que algo legítimo deje de andar**. Si eso pasa, se arregla desde el panel de Pi-hole, en `Domains`, agregando el dominio a la lista de permitidos.

## Volver a correrlo

Es la forma normal de usarlo, no una excepción.

**Para agregar un módulo:** lo elegís del menú. Los que ya funcionan ni los toca.

**Para completar datos que salteaste:** te pide solo los que falten.

**Para cambiar lo del puerto de torrents:** `pi puerto`. La decisión se recuerda y el instalador no la repite; lo que sí repite, siempre y sin preguntar, es el blindaje (red, permisos, firewall), que es idempotente.

**Para levantar un servicio suelto** que dejaste apagado: elegís su módulo y después solo ese servicio.

**Después de un reinicio no hace falta correrlo.** Los contenedores tienen `restart: unless-stopped` y los servicios nativos son de systemd, así que todo vuelve solo.

---

## Los módulos

| Módulo | Qué levanta |
|---|---|
| Base del sistema | zona horaria, chequeo periódico del disco, Docker, `smartmontools` para la salud del disco, log2ram si arrancás desde una microSD, y el tope de los logs (un mes de journal y un año de errores) |
| Pi-hole | nativo: DNS, listas de bloqueo, y un registro `*.pi` por cada bloque del Caddyfile (hoy 20) |
| Caddy y Homepage | `caddy`, `homepage` |
| Monitoreo | `grafana`, `prometheus`, `node-exporter`, `pihole-exporter` |
| Noticias | `freshrss`, `wallabag`, `news-filter`, `news-filter-ui` |
| Finanzas | `itau-email-tracker`, `finance-tracker-ui` |
| Fitbit | `fitbit-exporter`, `fitbit-exporter-ui` |
| Multimedia | `jellyfin`, `seerr`, `qbittorrent`, `prowlarr`, `radarr`, `sonarr`, `bazarr`, `recyclarr`. Además `flaresolverr`, que no se elige solo: sube con Prowlarr, que depende de él |
| Casa | `homeassistant` |
| Ofelia | `ofelia` |
| Avisos | nativo: crea los dos canales de ntfy (`alertas` y `media`) y te guía para suscribirte. No instala nada |
| Tailscale | nativo, acceso remoto |
| UFW y fail2ban | firewall |

---

## Lo que el instalador sabe y no es obvio

Todo esto salió de reconstruir el Pi desde cero y chocarse con cada uno. Están resueltos adentro del script.

**Ningún paso canta éxito sin haberlo comprobado.** Durante mucho tiempo el patrón fue: ejecutar mandando la salida a `/dev/null` y después imprimir el tilde verde. Los dieciséis lugares que lo hacían ahora verifican, y verifican el **efecto**, releyendo el estado del servicio, no el código de salida del comando.

Esa distinción es la clave: `curl` sale con `0` aunque el servidor conteste `400`, así que el código de salida de una llamada a una API **no dice absolutamente nada**. Y `sqlite3` sale con `0` aunque el `INSERT` no entre.

Tres de esos casos no eran cosméticos, dejaban algo abierto en silencio:

| Paso | Qué pasaba si fallaba y nadie miraba |
|---|---|
| Contraseña de Radarr, Sonarr y Prowlarr | el servicio seguía abierto **sin contraseña**, y el instalador te decía que le había puesto una |
| Reseteo de la clave de Jellyfin | la cuenta quedaba **sin ninguna contraseña**, porque así la deja el paso anterior a propósito |
| Cierre del asistente de Jellyfin | se lo seguía mostrando a cualquiera de la casa, con el usuario `admin` ya creado |

El caso que le dio origen a todo esto fue peor: los cuatro `POST` del asistente de Jellyfin iban a `/dev/null`, así que cuando `/Startup/User` fallaba, `/Startup/Complete` se ejecutaba igual y el servidor quedaba con el asistente cerrado y cero cuentas. Un estado sin salida, porque con el asistente cerrado ese endpoint devuelve 401 y no hay ningún usuario a quien resetearle la contraseña.

Los demás rompen cosas que después no se parecen en nada a su causa: sin la biblioteca de series, Seerr nunca marca un pedido como disponible y el síntoma es que la lista de pedidos no se vacía nunca; sin el enlace de Prowlarr, los indexers no se sincronizan y Radarr no encuentra nada aunque Prowlarr los tenga todos.

**La red de Docker tiene que existir antes del primer `up`.** Diez composes declaran `pi-services` como externa (y tres de ellos, `media`, `caddy` y `homepage`, también `pi-torrent`), porque están pensados para poder correr sueltos. En un equipo nuevo no existen, y el `up` construye las seis imágenes propias durante más de una hora para recién al final fallar con `network declared as external but could not be found`, sin levantar nada. El instalador las crea primero.

**Las imágenes se bajan de a una.** En paralelo saturan la tarjeta SD y el proceso se cuelga sin dar error. Peor: deja capas escritas a medias que después rompen contenedores de formas difíciles de rastrear. A Jellyfin le faltaba una librería de ffmpeg y a dos servicios propios les quedaron archivos de Python corruptos.

**Pi-hole tiene que soltar el puerto 80.** Viene sirviendo su panel ahí, y Caddy lo necesita. El instalador lo mueve al 8181.

**El orden de las reglas de UFW importa.** El firewall aplica la primera que coincide, así que los permisos desde las redes de Docker tienen que ir antes que las denegaciones. Si se invierte, Caddy no llega al panel de Pi-hole.

**Todos los `.env` tienen que existir**, aunque solo levantes un módulo. Docker Compose lee la configuración completa y falla si le falta uno. El instalador los crea todos, pero solo te pide datos de los módulos que elegiste.

**El hash de Caddy necesita los `$` duplicados.** Compose interpreta `$` como variable, así que un hash sin escapar rompe la autenticación sin decir por qué.

**Radarr, Prowlarr y Bazarr salen de fábrica sin contraseña.** Vienen con `authenticationMethod: none`, y Caddy tampoco les pone la suya porque se asume que traen login propio. El resultado es que quedan abiertos en la red. El instalador les configura autenticación por formulario.

**qBittorrent viene apuntando a `/downloads`, que en este stack no existe.** El DAS se monta en `/data` en Radarr, Sonarr y Bazarr (qBittorrent solo ve `/data/downloads`). Si no se corrige, las descargas caen adentro del contenedor y encima se pierde el hardlink con la biblioteca, así que cada película termina ocupando el doble.

**qBittorrent no acepta contraseñas de menos de 6 caracteres.** Contesta `400` con el motivo en el cuerpo, y si no se lee ese cuerpo el fallo parece un éxito. Peor: la contraseña queda sin cambiar y después Radarr no se puede conectar, así que un error silencioso se convierte en dos.

**Su login contesta `204`, no `Ok.`** La versión 5 cambió la respuesta. Verificar contra el texto `Ok.` da falso negativo con un login que en realidad funcionó.

**Y reescribe su configuración al apagarse.** Editar `qBittorrent.conf` con el contenedor andando no sirve de nada: al reiniciar la pisa con lo que tenía en memoria. Hay que parar el contenedor primero.

**Bazarr no se configura por API, y su contenedor no trae PyYAML alcanzable.** Su configuración vive en un YAML, así que el instalador lo saca del contenedor, lo edita con el Python del sistema, y lo vuelve a escribir sobre el mismo archivo para no cambiarle el dueño.

**Bazarr guarda la contraseña del panel como md5.** Un hash mal calculado te deja afuera sin forma de entrar, así que el instalador verifica el login después de ponerla y se la saca si no funciona.

**Jellyfin se configura entero por sus endpoints `/Startup`**, que no piden autenticación mientras el asistente esté sin terminar. Después de cerrarlo hay que autenticarse para todo lo demás.

**La Pi 5 decodifica por hardware pero no codifica, y un Intel sí.** Por eso el instalador no supone nada: le pregunta al chip con `vainfo` qué decodifica (y activa solo esos códecs, con HEVC de 10 bits si lo hace), si codifica, si hay OpenCL para el tone mapping del HDR y si tiene los dos bloques de hardware fijo que lo hacen mucho más barato (el tone mapping VPP y el codificador de bajo consumo; ver [media/README.md](../media/README.md#4k-con-dolby-vision-y-una-tele-que-no-lo-reproduce)). Cada uno se prueba de verdad con ffmpeg antes de activarlo. En una Pi 5 la codificación queda apagada, porque encenderla hace fallar cada transcodificación; en una máquina con Quick Sync queda prendida. Y se vuelve a ajustar en cada corrida, así una instalación vieja se corrige sola.

**Jellyfin necesita las dos bibliotecas, no una.** Con solo la de Películas, Seerr no puede marcar las series como disponibles y te las ofrece para pedir aunque ya las tengas bajadas.

**El primer arranque de Seerr no se puede repetir.** El POST a `/api/v1/auth/jellyfin` crea el usuario dueño, y correrlo dos veces no es idempotente. El instalador comprueba antes si ya hay usuarios y, si los hay, no lo toca.

**La imagen de Seerr no trae `curl`.** Es la única del stack que no lo tiene, así que el `docker exec curl` que se usa con todas las demás ahí falla. El instalador la consulta desde el host por su IP de Docker, que además es más honesto: prueba el mismo camino que va a usar Caddy.

**Seerr va último.** No se puede configurar solo: necesita que Jellyfin ya tenga bibliotecas y que Radarr y Sonarr ya existan con su carpeta raíz. Si se hace antes, guarda conexiones vacías sin quejarse.

**Home Assistant va en la red del host, y es el único.** Descubre los dispositivos de la casa por mDNS, SSDP y DHCP, que son protocolos de difusión y no atraviesan el puente de Docker. En el puente arranca igual y parece sano, pero no encuentra nada solo. No rompe la regla del repo, porque la regla nunca fue "todo en el puente" sino **"nada se expone salvo por Caddy en el 80"**: el 8123 queda cerrado por UFW igual que el 8181 de Pi-hole.

**Y detrás de Caddy tira `400 Bad Request` si no se lo avisa.** Ve todas las visitas viniendo de la IP de Caddy y las rechaza. El síntoma es una pantalla en blanco que no menciona proxies por ningún lado. Por eso el instalador deja `trusted_proxies` escrito **antes** del primer arranque, no después.

**Pero escribirlo no alcanza: hay que confirmarlo.** Home Assistant no se cree la configuración nueva porque se la pidas. La aplica como `pending` y espera confirmación; si en cinco minutos no llega, la revierte, la marca `not_promoted` y `casa.pi` contesta 400 a partir de ahí.

Lo que confirma no es cualquier pedido: tiene que ser un pedido **autenticado que llegue por el proxy**. Y para que exista un pedido autenticado tiene que existir un usuario, que se crea en el asistente de bienvenida.

Y confirmarla no es cualquier pedido. Leyendo el código del componente `http`, la **única** vía es el comando WebSocket autenticado `http/config/promote` que manda el frontend: hace falta usuario, sesión, y que la página cargue por el proxy que todavía no funciona. Un círculo cerrado. Un `curl` sin sesión devuelve 302, parece que anda, y cinco minutos después vuelve el 400.

La salida es hacer lo mismo que ese comando pero con Home Assistant parado: [`home/promover-proxy.py`](../home/promover-proxy.py) copia `pending` a `stable`, deja `pending` en `null` y marca `yaml_migration_done`. Esto último es la mitad importante, porque sin eso el YAML se vuelve a escenificar como `pending` en cada arranque y el problema vuelve al siguiente reinicio.

Así que el instalador deja todo listo hasta donde se puede (el puerto abierto, la configuración escrita, y el `pending` fresco si estaba quemado) y te dice el paso que falta con la parte que importa: **entrá por `casa.pi`, no por la IP con `:8123`**, porque un login por la IP no pasa por el proxy y no confirma nada.

Ese es también el peor error posible de diagnosticar si no lo sabés: `configuration.yaml` dice exactamente lo correcto, el contenedor está sano, y el log no menciona proxies hasta que ya es tarde.

**Un servicio nuevo en la red del host necesita su regla de UFW, o Caddy contesta 502.** Y esa lista estaba escrita a mano con un solo puerto adentro, el 8181 de Pi-hole. Ahora sale del Caddyfile, igual que los registros DNS: los destinos que empiezan con un número son del host, los que empiezan con una letra son contenedores.

**Un contenedor en la red del host no tiene IP, pero `docker inspect` no devuelve vacío: devuelve el texto `invalid IP`.** Es lo que imprime el template de Go cuando el campo no aplica. Si no se filtra, se arma una URL `http://invalid:8123`, falla, y un servicio perfectamente sano figura como caído. El diagnóstico reportó a Home Assistant como muerto por esto. Ahora tanto el instalador como el diagnóstico preguntan por la misma función, `ip_de`, que devuelve `127.0.0.1` para los de red del host.

**Su historial es lo que más escribe en la tarjeta.** El `recorder` guarda cada cambio de cada entidad y de fábrica retiene 10 días. Queda en 3, con confirmación cada 30 segundos y sacando las entidades que cambian cada pocos segundos.

**`pihole setpassword --help` no muestra ayuda: te cambia la contraseña a `--help`.**

---

## Si algo sale mal

**Se corta a la mitad.** Volvé a correrlo. Detecta lo que quedó hecho y sigue.

**Un contenedor no levanta.** El resumen te dice cuál y el comando para ver su log.

**El firewall te dejó afuera.** No debería: el instalador activa una red de seguridad que lo desactiva sola a los 4 minutos si no confirmás que seguís entrando. Si igual pasa, entrá por monitor y teclado y corré `sudo ufw disable`.

**`sudo` pide contraseña.** El instalador no puede trabajar así y te lo dice al arrancar, con el comando exacto para arreglarlo.

---

## Opciones

```bash
./instalador.sh
```

No tiene banderas. Todo se elige desde los menús, para que alguien sin contexto pueda usarlo sin leer documentación.

Para la operación diaria, ver [OPERACION.md](OPERACION.md).
