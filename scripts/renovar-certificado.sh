#!/usr/bin/env bash
# Renovación del certificado de Let's Encrypt de CoreTech (RNF-09), SIN parar el portal.
#
# Se ejecuta EN EL SERVIDOR, desde prototipo/, con sudo (certbot guarda sus archivos en /etc/letsencrypt):
#
#   sudo bash scripts/renovar-certificado.sh               emite el certificado si no existe y lo renueva si faltan 30 días o menos;
#                                                       si no toca, no hace nada (es seguro correrlo todos los días)
#   sudo bash scripts/renovar-certificado.sh --simulacion  prueba todo el camino contra el entorno de pruebas de Let's Encrypt
#                                                       y NO cambia ningún archivo (úsalo la primera vez)
#   sudo bash scripts/renovar-certificado.sh --forzar      renueva aunque falten más de 30 días (Let's Encrypt limita las
#                                                       emisiones: no lo uses en cron)
#
# Cómo funciona: certbot deja un archivo de prueba en nginx/acme/.well-known/acme-challenge/, que Nginx sirve por HTTP
# (puerto 80); Let's Encrypt lo pide y entrega el certificado. Luego este script lo copia a nginx/certs/ (lo que lee
# Nginx: no puede usar los enlaces de /etc/letsencrypt, porque dentro del contenedor no existen) y recarga Nginx sin
# cortar a nadie. Requisitos: certbot instalado (sudo apt install certbot), el puerto 80 abierto a internet y el
# contenedor de Nginx con la ruta del desafío (docker-compose.prod.yml y nginx/coretech.conf de esta versión).
#
# Variables (todas opcionales):
#   CORETECH_DOMINIO         dominio del portal; por omisión sale de CORETECH_URL_PORTAL en .env
#   CORETECH_CERT_NOMBRE     nombre del certificado en certbot («sudo certbot certificates» lo muestra)  (el dominio)
#   CORETECH_CORREO_CERTBOT  correo donde Let's Encrypt avisa si el certificado está por vencer
#   COMPOSE_FILE             archivo de compose de producción                                           (docker-compose.prod.yml)
#
# Para que sea automático, dos veces al día (certbot lo recomienda), en «sudo crontab -e»:
#   17 3,15 * * *  cd /ruta/a/prototipo && bash scripts/renovar-certificado.sh >> /var/log/coretech-certificado.log 2>&1
set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$RAIZ"
export COMPOSE_FILE="${COMPOSE_FILE:-docker-compose.prod.yml}"

modo=normal
case "${1:-}" in
  "") ;;
  --simulacion) modo=simulacion ;;
  --forzar) modo=forzar ;;
  -h|--ayuda) sed -n '2,26p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "Opción desconocida: $1 (usa --ayuda)" >&2; exit 2 ;;
esac

registro() { echo "[$(date +%F' '%T)] $*"; }
fallar() { registro "ERROR: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || fallar "ejecútalo con sudo (certbot necesita escribir en /etc/letsencrypt)"
command -v certbot >/dev/null || fallar "certbot no está instalado: sudo apt install certbot"
command -v docker >/dev/null || fallar "docker no está instalado"

# --- Dominio: de la variable o de CORETECH_URL_PORTAL en .env (https://dominio → dominio) ---
DOMINIO="${CORETECH_DOMINIO:-}"
if [ -z "$DOMINIO" ] && [ -f .env ]; then
  DOMINIO="$(grep -E '^CORETECH_URL_PORTAL=' .env | tail -1 | cut -d= -f2- | tr -d '"' | tr -d "'" | sed -E 's#^https?://##; s#[:/].*$##' | tr -d '\r')"
fi
[ -n "$DOMINIO" ] || fallar "no sé el dominio: define CORETECH_DOMINIO o CORETECH_URL_PORTAL en .env"
[[ "$DOMINIO" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]] || fallar "dominio no válido: $DOMINIO"
[ "$DOMINIO" != localhost ] || fallar "localhost no tiene certificado de Let's Encrypt: usa scripts/certificado-local.sh"
NOMBRE="${CORETECH_CERT_NOMBRE:-$DOMINIO}"
[[ "$NOMBRE" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || fallar "nombre de certificado no válido: $NOMBRE"
registro "Dominio: $DOMINIO · certificado de certbot: $NOMBRE · modo: $modo"

mkdir -p nginx/acme nginx/certs

# --- Comprobación previa: ¿Nginx sirve la carpeta del desafío por HTTP? (si no, Let's Encrypt fallaría con un error confuso) ---
prueba="prueba-$RANDOM$RANDOM"
mkdir -p nginx/acme/.well-known/acme-challenge
echo "ok-$prueba" > "nginx/acme/.well-known/acme-challenge/$prueba"
trap 'rm -f "nginx/acme/.well-known/acme-challenge/$prueba"' EXIT
respuesta="$(curl -fsS --max-time 15 "http://$DOMINIO/.well-known/acme-challenge/$prueba" 2>&1 || true)"
if [ "$respuesta" != "ok-$prueba" ]; then
  fallar "Nginx no sirve /.well-known/acme-challenge/ en http://$DOMINIO. Respuesta: «${respuesta:0:120}».
  Revisa: (1) que esta versión de nginx/coretech.conf y docker-compose.prod.yml esté desplegada
  (docker compose -f $COMPOSE_FILE up -d --build nginx), (2) que el puerto 80 esté abierto en el grupo de seguridad de red de Azure
  y (3) que el dominio apunte a este servidor."
fi
registro "Nginx sirve la carpeta del desafío por HTTP: bien."

# --- Certbot ---
opciones=(certonly --webroot -w "$RAIZ/nginx/acme" -d "$DOMINIO" --cert-name "$NOMBRE" --non-interactive --agree-tos --keep-until-expiring)
if [ -n "${CORETECH_CORREO_CERTBOT:-}" ]; then
  opciones+=(-m "$CORETECH_CORREO_CERTBOT")
else
  opciones+=(--register-unsafely-without-email)
fi
case "$modo" in
  simulacion) opciones+=(--dry-run) ;;
  forzar) opciones+=(--force-renewal) ;;
esac
certbot "${opciones[@]}"

if [ "$modo" = simulacion ]; then
  registro "Simulación terminada: el desafío funciona. No se copió ni se recargó nada."
  exit 0
fi

# --- Copiar a nginx/certs/ solo si cambió ---
VIVO="/etc/letsencrypt/live/$NOMBRE"
[ -f "$VIVO/fullchain.pem" ] && [ -f "$VIVO/privkey.pem" ] || fallar "no encuentro $VIVO/fullchain.pem; mira «sudo certbot certificates»"
cambio=no
if ! cmp -s "$VIVO/fullchain.pem" nginx/certs/fullchain.pem 2>/dev/null; then
  install -m 644 "$VIVO/fullchain.pem" nginx/certs/fullchain.pem
  cambio=si
fi
if ! cmp -s "$VIVO/privkey.pem" nginx/certs/privkey.pem 2>/dev/null; then
  install -m 600 "$VIVO/privkey.pem" nginx/certs/privkey.pem
  cambio=si
fi

if [ "$cambio" = si ]; then
  registro "Certificado nuevo copiado a nginx/certs/. Recargando Nginx…"
  docker compose exec -T nginx nginx -t
  docker compose exec -T nginx nginx -s reload
  registro "Nginx recargado."
else
  registro "El certificado de nginx/certs/ ya es el vigente: no hay nada que copiar."
fi

registro "El certificado que usa Nginx vence: $(openssl x509 -in nginx/certs/fullchain.pem -noout -enddate | cut -d= -f2)"
