# Operación del servidor (Azure)

Guía para **quien administra la VM** (la ejecutas tú: Claude no entra al servidor ni a ninguna cuenta). Cada tarea empieza con
comprobaciones de **solo lectura** para saber si ya está hecha; después dice qué hacer y cómo comprobar que quedó bien.

Datos del despliegue (comprobados desde fuera el 2026-12-01):

| Dato | Valor |
|---|---|
| Portal | `https://coretech-melissa.northcentralus.cloudapp.azure.com` |
| Qué corre | `docker-compose.prod.yml`: `nginx` (puertos 80 y 443), `api` y `db` (PostgreSQL, solo en `127.0.0.1:5433`) |
| Certificado | Let's Encrypt, vence el **2027-02-27** |
| Puertos abiertos desde internet | 443 y 80 (portal), **22** (SSH). Cerrados: 5433 (base de datos) y 9443 (Portainer) |

> **No sé cómo está hecho en la VM:** esta guía no supone nada que el repositorio no pueda demostrar. Donde algo depende de cómo se montó el
> servidor (cómo llegó el código, cómo se pidió el certificado), el paso 1 de esa tarea es mirarlo.

## 0. Antes de empezar

Entra a la VM y ve a la carpeta del proyecto (la que tiene `docker-compose.prod.yml`). En tu VM es **`/home/azureuser/CoreTech-Solutions`**, un clon de `Melissa14F/CoreTech-Solutions` (comprobado el 2026-12-01):

```bash
ssh -i ~/Downloads/coretech-mv_key.pem azureuser@20.80.33.88     # en PowerShell: ssh -i $HOME\Downloads\coretech-mv_key.pem azureuser@20.80.33.88

# Si no recuerdas dónde está la carpeta, Docker la sabe:
docker inspect coretech-prod-nginx-1 --format '{{ index .Config.Labels "com.docker.compose.project.working_dir" }}'
cd <esa carpeta>
```

La llave `.pem` es tuya y **no se sube a ningún repositorio**. Si `ssh` dice «UNPROTECTED PRIVATE KEY FILE» (en Linux, WSL o Git Bash): `chmod 600 ~/Downloads/coretech-mv_key.pem`; en
Windows con PowerShell, el archivo debe poder leerlo solo tu usuario.

Todos los comandos de abajo se ejecutan **desde esa carpeta** (`prototipo/`). Los scripts del repositorio no tienen permiso de ejecución:
llámalos con `bash scripts/…`.

---

## 1. Renovar el certificado de Let's Encrypt (RNF-09)

Let's Encrypt vence cada 90 días y **el repositorio no tenía nada que lo renovara**. Nginx lee el certificado de `nginx/certs/` (copias, no los
enlaces de `/etc/letsencrypt`), así que además de renovarlo hay que copiarlo y recargar Nginx. Eso lo hace `scripts/renovar-certificado.sh`.

### 1.1 Mirar cómo está hoy (solo lectura)

```bash
sudo certbot certificates                                   # nombre, dominios y fecha de vencimiento
sudo grep -HE '^(authenticator|webroot_path)' /etc/letsencrypt/renewal/*.conf
systemctl list-timers --all | grep -i certbot               # ¿hay un temporizador de certbot?
sudo crontab -l ; crontab -l                                # ¿ya hay algo programado?
ls -l nginx/certs                                           # deben ser archivos normales, no enlaces
echo | openssl s_client -connect coretech-melissa.northcentralus.cloudapp.azure.com:443 \
  -servername coretech-melissa.northcentralus.cloudapp.azure.com 2>/dev/null | openssl x509 -noout -issuer -dates
```

Cómo leerlo:

