#!/usr/bin/env bash
# =============================================================
# SMAPA - Unidad 3 - Equipo 2 - Parte B y Parte D (host)
# Endurece EC2-Edge o EC2-Core. Se ejecuta EN la instancia:
#
#   sudo /opt/smapa/infrastructure/host/endurecer-host.sh
#
# Detecta el nodo por el nombre del equipo (ec2-edge / ec2-core) y aplica:
#   1. SSH: solo llave, sin root, AllowUsers, intentos y tiempos acotados,
#      algoritmos modernos (drop-in /etc/ssh/sshd_config.d/10-smapa.conf)
#   2. fail2ban para sshd
#   3. Actualizaciones de seguridad automaticas (unattended-upgrades)
#   4. Servicios innecesarios desactivados y parametros del kernel (sysctl)
#   5. Firewall del host: UFW (entrada al propio host) + cadena SMAPA-ENTRADA
#      en DOCKER-USER (puertos publicados por Docker, que UFW no ve)
#
# Es idempotente: se puede volver a ejecutar sin duplicar reglas.
# Antes de recargar SSH valida la configuracion (sshd -t): si hay un
# error, no la aplica y no se pierde el acceso.
# =============================================================
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Ejecutar con sudo"; exit 1; }

NODO=$(hostname -s)
case "$NODO" in ec2-edge|ec2-core) ;; *) echo "Nodo desconocido: $NODO (se espera ec2-edge o ec2-core)"; exit 1 ;; esac
IP_EDGE=172.31.100.10
IP_CORE=172.31.101.10
export DEBIAN_FRONTEND=noninteractive

paso() { printf '\n==> %s\n' "$*"; }

# -------------------------------------------------------------
paso "1. SSH ($NODO)"
# En Edge se permite reenvio local: lo usan ProxyJump (hacia Core) y el
# tunel a Grafana/Prometheus. En Core no se permite ningun reenvio.
if [ "$NODO" = ec2-edge ]; then REENVIO=local; else REENVIO=no; fi
cat > /etc/issue.net <<'EOF'
Acceso restringido al personal autorizado del proyecto SMAPA (equipo 2).
Toda actividad queda registrada.
EOF
cat > /etc/ssh/sshd_config.d/10-smapa.conf <<EOF
# SMAPA - Unidad 3 (Parte B). Este archivo se lee antes que los demas:
# en sshd gana el primer valor, asi que estas directivas prevalecen.
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
AuthenticationMethods publickey
PermitEmptyPasswords no
AllowUsers ubuntu
MaxAuthTries 3
MaxSessions 4
LoginGraceTime 30
ClientAliveInterval 300
ClientAliveCountMax 2
X11Forwarding no
AllowAgentForwarding no
AllowTcpForwarding $REENVIO
PermitTunnel no
GatewayPorts no
PermitUserEnvironment no
LogLevel VERBOSE
Banner /etc/issue.net
# Criptografia (ver mapa criptografico): intercambio de llaves post-cuantico
# hibrido y curve25519, cifrado autenticado (AEAD) y MAC encrypt-then-MAC.
KexAlgorithms sntrup761x25519-sha512@openssh.com,curve25519-sha256,curve25519-sha256@libssh.org
Ciphers chacha20-poly1305@openssh.com,aes256-gcm@openssh.com,aes128-gcm@openssh.com
MACs hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com
EOF
chmod 644 /etc/ssh/sshd_config.d/10-smapa.conf
if sshd -t; then
  systemctl reload ssh 2>/dev/null || systemctl restart ssh
  echo "    sshd recargado."
else
  rm -f /etc/ssh/sshd_config.d/10-smapa.conf
  echo "    ERROR: sshd -t rechazo la configuracion; se retiro el archivo y SSH queda como estaba."
  exit 1
fi

# -------------------------------------------------------------
paso "2. fail2ban"
apt-get update -qq
apt-get install -y -qq fail2ban python3-systemd > /dev/null
cat > /etc/fail2ban/jail.d/10-smapa.local <<EOF
[DEFAULT]
# Nunca bloquear a la propia red del equipo (Edge salta hacia Core)
ignoreip = 127.0.0.1/8 ::1 $IP_EDGE $IP_CORE
bantime  = 1h
findtime = 10m
maxretry = 3
banaction = iptables-multiport

