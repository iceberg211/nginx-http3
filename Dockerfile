FROM caddy:2-alpine

# 复制 Caddyfile 配置
COPY Caddyfile /etc/caddy/Caddyfile

# 复制网站内容
COPY html /srv

# 复制 SSL 证书（用于本地调试）
COPY certs /etc/caddy/certs

# Caddy 自动支持 HTTP/2 和 HTTP/3
# 443/udp 用于 HTTP/3 (QUIC)
EXPOSE 80 443 443/udp

# 创建日志目录
RUN mkdir -p /var/log/caddy

# Caddy 会自动运行
