#!/usr/bin/env bash
# Acceso del docente a la base de datos de producción, de SOLO LECTURA y por túnel SSH (DBeaver u otro cliente).
# Se ejecuta EN EL SERVIDOR, desde la carpeta del proyecto, con un usuario que pueda usar sudo y docker:
#
#   bash scripts/acceso-profesor.sh            crea el acceso (si ya existe, cambia la contraseña y la llave)
#   bash scripts/acceso-profesor.sh quitar     lo elimina
#
# Qué crea:
#   - Usuario de PostgreSQL "profesor": solo SELECT. No ve los enlaces de recuperación, las sesiones cerradas ni el
#     permiso de Gmail.
#   - Usuario de Linux "profesor": entra con una llave propia y SOLO puede abrir el túnel a la base (sin consola).
# La base no se abre a internet: escucha en 127.0.0.1:5433 del servidor (docker-compose.prod.yml).
set -euo pipefail
export MSYS_NO_PATHCONV=1
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

USUARIO=profesor
PUERTO=5433
AJUSTES_SSH=/etc/ssh/sshd_config.d/60-coretech-profesor.conf
ENTREGA="$HOME/acceso-profesor"
export COMPOSE_FILE="${COMPOSE_FILE:-docker-compose.prod.yml}"

sql() { docker compose exec -T db psql -U coretech -d coretech -v ON_ERROR_STOP=1 -q "$@"; }
recargar_ssh() { sudo systemctl try-reload-or-restart ssh; }

if [ "${1:-}" = "quitar" ]; then
  sql <<'SQL'
SELECT 'DROP OWNED BY profesor' FROM pg_roles WHERE rolname = 'profesor' \gexec
DROP ROLE IF EXISTS profesor;
SQL
  sudo rm -f "$AJUSTES_SSH"
  if id "$USUARIO" >/dev/null 2>&1; then
    sudo pkill -u "$USUARIO" || true
    sudo userdel --remove "$USUARIO"
  fi
  recargar_ssh
  rm -rf "$ENTREGA"
  echo "Acceso del docente eliminado."
  exit 0
fi
[ $# -eq 0 ] || { echo "Uso: $0 [quitar]"; exit 1; }

# Aplica el puerto local de la base y espera a que todo esté en marcha
docker compose up -d --wait

# --- Base de datos: usuario de solo lectura ---
CLAVE="$(openssl rand -hex 12)"
sql -v clave="$CLAVE" <<'SQL'
SELECT 'CREATE ROLE profesor LOGIN' WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'profesor') \gexec
ALTER ROLE profesor PASSWORD :'clave';
ALTER ROLE profesor SET default_transaction_read_only = on;
GRANT CONNECT ON DATABASE coretech TO profesor;
GRANT USAGE ON SCHEMA public TO profesor;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO profesor;
-- Las tablas que creen migraciones futuras también se podrán leer
ALTER DEFAULT PRIVILEGES FOR ROLE coretech IN SCHEMA public GRANT SELECT ON TABLES TO profesor;
REVOKE SELECT ON tokens_recuperacion, sesiones_cerradas, correo_sistema FROM profesor;
SQL

# --- SSH: usuario que solo puede abrir el túnel ---
id "$USUARIO" >/dev/null 2>&1 || sudo useradd --create-home --shell /usr/sbin/nologin "$USUARIO"

temporal="$(mktemp -d)"
trap 'rm -rf "$temporal"' EXIT
ssh-keygen -q -t rsa -b 4096 -m PEM -N "" -C "docente-coretech" -f "$temporal/llave"
sudo install -d -m 700 -o "$USUARIO" -g "$USUARIO" "/home/$USUARIO/.ssh"
sudo install -m 600 -o "$USUARIO" -g "$USUARIO" "$temporal/llave.pub" "/home/$USUARIO/.ssh/authorized_keys"
mkdir -p "$ENTREGA"
chmod 700 "$ENTREGA"
install -m 600 "$temporal/llave" "$ENTREGA/profesor.pem"

sudo tee "$AJUSTES_SSH" >/dev/null <<CONF
Match User $USUARIO
    PasswordAuthentication no
    AllowTcpForwarding local
    PermitOpen 127.0.0.1:$PUERTO localhost:$PUERTO
    AllowStreamLocalForwarding no
    AllowAgentForwarding no
    X11Forwarding no
    PermitTTY no
    ForceCommand /usr/sbin/nologin
CONF
sudo mkdir -p /run/sshd
if ! sudo "$(command -v sshd || echo /usr/sbin/sshd)" -t; then
  sudo rm -f "$AJUSTES_SSH"
  echo "La configuración de SSH no es válida: se deshizo el cambio." >&2
  exit 1
fi
recargar_ssh

echo
echo "Acceso del docente listo."
echo "  Túnel SSH:   usuario $USUARIO, puerto 22, llave $ENTREGA/profesor.pem"
echo "  PostgreSQL:  host 127.0.0.1, puerto $PUERTO, base coretech, usuario profesor"
echo "  Contraseña de la base (se muestra solo ahora): $CLAVE"
