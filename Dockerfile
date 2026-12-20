# Harbor multi-country residential gateway (Railway / any amd64 container PaaS, >=512MB RAM)
# Binaries are downloaded/built at image build time; no secrets in the image
# (CLIENT_ID / FEED_TOKEN come from environment variables at runtime).
FROM golang:1.23-alpine AS refresh-build
WORKDIR /src
COPY refresh/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -o /refresh .

FROM alpine:3.20
RUN apk add --no-cache ca-certificates curl tar unzip \
 && curl -sL -o /tmp/core.gz https://github.com/MetaCubeX/mihomo/releases/download/v1.19.35/mihomo-linux-amd64-v1.19.35.gz \
 && gunzip /tmp/core.gz && mv /tmp/core /usr/local/bin/core \
 && curl -sL -o /tmp/edge.tar.gz https://github.com/caddyserver/caddy/releases/download/v2.8.4/caddy_2.8.4_linux_amd64.tar.gz \
 && tar -xzf /tmp/edge.tar.gz -C /tmp caddy && mv /tmp/caddy /usr/local/bin/edge \
 && rm -f /tmp/edge.tar.gz \
 && curl -sL -o /tmp/front.zip https://github.com/XTLS/Xray-core/releases/download/v25.1.30/Xray-linux-64.zip \
 && unzip -o /tmp/front.zip xray -d /tmp && mv /tmp/xray /usr/local/bin/front && rm -f /tmp/front.zip
COPY --from=refresh-build /refresh /usr/local/bin/refresh
COPY rootfs/ /
RUN chmod +x /usr/local/bin/start.sh /usr/local/bin/core /usr/local/bin/edge /usr/local/bin/refresh /usr/local/bin/front
EXPOSE 8080
CMD ["/bin/sh", "/usr/local/bin/start.sh"]