[sshd]
enabled = true
backend = systemd
mode    = aggressive
EOF
systemctl enable fail2ban > /dev/null 2>&1
systemctl restart fail2ban
sleep 2
fail2ban-client status sshd | sed 's/^/    /'

# -------------------------------------------------------------
paso "3. Actualizaciones de seguridad automaticas"
apt-get install -y -qq unattended-upgrades apt-listchanges > /dev/null
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF
cat > /etc/apt/apt.conf.d/52smapa-unattended <<'EOF'
// Solo parches de seguridad de Ubuntu. Sin reinicio automatico: un reinicio
// detendria la aplicacion; se programa a mano (riesgo residual documentado).
Unattended-Upgrade::Automatic-Reboot "false";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
EOF
systemctl enable --now unattended-upgrades > /dev/null 2>&1
echo "    Parches de seguridad pendientes que se aplican ahora:"
unattended-upgrade -v 2>&1 | grep -E "^(Packages that will be upgraded|All upgrades installed|No packages found)" | sed 's/^/    /' || true

# -------------------------------------------------------------
paso "4. Servicios innecesarios y kernel"
# snapd NO se quita: en las AMI de Ubuntu, el agente de Session Manager
# (amazon-ssm-agent) viene como snap.
for s in multipathd udisks2 ModemManager fwupd; do
  if systemctl list-unit-files "$s.service" > /dev/null 2>&1 && systemctl is-enabled "$s" > /dev/null 2>&1; then
    systemctl disable --now "$s" > /dev/null 2>&1 && echo "    desactivado: $s"
  fi
done
for p in telnet ftp rsh-client talk; do
  dpkg -s "$p" > /dev/null 2>&1 && apt-get purge -y -qq "$p" > /dev/null && echo "    desinstalado: $p"
done
cat > /etc/sysctl.d/80-smapa-hardening.conf <<'EOF'
# SMAPA - Unidad 3. No se toca net.ipv4.ip_forward: Docker y el NAT de Edge lo necesitan.
kernel.kptr_restrict = 2
kernel.dmesg_restrict = 1
kernel.unprivileged_bpf_disabled = 1
net.core.bpf_jit_harden = 2
fs.suid_dumpable = 0
net.ipv4.tcp_syncookies = 1
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.secure_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0
net.ipv4.conf.all.log_martians = 1
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0
EOF
sysctl -q --system
echo "    sysctl aplicado (/etc/sysctl.d/80-smapa-hardening.conf)"

# -------------------------------------------------------------
paso "5. Firewall del host"
apt-get install -y -qq ufw > /dev/null
# UFW protege el propio host (cadena INPUT). Politica: negar todo lo entrante.
ufw --force reset > /dev/null
ufw default deny incoming > /dev/null
ufw default allow outgoing > /dev/null
ufw default deny routed > /dev/null
if [ "$NODO" = ec2-edge ]; then
  ufw limit 22/tcp comment 'SSH (el Security Group ya restringe el origen)' > /dev/null
else
  ufw allow from "$IP_EDGE" to any port 22 proto tcp comment 'SSH solo desde el bastion (Edge)' > /dev/null
fi
ufw logging low > /dev/null
ufw --force enable > /dev/null
ufw status verbose | sed 's/^/    /'