| Lo que ves | Qué significa |
|---|---|
| `authenticator = standalone` | Se pidió parando lo que use el puerto 80. **La renovación automática de certbot falla** mientras Nginx esté encendido (y de todos modos no copiaría el certificado a `nginx/certs/`). Haz esta tarea. |
| `authenticator = webroot` y existe un gancho (`/etc/letsencrypt/renewal-hooks/deploy/`) que copia a `nginx/certs/` y recarga | Ya está resuelto de otra forma. Solo comprueba con `sudo certbot renew --dry-run` y salta a la tarea 2. |
| `certbot` no existe | El certificado se pidió en otra parte o con otra herramienta: instálalo (`sudo apt install certbot`) y sigue; el nombre del certificado en el paso 1.3 será el dominio. |
| Nada programado y el certificado vence en menos de 30 días | Hazlo hoy. |

### 1.2 Llevar la versión nueva de Nginx

Este cambio agrega a Nginx la ruta que usa Let's Encrypt para comprobar el dominio (`/.well-known/acme-challenge/`) y monta la carpeta
`nginx/acme/`. Hoy, en Azure, `http://<dominio>/.well-known/acme-challenge/x` responde **301** (redirige a HTTPS): la versión desplegada todavía no tiene
esa ruta, y sin ella `renovar-certificado.sh` se niega a seguir. Como la configuración va dentro de la imagen, hay que reconstruirla (Nginx se reinicia:
**unos segundos sin portal**):

```bash
git rev-parse --short HEAD                      # anota la versión actual, por si hay que volver
git pull                                        # si la carpeta no es un clon de GitHub, copia los archivos nuevos por otro medio
docker compose -f docker-compose.prod.yml up -d --build nginx
docker compose -f docker-compose.prod.yml ps    # nginx debe quedar «healthy»
curl -s -o /dev/null -w '%{http_code}\n' https://coretech-melissa.northcentralus.cloudapp.azure.com/    # 200
```

### 1.3 Probar sin cambiar nada

```bash
sudo bash scripts/renovar-certificado.sh --simulacion
```

Hace todo el camino contra el entorno de pruebas de Let's Encrypt y **no copia ni recarga nada**. Si termina con
«Simulación terminada: el desafío funciona», la renovación real funcionará. Si falla, el mensaje dice cuál de estas tres cosas revisar:

1. Que el paso 1.2 esté hecho (Nginx sirve la ruta del desafío).
2. Que el **puerto 80** esté abierto a internet en el grupo de seguridad de red de Azure (hoy responde, porque redirige a HTTPS).
3. Que el dominio apunte a esta VM.

Si en el paso 1.1 el nombre del certificado de `certbot certificates` no es el dominio, díselo al script:
`CORETECH_CERT_NOMBRE=<nombre> sudo -E bash scripts/renovar-certificado.sh --simulacion`.

### 1.4 Programarlo

```bash
sudo crontab -e
```

Agrega esta línea (cambia la ruta; corre a las 3:17 y a las 15:17, como recomienda certbot; si no toca renovar, no hace nada):

```cron
17 3,15 * * *  cd /ruta/a/prototipo && bash scripts/renovar-certificado.sh >> /var/log/coretech-certificado.log 2>&1
```

Si en el paso 1.1 había un `certbot.timer` con `authenticator = standalone`, apágalo para que no compita (se puede volver a encender):

```bash
sudo systemctl disable --now certbot.timer
```

**Comprobar que quedó bien:** `sudo crontab -l` muestra la línea; mañana, `tail /var/log/coretech-certificado.log` debe decir
«El certificado de nginx/certs/ ya es el vigente». La primera renovación real ocurrirá hacia el **2027-01-28** (30 días antes de vencer):
ese día mira el log y la fecha con el comando `openssl` del paso 1.1.

### 1.5 Plan B si el certificado venció

Es una caída de un minuto, no un desastre:

```bash
docker compose -f docker-compose.prod.yml stop nginx
sudo certbot certonly --standalone -d coretech-melissa.northcentralus.cloudapp.azure.com
sudo cp /etc/letsencrypt/live/<nombre>/fullchain.pem nginx/certs/fullchain.pem
sudo install -m 600 /etc/letsencrypt/live/<nombre>/privkey.pem nginx/certs/privkey.pem
docker compose -f docker-compose.prod.yml start nginx
```

