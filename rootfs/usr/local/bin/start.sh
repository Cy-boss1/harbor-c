#!/bin/sh
# Starts core (Mihomo) + refresh + edge (Caddy). Secrets come from env, never baked into the image.
set -e
: "${CLIENT_ID:?set CLIENT_ID env to a uuid}"
: "${FEED_TOKEN:?set FEED_TOKEN env}"
DOMAIN="${PUBLIC_DOMAIN:-${RAILWAY_PUBLIC_DOMAIN:-localhost}}"
mkdir -p /tmp/lists /etc/app/feed /tmp/app
for f in /etc/app/seeds/*.yaml; do
  b=$(basename "$f")
  [ -f "/tmp/lists/$b" ] || cp "$f" "/tmp/lists/$b"
done
cp /etc/app/core.yaml /tmp/app/core.yaml
sed "s/__CLIENT_ID__/${CLIENT_ID}/g" /etc/app/xray.json > /tmp/app/xray.json
sed "s/__FEED_TOKEN__/${FEED_TOKEN}/g" /etc/app/edge.conf > /tmp/app/edge.conf
# combined subscription (base64 vless list, one link per country path)
LINKS=""
for cc in jp kr us ca vn th mx ar ae ec hu ua ru fr dk; do
  CC=$(echo "$cc" | tr 'a-z' 'A-Z')
  LINK="vless://${CLIENT_ID}@${DOMAIN}:443?encryption=none&security=tls&sni=${DOMAIN}&fp=chrome&type=ws&host=${DOMAIN}&path=%2Fch%2F${cc}#${CC}-Home"
  LINKS="${LINKS}${LINK}
"
done
printf '%s' "$LINKS" | base64 | tr -d '\n' > /etc/app/feed/list.txt
/usr/local/bin/core -d /tmp -f /tmp/app/core.yaml &
/usr/local/bin/front run -c /tmp/app/xray.json &
/usr/local/bin/refresh &
exec /usr/local/bin/edge run --config /tmp/app/edge.conf --adapter caddyfile
