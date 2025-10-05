# 本地 Caddy HTTP/2 + HTTP/3 调试环境

该项目使用 **Caddy** 构建支持 HTTP/2、HTTP/3、强缓存与协商缓存的本地调试环境，配置简单，易于学习和验证。

> 🎯 相比原来的 Nginx 方案，Caddy 无需复杂编译，自动支持 HTTP/2 和 HTTP/3！

## 目录结构

```
.
├── Dockerfile          # 基于 Caddy 官方镜像，超级简单
├── Caddyfile          # Caddy 配置文件（类似 nginx.conf）
├── docker-compose.yml # 本地启动入口
├── html/              # 示例站点与静态资源
│   ├── index.html
│   ├── assets/        # 强缓存演示（7天）
│   └── api/time.json  # 协商缓存演示（ETag）
├── certs/             # 自签名 TLS 证书
└── logs/              # Caddy 日志目录
```

## 快速开始

### 1. 启动服务

```bash
# 构建并启动
docker compose up --build -d

# 查看日志
docker compose logs -f
```

### 2. 访问测试

- **HTTP**: http://localhost:8080 (自动跳转 HTTPS)
- **HTTPS/HTTP2**: https://localhost:8443
- **HTTPS/HTTP3**: 同上 (Caddy 自动支持，浏览器会自动升级)

> 💡 自签证书会提示不安全，点击"继续访问"即可，或使用 `curl --insecure`

### 3. 验证协议和缓存

#### 查看 HTTP/2 协议

```bash
curl --insecure --http2 -I https://localhost:8443/
```

#### 查看 HTTP/3 协议（需 curl 支持 HTTP/3）

```bash
# macOS 安装支持 HTTP/3 的 curl
brew install curl-openssl

# 验证 HTTP/3
curl --insecure --http3 -I https://localhost:8443/
```

#### 强缓存验证（/assets/ 下文件缓存 7 天）

```bash
curl --insecure -I https://localhost:8443/assets/style.css
# 查看响应头: Cache-Control: public, max-age=604800, immutable
```

#### 协商缓存验证（ETag + If-None-Match）

```bash
# 1. 首次请求，获取 ETag
curl --insecure -I https://localhost:8443/api/time

# 2. 带 ETag 再次请求，应返回 304
ETAG=$(curl --insecure -I https://localhost:8443/api/time 2>/dev/null | grep -i etag | awk '{print $2}' | tr -d '\r')
curl --insecure -H "If-None-Match: $ETAG" -I https://localhost:8443/api/time
# 应返回: 304 Not Modified
```

#### 修改文件验证 ETag 变化

```bash
# 修改 html/api/time.json 内容后
curl --insecure -I https://localhost:8443/api/time
# ETag 值会改变，说明协商缓存生效
```

## 核心功能说明

### ✅ HTTP/2 & HTTP/3

- Caddy **自动启用** HTTP/2 和 HTTP/3，无需任何配置
- 浏览器会自动协商使用最新协议

### ✅ 协商缓存（ETag）

- Caddy **自动生成** ETag 和 Last-Modified
- 首页和 `/api/time` 使用 `Cache-Control: no-cache`（需验证）
- 文件未改变时返回 `304 Not Modified`

### ✅ 强缓存

- `/assets/*` 静态资源使用 `Cache-Control: public, max-age=604800, immutable`
- 浏览器会直接使用本地缓存 7 天，无需请求服务器

### ✅ 调试日志

- 日志保存在 `./logs/access.log`
- JSON 格式，包含协议版本、请求时间等信息

## 常见问题

### 如何查看请求使用的协议？

**浏览器 DevTools:**

1. 打开 F12 开发者工具
2. Network 标签 → 右键表头 → 勾选 "Protocol"
3. 查看 `h2`（HTTP/2）或 `h3`（HTTP/3）

**curl 命令:**

```bash
curl --insecure -I https://localhost:8443/ -w "\nProtocol: %{http_version}\n"
```

### 为什么看不到 HTTP/3？

1. **浏览器支持**: Chrome/Edge 默认支持，Safari 需开启实验特性
2. **网络环境**: 部分防火墙会阻止 UDP 443 端口
3. **首次访问**: 浏览器第一次访问用 HTTP/2，服务器返回 `Alt-Svc` 头后才升级到 HTTP/3

### 如何修改缓存策略？

编辑 `Caddyfile` 文件：

```caddy
# 修改强缓存时长（改为 1 天）
@assets {
    path /assets/*
}
header @assets {
    Cache-Control "public, max-age=86400"  # 86400秒 = 1天
}
```

重启服务：

```bash
docker compose restart
```

## 停止与清理

```bash
# 停止服务
docker compose down

# 清理所有（包括 volume）
docker compose down -v

# 清理镜像
docker image rm caddy-http3
```

## 进阶学习

### 对比 Nginx vs Caddy

| 特性        | Nginx (原方案)        | Caddy (新方案) |
| ----------- | --------------------- | -------------- |
| HTTP/3 支持 | 需编译 quiche，超复杂 | 自动支持 ✅    |
| ETag 生成   | 需手动配置 `etag on;` | 自动生成 ✅    |
| 证书管理    | 手动配置              | 自动申请/续期  |
| 配置复杂度  | 中等                  | 极简 ✅        |
| 镜像大小    | ~500MB (编译)         | ~50MB          |
| 构建时间    | 5-10 分钟             | 10 秒 ✅       |

### 实际生产环境建议

- **Caddy**: 适合中小型项目、快速原型、自动 HTTPS
- **Nginx**: 适合高并发、需要精细控制、已有配置的场景

---

**Happy Learning! 🚀**

有问题请查看 `logs/access.log` 日志文件