---

## 2. Respaldo diario (RNF-05)

### 2.1 Mirar cómo está hoy (solo lectura)

```bash
crontab -l ; sudo crontab -l           # ¿hay un respaldo programado?
ls -lt respaldos/ 2>/dev/null | head   # ¿hay respaldos? ¿de cuándo es el último?
docker volume ls | grep archivos       # debe salir coretech-prod_archivos
df -h /                                # espacio libre en la VM
timedatectl | grep 'Time zone'         # zona horaria de la VM (Azure suele traer UTC)
```

### 2.2 Hacer uno a mano

Sin las dos variables, el script respaldaría la base de **desarrollo** (la del `docker-compose.yml`) en lugar de la de producción:

```bash
mkdir -p respaldos && chmod 700 respaldos     # los respaldos llevan datos personales: solo tu usuario
COMPOSE_FILE=docker-compose.prod.yml CORETECH_ARCHIVOS_VOLUMEN=coretech-prod_archivos bash scripts/respaldo.sh
```

Debe terminar con «Listo en N s» y mostrar `coretech.dump`, `archivos.tar.gz` y `SHA256SUMS`. Tu usuario tiene que poder usar Docker
(`groups` debe incluir `docker`).

### 2.3 Programarlo

Colombia está en UTC−5 todo el año. Si `timedatectl` dice UTC, las 2:30 a. m. de Colombia son las **7:30**:

```bash
crontab -e
```

```cron
30 7 * * *  cd /ruta/a/prototipo && COMPOSE_FILE=docker-compose.prod.yml CORETECH_ARCHIVOS_VOLUMEN=coretech-prod_archivos bash scripts/respaldo.sh >> respaldos/respaldo.log 2>&1
```

Se conservan 14 días (`CORETECH_RETENCION_DIAS`). **Comprobar:** al día siguiente, `ls -lt respaldos/` tiene una carpeta nueva y
`tail respaldos/respaldo.log` termina en «Listo».

### 2.4 Sacar una copia de la VM

Un respaldo que vive en el mismo disco se pierde con el disco. La opción sencilla, **desde tu computador** (PowerShell):

```powershell
scp -i $HOME\Downloads\coretech-mv_key.pem -r azureuser@20.80.33.88:/ruta/a/prototipo/respaldos/<carpeta> .\respaldos-coretech\
```

Cada semana basta con el último. Guárdalo donde solo tú entres (lleva datos personales: Ley 1581 de 2012). Si prefieres Azure Storage
(`azcopy` o `az storage blob upload-batch`), hace falta una cuenta de almacenamiento y un permiso de escritura: esta guía no lo detalla
porque no se ha probado.

### 2.5 Guarda los secretos aparte

El respaldo **no incluye `.env`**. Guarda una copia de `.env` en un gestor de contraseñas, y sobre todo `CORETECH_CIFRADO_CLAVE`: el permiso
de Gmail está cifrado en la base con esa clave; si la pierdes, al restaurar tendrás que volver a «Conectar con Gmail». (`CORETECH_SESION_SECRETO`:
si cambia, todos tendrán que volver a iniciar sesión.)

### 2.6 Probar la restauración (una vez, y después de cada cambio grande)

Restaura en una base **nueva** al lado de la real; no toca la de producción:

```bash
export COMPOSE_FILE=docker-compose.prod.yml
bash scripts/restaurar.sh respaldos/<carpeta>
docker compose exec -T db psql -U coretech -d coretech_restaurada -c "SELECT count(*) AS usuarios FROM usuarios"
# cuando termines de mirar, borra la base de prueba:
docker compose exec -T db psql -U coretech -d postgres -c "DROP DATABASE coretech_restaurada"
```

