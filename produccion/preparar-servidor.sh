#!/usr/bin/env bash
# Prepara un servidor Ubuntu LTS limpio para NutriSaaS. Es IDEMPOTENTE: se puede repetir sin romper nada.
#
#   sudo LLAVE_SSH_PUBLICA="ssh-ed25519 AAAA... despliegue" bash preparar-servidor.sh
#
# Qué hace:
#   1. crea el usuario sin privilegios "despliegue" (solo entra con llave SSH);
#   2. deshabilita el acceso por SSH como root y con contraseña;
#   3. activa el firewall (ufw: solo 22, 80 y 443) y fail2ban;
#   4. activa las actualizaciones automáticas de seguridad;
#   5. instala Docker Engine y el plugin Compose desde el repositorio oficial de Docker;
#   6. crea /opt/nutrisaas con docker-compose.prod.yml, Caddyfile y .env.prod (permisos 600).
#
# Variables:
#   LLAVE_SSH_PUBLICA  (obligatoria) llave pública SSH del usuario de despliegue (la privada va en los secrets de GitHub).
#   USUARIO_DESPLIEGUE (opcional, "despliegue")
#   OMITIR             (opcional) pasos a saltar separados por espacio: firewall docker (solo para pruebas en contenedores).
# Debe ejecutarse desde la carpeta produccion/ del repositorio (copia docker-compose.prod.yml, Caddyfile y .env.prod.example).
set -euo pipefail

USUARIO="${USUARIO_DESPLIEGUE:-despliegue}"
DESTINO=/opt/nutrisaas
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OMITIR="${OMITIR:-}"

paso()   { printf '\n==> %s\n' "$*"; }
omitir() { [[ " $OMITIR " == *" $1 "* ]]; }

[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo." >&2; exit 1; }
[[ -n "${LLAVE_SSH_PUBLICA:-}" ]] || { echo "Falta LLAVE_SSH_PUBLICA (la llave PÚBLICA ssh-ed25519 del despliegue)." >&2; exit 1; }
[[ "$LLAVE_SSH_PUBLICA" == ssh-* ]] || { echo "LLAVE_SSH_PUBLICA no parece una llave pública SSH (debe empezar con ssh-)." >&2; exit 1; }
for f in docker-compose.prod.yml Caddyfile .env.prod.example; do
  [[ -f "$AQUI/$f" ]] || { echo "No encuentro $f junto al script ($AQUI)." >&2; exit 1; }
done
. /etc/os-release
[[ "${ID:-}" == ubuntu ]] || { echo "Pensado para Ubuntu LTS (detecté ${ID:-desconocido})." >&2; exit 1; }
export DEBIAN_FRONTEND=noninteractive

paso "1/6 Usuario sin privilegios: $USUARIO"
if ! id "$USUARIO" >/dev/null 2>&1; then
  adduser --disabled-password --gecos "Despliegue NutriSaaS" "$USUARIO"
fi
install -d -m 700 -o "$USUARIO" -g "$USUARIO" "/home/$USUARIO/.ssh"
grep -qxF "$LLAVE_SSH_PUBLICA" "/home/$USUARIO/.ssh/authorized_keys" 2>/dev/null \
  || echo "$LLAVE_SSH_PUBLICA" >> "/home/$USUARIO/.ssh/authorized_keys"
chown "$USUARIO:$USUARIO" "/home/$USUARIO/.ssh/authorized_keys"; chmod 600 "/home/$USUARIO/.ssh/authorized_keys"

paso "2/6 SSH: sin root y sin contraseña"
# Solo se cierra la contraseña si ya hay una llave instalada (evita quedarse fuera).
if [[ -s "/home/$USUARIO/.ssh/authorized_keys" ]]; then
  apt-get update -qq && apt-get install -y -qq openssh-server >/dev/null
  cat > /etc/ssh/sshd_config.d/00-nutrisaas.conf <<CONF
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
CONF
  # sshd usa el PRIMER valor que lee: el prefijo 00- hace que gane sobre los de cloud-init (50-cloud-init.conf).
  if sshd -t; then
    systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || echo "   (sshd no se recargó: sin systemd; se aplicará al reiniciar)"
  else
    rm -f /etc/ssh/sshd_config.d/00-nutrisaas.conf; echo "sshd -t falló; se revirtió la configuración." >&2; exit 1
  fi
fi

if omitir firewall; then paso "3/6 Firewall: OMITIDO"; else
  paso "3/6 Firewall (ufw) y fail2ban"
  apt-get install -y -qq ufw fail2ban >/dev/null
  ufw default deny incoming >/dev/null; ufw default allow outgoing >/dev/null
  ufw allow 22/tcp >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443/tcp >/dev/null
  ufw --force enable >/dev/null
  cat > /etc/fail2ban/jail.d/nutrisaas.local <<'CONF'
[sshd]
enabled = true
maxretry = 5
findtime = 10m
bantime = 1h
CONF
  systemctl enable --now fail2ban >/dev/null 2>&1 || true
  systemctl restart fail2ban >/dev/null 2>&1 || true
fi

paso "4/6 Actualizaciones automáticas de seguridad"
apt-get install -y -qq unattended-upgrades curl jq >/dev/null
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'CONF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
CONF

if omitir docker; then paso "5/6 Docker: OMITIDO"; else
  paso "5/6 Docker Engine y Compose (repositorio oficial)"
  if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
    apt-get install -y -qq ca-certificates curl >/dev/null
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${UBUNTU_CODENAME:-$VERSION_CODENAME} stable" \
      > /etc/apt/sources.list.d/docker.list
    apt-get update -qq
    apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin >/dev/null
  fi
  # Registros con rotación: un contenedor ruidoso no debe llenar el disco.
  if [[ ! -f /etc/docker/daemon.json ]]; then
    install -d /etc/docker
    cat > /etc/docker/daemon.json <<'CONF'
{ "log-driver": "json-file", "log-opts": { "max-size": "10m", "max-file": "3" } }
CONF
    systemctl restart docker 2>/dev/null || true
  fi
  systemctl enable --now docker >/dev/null 2>&1 || true
  # Quien está en el grupo docker equivale a root en la máquina: solo el usuario de despliegue.
  usermod -aG docker "$USUARIO"
fi

paso "6/6 $DESTINO"
install -d -m 750 -o "$USUARIO" -g "$USUARIO" "$DESTINO"
install -m 640 -o "$USUARIO" -g "$USUARIO" "$AQUI/docker-compose.prod.yml" "$DESTINO/docker-compose.prod.yml"
install -m 640 -o "$USUARIO" -g "$USUARIO" "$AQUI/Caddyfile" "$DESTINO/Caddyfile"
install -m 640 -o "$USUARIO" -g "$USUARIO" "$AQUI/.env.prod.example" "$DESTINO/.env.prod.example"
if [[ ! -f "$DESTINO/.env.prod" ]]; then
  install -m 600 -o "$USUARIO" -g "$USUARIO" "$AQUI/.env.prod.example" "$DESTINO/.env.prod"
  echo "   Se creó $DESTINO/.env.prod vacío (600): complétalo con los valores reales."
fi
chmod 600 "$DESTINO/.env.prod"

paso "Listo"
echo "Prueba en OTRA terminal ANTES de cerrar esta:  ssh $USUARIO@<IP>"
echo "Luego completa $DESTINO/.env.prod y arranca con:"
echo "  cd $DESTINO && docker compose --env-file .env.prod -f docker-compose.prod.yml up -d"