# Docker publica puertos con DNAT en PREROUTING: ese trafico va por FORWARD,
# no por INPUT, asi que UFW no lo ve. Docker reserva la cadena DOCKER-USER
# para reglas propias. Se crea SMAPA-ENTRADA y se salta a ella solo con el
# trafico que entra por la interfaz de red ($IF); el trafico que generan los
# contenedores hacia afuera no pasa por esta cadena.
cat > /usr/local/sbin/smapa-firewall.sh <<FW
#!/bin/bash
# SMAPA - reglas de DOCKER-USER para $NODO (las reaplica smapa-firewall.service)
set -e
IF=\$(ip route show default | awk '{print \$5; exit}')
iptables -N DOCKER-USER 2>/dev/null || true
iptables -N SMAPA-ENTRADA 2>/dev/null || iptables -F SMAPA-ENTRADA
iptables -A SMAPA-ENTRADA -m conntrack --ctstate RELATED,ESTABLISHED -j RETURN
FW
if [ "$NODO" = ec2-edge ]; then
  cat >> /usr/local/sbin/smapa-firewall.sh <<FW
# Publico: solo HTTP y HTTPS del gateway (puerto ORIGINAL, antes del DNAT)
iptables -A SMAPA-ENTRADA -p tcp -m conntrack --ctorigdstport 80 -j RETURN
iptables -A SMAPA-ENTRADA -p tcp -m conntrack --ctorigdstport 443 -j RETURN
# EC2-Core: envia sus logs a Loki (3100) y sale a Internet por este NAT
iptables -A SMAPA-ENTRADA -s $IP_CORE -j RETURN
FW
else
  cat >> /usr/local/sbin/smapa-firewall.sh <<FW
# Solo EC2-Edge llega a los puertos publicados en la IP privada:
# PHP-FPM 9001-9006, IA 8000, exporters 9104/9105 y Alloy 12345
iptables -A SMAPA-ENTRADA -s $IP_EDGE -p tcp -m conntrack --ctorigdstport 9001:9006 -j RETURN
iptables -A SMAPA-ENTRADA -s $IP_EDGE -p tcp -m conntrack --ctorigdstport 8000 -j RETURN
iptables -A SMAPA-ENTRADA -s $IP_EDGE -p tcp -m conntrack --ctorigdstport 9104 -j RETURN
iptables -A SMAPA-ENTRADA -s $IP_EDGE -p tcp -m conntrack --ctorigdstport 9105 -j RETURN
iptables -A SMAPA-ENTRADA -s $IP_EDGE -p tcp -m conntrack --ctorigdstport 12345 -j RETURN
FW
fi
cat >> /usr/local/sbin/smapa-firewall.sh <<'FW'
# Todo lo demas que entra hacia un contenedor: se registra y se descarta
iptables -A SMAPA-ENTRADA -m limit --limit 6/min -j LOG --log-prefix "SMAPA-DESCARTE: "
iptables -A SMAPA-ENTRADA -j DROP
# Salto desde DOCKER-USER (una sola vez, en la primera posicion)
iptables -C DOCKER-USER -i "$IF" -j SMAPA-ENTRADA 2>/dev/null || iptables -I DOCKER-USER 1 -i "$IF" -j SMAPA-ENTRADA
FW
# En Edge, el NAT (smapa-nat) inserta sus reglas ACCEPT arriba de DOCKER-USER;
# el trafico de Core ademas queda permitido explicitamente en SMAPA-ENTRADA.
chmod 755 /usr/local/sbin/smapa-firewall.sh
cat > /etc/systemd/system/smapa-firewall.service <<'UNIT'
[Unit]
Description=SMAPA - reglas de firewall para los puertos publicados por Docker
After=docker.service smapa-nat.service
Requires=docker.service
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/smapa-firewall.sh
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable smapa-firewall.service > /dev/null 2>&1
systemctl restart smapa-firewall.service
[ "$NODO" = ec2-edge ] && systemctl restart smapa-nat.service 2>/dev/null || true
iptables -L DOCKER-USER -v -n --line-numbers | sed 's/^/    /'
echo
iptables -L SMAPA-ENTRADA -v -n --line-numbers | sed 's/^/    /'

paso "Listo ($NODO)"
cat <<EOF
Comprueba desde OTRA terminal, sin cerrar esta, que todavia puedes entrar:
  ssh smapa-edge        (y ssh smapa-core)
Si algo falla, desde esta sesion:
  sudo rm /etc/ssh/sshd_config.d/10-smapa.conf && sudo systemctl reload ssh
  sudo ufw disable
EOF