Para recuperarse de una caída de verdad (borra y recrea la base real; detén antes la API):
`docker compose stop api && REEMPLAZAR=si bash scripts/restaurar.sh respaldos/<carpeta> coretech && docker compose start api`.

---

## 3. Puerto 22 (SSH)

**Antes de cerrarlo, ojo:** el profesor revisa la base por un túnel SSH (`profesor@…:22`, `scripts/acceso-profesor.sh` y la guía de revisión).
Si limitas el 22 a tu IP **le cortas el acceso**. Dos caminos:

### 3.1 Mientras dure la revisión: dejarlo abierto pero endurecido

```bash
sudo sshd -T | grep -iE '^(passwordauthentication|permitrootlogin|pubkeyauthentication)'
#  esperado: passwordauthentication no · permitrootlogin no (o prohibit-password) · pubkeyauthentication yes
sudo apt install fail2ban           # bloquea las IP que fallan muchas veces
sudo fail2ban-client status sshd
sudo journalctl -u ssh --since "-24h" | grep -c "Failed password\|Invalid user"    # intentos de los últimos días
```

Si `passwordauthentication` sale en `yes`, corrígelo en `/etc/ssh/sshd_config.d/` (con una llave que ya funcione, y sin cerrar tu sesión actual hasta probar otra).

### 3.2 Cuando termine la revisión: cerrarlo a tu IP

1. En la VM: `bash scripts/acceso-profesor.sh quitar` (elimina el usuario `profesor` de Linux y de PostgreSQL).
2. En el portal de Azure: tu VM → **Redes** (Networking) → regla de entrada del puerto **22** → **Origen: Direcciones IP** y escribe tu IP pública (búscala en el
   navegador con «cuál es mi IP») → guardar.
3. **Antes de cerrar tu sesión actual**, abre otra terminal y entra de nuevo. Si no puedes, vuelve a la regla del portal y ponla en «Cualquiera»:
   cambiar una regla del grupo de seguridad de red no necesita entrar a la VM. Plan B para entrar sin SSH: en la VM, **Ejecutar comando** o **Consola serie**.

Tu IP de casa puede cambiar: si un día no entras, actualiza la regla desde el portal.

También comprueba en esa misma pantalla que **no haya reglas** para 5433 (base de datos) ni 9443 (Portainer). Hoy están cerradas. Portainer
monta el socket de Docker (equivale a ser administrador de la VM): si ya no lo usas, `docker compose -f docker-compose.portainer.yml down`.

---

## 4. Gmail en producción (D-51)

Hoy el portal en línea envía correos solo si el administrador conectó la cuenta de Gmail del proyecto **dentro de este despliegue**.

1. **Google Cloud Console** → tu proyecto → **Credenciales** → el ID de cliente OAuth (aplicación web) → **URI de redirección autorizadas**. Deben estar las dos:
   - `https://coretech-melissa.northcentralus.cloudapp.azure.com/api/v1/correo-sistema/gmail/callback`
   - `https://coretech-melissa.northcentralus.cloudapp.azure.com/api/v1/auth/externo/callback/google` (ingreso de clientes con Google)
2. **Pantalla de consentimiento OAuth**: estado **«En producción»**. En «Prueba», el permiso vence a los 7 días.
3. En la VM, `.env` debe tener `CORETECH_GOOGLE_ID`, `CORETECH_GOOGLE_SECRETO` y `CORETECH_URL_PORTAL=https://coretech-melissa.northcentralus.cloudapp.azure.com`.
   Si cambiaste algo: `docker compose -f docker-compose.prod.yml up -d api`.
4. Entra al portal como administradora → **Correo del sistema** (`/admin/correo`) → **Conectar con Gmail** y acepta con la cuenta del proyecto →
   **Enviar correo de prueba**.
5. Comprueba en el buzón de destino (**y en spam**): el correo de prueba; el de «restablecer contraseña» (desde «¿Olvidaste tu contraseña?», con una cuenta tuya);
   y el aviso de una cita nueva. Gmail personal permite unos 500 destinatarios al día.

