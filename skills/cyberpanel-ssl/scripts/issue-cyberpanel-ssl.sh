#!/usr/bin/env bash
# ==============================================================================
# CyberPanel SSL Automation Tool for npms.pro and rsmmonaem.me VPS
# ==============================================================================

set -e

DOMAIN="$1"
VPS="${2:-npms.pro}"

if [ -z "$DOMAIN" ]; then
  echo "Usage: $0 <domain> [vps_host_or_ip]"
  echo "Examples:"
  echo "  $0 jyotishghor.com npms.pro"
  echo "  $0 mydomain.com rsmmonaem.me"
  exit 1
fi

# Clean protocol and slashes from domain input if user passed a URL
DOMAIN=$(echo "$DOMAIN" | sed -e 's|^[^/]*//||' -e 's|/.*$||' -e 's|^www\.||')

echo "=========================================================="
echo " Starting SSL Issuance for: $DOMAIN"
echo " Target VPS: $VPS"
echo "=========================================================="

# Check SSH connectivity
if ! ssh -o BatchMode=yes -o ConnectTimeout=5 "root@$VPS" "echo ok" >/dev/null 2>&1; then
  echo "[!] Cannot connect to root@$VPS using existing SSH key."
  echo "    Please verify SSH access or run:"
  echo "    ssh-copy-id -i ~/.ssh/id_ed25519 root@$VPS"
  exit 1
fi

echo "[1/5] Checking remote environment on $VPS..."
ssh "root@$VPS" bash -s <<REMOTE_SCRIPT
set -e

# Sanitize account.conf if corrupted
if [ -f /root/.acme.sh/account.conf ]; then
  sed -i '/To see a list of supported npm commands/,+2d' /root/.acme.sh/account.conf 2>/dev/null || true
fi

# Ensure ACME challenge webroot directory exists
mkdir -p /usr/local/lsws/Example/html/.well-known/acme-challenge
chmod -R 755 /usr/local/lsws/Example/html

# Check DNS
HAS_WWW=0
if host "www.$DOMAIN" >/dev/null 2>&1 || ping -c 1 -W 1 "www.$DOMAIN" >/dev/null 2>&1; then
  HAS_WWW=1
fi

echo "DNS Check: www.$DOMAIN reachable: \$HAS_WWW"

# Build acme.sh command
DOMAIN_ARGS="-d $DOMAIN"
if [ "\$HAS_WWW" -eq 1 ]; then
  DOMAIN_ARGS="\$DOMAIN_ARGS -d www.$DOMAIN"
fi

echo "[2/5] Issuing Let's Encrypt certificate via acme.sh..."
/root/.acme.sh/acme.sh --issue \$DOMAIN_ARGS \
  -w /usr/local/lsws/Example/html \
  -k ec-256 \
  --force \
  --server letsencrypt

echo "[3/5] Installing certificate to /etc/letsencrypt/live/$DOMAIN/..."
mkdir -p /etc/letsencrypt/live/$DOMAIN
/root/.acme.sh/acme.sh --install-cert -d "$DOMAIN" --ecc \
  --key-file "/etc/letsencrypt/live/$DOMAIN/privkey.pem" \
  --fullchain-file "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" \
  --reloadcmd "/usr/local/lsws/bin/lswsctrl restart"

echo "[4/5] Restarting OpenLiteSpeed web server..."
/usr/local/lsws/bin/lswsctrl restart

REMOTE_SCRIPT

echo "[5/5] Verifying HTTPS response..."
sleep 2

VERIFY_OUT=$(curl -Iv "https://$DOMAIN" 2>&1 || true)
if echo "$VERIFY_OUT" | grep -q "SSL certificate verify ok"; then
  echo "=========================================================="
  echo " [SUCCESS] SSL Certificate successfully issued and verified!"
  echo " Domain: https://$DOMAIN"
  echo " Server: $VPS"
  echo "=========================================================="
else
  echo "[!] Verification note:"
  echo "$VERIFY_OUT" | grep -E "Server certificate|issuer|expire date|SSL certificate" || echo "$VERIFY_OUT" | head -n 25
fi
