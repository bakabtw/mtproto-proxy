#!/bin/bash

if [ ! -z "$DEBUG" ]; then set -x; fi
mkdir /data 2>/dev/null >/dev/null

# Set default number of workers to 2 if not specified
if [ -z "$WORKERS" ]; then
  WORKERS=2
fi

echo "####"
echo "#### Telegram Proxy"
echo "####"
echo

# Determine the secret to use for the proxy. The secret can be provided in 2 ways (in order of precedence):
# 1. Explicitly via the $SECRET environment variable.
# 2. Via a file at /data/secret (this allows for secrets to be provided via Docker volumes).
SECRET_CMD=""
if [ ! -z "$SECRET" ]; then
  echo "[+] Using the explicitly passed secret: '$SECRET'."
elif [ -f /data/secret ]; then
  SECRET="$(cat /data/secret)"
  echo "[+] Using the secret in /data/secret: '$SECRET'."
else
  echo "[*] No secret provided."
  exit 1
fi

# Validate the secret format
if echo "$SECRET" | grep -qE '^[0-9a-fA-F]{32}(,[0-9a-fA-F]{32}){,15}$'; then
  SECRET="$(echo "$SECRET" | tr '[:upper:]' '[:lower:]')"
  SECRET_CMD="-S $(echo "$SECRET" | sed 's/,/ -S /g')"
  echo -- "$SECRET_CMD" > /data/secret_cmd
  echo "$SECRET" > /data/secret
else
  echo '[F] Bad secret format: should be 32 hex chars (for 16 bytes) for every secret; secrets should be comma-separated.'
  exit 1
fi

# Determine the tag to use for the proxy. The tag can be provided via the $TAG environment variable.
if [ ! -z "$TAG" ]; then
  echo "[+] Using the explicitly passed tag: '$TAG'."
fi

TAG_CMD=""
if [[ ! -z "$TAG" ]]; then
  if echo "$TAG" | grep -qE '^[0-9a-fA-F]{32}$'; then
    TAG="$(echo "$TAG" | tr '[:upper:]' '[:lower:]')"
    TAG_CMD="-P $TAG"
  else
    echo '[!] Bad tag format: should be 32 hex chars (for 16 bytes).'
    echo '[!] Continuing.'
  fi
fi

# Determine if FakeTLS should be enabled based on the $FAKETLS_DOMAIN environment variable. If enabled, validate the domain format.
FAKETLS_DOMAIN="${FAKETLS_DOMAIN}"
FAKETLS_CMD=""
if [[ ! -z "$FAKETLS_DOMAIN" ]]; then
  if echo "$FAKETLS_DOMAIN" | grep -qE '^([A-Za-z0-9-]+\.)+[A-Za-z]{2,63}$'; then
    FAKETLS_CMD="-D $FAKETLS_DOMAIN"
  else
    echo "[F] Bad FakeTLS domain format: '$FAKETLS_DOMAIN'."
    exit 6
  fi
fi

# # Update telegram backends
# CONFIG=/etc/telegram/backend.conf
# curl -s https://core.telegram.org/getProxyConfig -o $CONFIG || {
#   echo '[F] Cannot download proxy configuration from Telegram servers.'
#   exit 2
# }

# # Update telegram secrets
# TG_SECRETS="/etc/telegram/secrets"
# curl -s https://core.telegram.org/getProxySecret -o $TG_SECRETS || {
#   echo '[F] Cannot download proxy secrets from Telegram servers.'
#   exit 2
# }

# Determine the external and internal IP addresses
IP="$(curl -s -4 "https://digitalresistance.dog/myIp")"
INTERNAL_IP="$(ip -4 route get 8.8.8.8 | grep '^8\.8\.8\.8\s' | grep -Po 'src\s+\d+\.\d+\.\d+\.\d+' | awk '{print $2}')"

if [[ -z "$IP" ]]; then
  echo "[F] Cannot determine external IP address."
  exit 3
fi

if [[ -z "$INTERNAL_IP" ]]; then
  echo "[F] Cannot determine internal IP address."
  exit 4
fi

# Display the final configuration
echo "[*] Final configuration:"
I=1
echo "$SECRET" | tr ',' '\n' | while read S; do
  echo "[*]   Secret $I: $S"
  echo "[*]   tg:// link for secret $I auto configuration: tg://proxy?server=${IP}&port=443&secret=${S}"
  echo "[*]   t.me link for secret $I: https://t.me/proxy?server=${IP}&port=443&secret=${S}"
  I=$(($I+1))
done


[ ! -z "$TAG" ] && echo "[*]   Tag: $TAG" || echo "[*]   Tag: no tag"
[[ ! -z "$FAKETLS_CMD" ]] && echo "[*]   FakeTLS: enabled ($FAKETLS_DOMAIN)" || echo "[*]   FakeTLS: disabled"

echo "[*]   External IP: $IP"
echo "[*]   Internal IP: $INTERNAL_IP"
echo
echo '[+] Starting proxy...'
sleep 1

exec /usr/local/bin/mtproto-proxy $FAKETLS_CMD -p 2398 -H 443 -M "$WORKERS" -C 60000 --aes-pwd "$TG_SECRETS" -u root $CONFIG --allow-skip-dh --nat-info "$INTERNAL_IP:$IP" $SECRET_CMD $TAG_CMD