---

## 5. Volver a desplegar (procedimiento comprobado el 2026-12-01)

Lo que se corrige en el código **no se ve en línea hasta volver a desplegar**. Las migraciones de Flyway corren solas al arrancar la API.
Este es el orden con el que se desplegaron las fases 2 a 5; sirve para cualquier despliegue. La idea: **construir primero, reiniciar al final**, de modo que
si una construcción falla, producción sigue como está. Antes: haz `git push` desde tu computador (la VM solo trae lo que ya está en GitHub) y entra a la VM
como en la sección 0.

**1. Mirar qué va a llegar** (solo lectura):

```bash
cd /home/azureuser/CoreTech-Solutions
git status -sb                       # debe estar limpio: sin cambios hechos a mano
git fetch
git log --oneline HEAD..origin/main  # los commits que llegarán
git diff --stat HEAD origin/main | tail -1
```

`git fetch` también muestra ramas `dependabot/...` nuevas: son propuestas de actualización de GitHub, **no afectan** al despliegue (`git pull` solo trae `main`).

**2. Respaldo** (debe terminar con «Listo en N s» y mostrar `coretech.dump`, `archivos.tar.gz` y `SHA256SUMS`; si falla, **no sigas**):

```bash
mkdir -p respaldos && chmod 700 respaldos
COMPOSE_FILE=docker-compose.prod.yml CORETECH_ARCHIVOS_VOLUMEN=coretech-prod_archivos bash scripts/respaldo.sh
```

**3. Traer el código y construir las imágenes, sin reiniciar nada:**

```bash
export COMPOSE_FILE=docker-compose.prod.yml
git rev-parse --short HEAD     # anota la versión actual, por si hay que volver atrás
git pull                       # debe terminar en «Fast-forward», sin conflictos
docker compose build api       # varios minutos: descarga dependencias de Maven
docker compose build nginx     # compila la SPA y la sirve con la configuración nueva
git log --oneline -1
docker images --format 'table {{.Repository}}\t{{.Tag}}\t{{.CreatedSince}}' | grep coretech-prod
```

Las dos imágenes (`coretech-prod-api` y `coretech-prod-nginx`) deben decir «minutes ago». Si una sigue con la hora vieja, su construcción no se hizo: repítela antes de seguir.
Hasta aquí el portal no cambió.

**4. Aplicar** (el portal se corta aproximadamente 1 o 2 minutos: Compose reinicia la API, espera a que quede «healthy» y entonces reinicia Nginx; la base de datos no se toca):

```bash
docker compose up -d
docker compose ps               # db, api y nginx en «healthy»
```

**5. Comprobar:**

```bash
H=https://coretech-melissa.northcentralus.cloudapp.azure.com
docker compose logs --tail 80 api | grep -iE "started portal|flyway|migrat|schema|error"
curl -s -o /dev/null -w 'portal: %{http_code}\n' $H/
JS=$(curl -s $H/ | grep -o '/assets/[^"]*\.js' | head -1); echo "archivo: $JS"
curl -sI -H 'Accept-Encoding: gzip' "$H$JS" | grep -iE '^HTTP|content-encoding|vary'
curl -s -D - -o /dev/null -H 'Accept-Encoding: gzip' $H/api/v1/servicios | grep -iE '^HTTP|content-encoding'
```

- **Registros de la API:** «Successfully validated N migrations», «Schema "public" is up to date. No migration necessary» (si no hubo migraciones nuevas) y «Started PortalApplication».
- **Portal:** `200`. **El `.js`:** `content-encoding: gzip` y `vary: Accept-Encoding`.
- **La API:** `HTTP/2 200` **sin** `content-encoding` (no se comprime a propósito). **Usa `curl` sin `-I` para la API:** una petición HEAD a un endpoint público responde 401 y no prueba nada.

**En el navegador** (lo que no se puede comprobar con `curl`): `https://coretech-melissa.northcentralus.cloudapp.azure.com` abre; entra como administradora y abre `/admin/horario`; inicia sesión desde
`/ingresar?volver=/cliente/citas` con una cuenta de **cliente** y comprueba que llegue a «Mis citas»; y registra un cliente de prueba para ver que, al terminar, llegue a **agendar**
(así quedó decidido; antes de la fase 2 llegaba al panel por un fallo). El cliente de prueba queda en la base: la administradora puede desactivarlo desde **Usuarios**.

**Volver atrás si algo sale mal:**

```bash
git checkout <la versión que anotaste>
docker compose build api && docker compose build nginx
docker compose up -d
```

Volver el código atrás no deshace migraciones de la base: por eso el respaldo va **antes**, y la restauración (tarea 2.6) es el camino si una migración futura sale mal.
Cuando termines, `git checkout main` y `git pull` dejan la carpeta otra vez en la última versión.
---

## 6. Mediciones en el servidor (RNF-04 y RNF-13)

- **No corras `carga/` contra producción.** `carga/sembrar.mjs` crea unos 190 clientes y 10 proyectos aprobados, y la prueba agenda y registra pasos
  de verdad: dejaría datos de prueba mezclados con los reales y gastaría los cupos de los equipos. La prueba de carga se hace en una copia (otra base y otra API,
  como describe `carga/README.md`).
- **Lo que sí se puede medir en producción sin escribir nada:** la latencia de lecturas públicas, por ejemplo
  `for i in $(seq 20); do curl -s -o /dev/null -w '%{time_total}\n' https://coretech-melissa.northcentralus.cloudapp.azure.com/api/v1/servicios; done`
  (es una medición pequeña, no una prueba de carga) y Lighthouse (ya hecho: `docs/hito-1/lighthouse/`).
- **RNF-13 (el correo llega a tiempo) con Gmail real:** regístrate con un correo tuyo (por ejemplo, `tu.nombre+prueba1@gmail.com`), anota la hora en que
  pulsas «Crear cuenta» y la hora de llegada de la bienvenida (en Gmail, «Mostrar original»). Repite 5 veces y anota el máximo. La cuenta de prueba queda en
  la base: la administradora puede desactivarla o anonimizarla desde **Usuarios**.

---

## 7. Lista para marcar

| ☐ | Tarea | Cómo sabes que quedó |
|---|---|---|
| ☑ | Versión nueva de Nginx desplegada (1.2) | `nginx` «healthy» y el portal abre |
| ☑ | Simulación de renovación exitosa (1.3) | «Simulación terminada: el desafío funciona» |
| ☑ | Renovación programada (1.4) | `sudo crontab -l` y, al día siguiente, el log |
| ☐ | Respaldo a mano exitoso (2.2) y programado (2.3) | carpeta nueva en `respaldos/` cada día |
| ☐ | Copia del respaldo fuera de la VM (2.4) y `.env` guardado aparte (2.5) | tienes los archivos en tu equipo |
| ☐ | Restauración probada (2.6) | `coretech_restaurada` con los mismos usuarios |
| ☐ | SSH endurecido (3.1) o cerrado a tu IP (3.2) | `sshd -T` o la regla de Azure |
| ☐ | Gmail conectado en producción y correos en el buzón (4) | llegan, no en spam |
| ☑ | Despliegue de las fases 2 a 4 (5) | los tres servicios «healthy» (comprobado el 2026-12-02). **Falta comprobar a mano en el navegador** que iniciar sesión desde `/ingresar?volver=/cliente/citas` lleve a «Mis citas» y que registrarse lleve a **agendar** |

Cuando termines, cuéntale a Claude qué pasó en cada una (sobre todo lo que falló o lo que viste distinto a lo esperado) para anotarlo en
`docs/hito-1/PROGRESO.md` y marcar los RNF que dependían del servidor.
