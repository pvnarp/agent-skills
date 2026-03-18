# Container Patterns Reference

Quick-reference tables and checklists for containerization decisions.

## Multi-Stage Build Patterns by Language

### Node.js

```dockerfile
FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM node:20-alpine
WORKDIR /app
RUN apk add --no-cache tini
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/package*.json ./
RUN npm ci --omit=dev
USER node
ENTRYPOINT ["tini", "--"]
CMD ["node", "dist/index.js"]
```

Key: Use `tini` for PID 1 signal handling. Separate `npm ci --omit=dev` in final stage.

### Python

```dockerfile
FROM python:3.12-slim AS builder
WORKDIR /app
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

FROM python:3.12-slim
WORKDIR /app
COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"
COPY . .
USER nobody
CMD ["python", "-m", "myapp"]
```

Key: Use virtualenv in builder, copy whole venv to final stage. Avoids `--user` install path issues.

### Go

```dockerfile
FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.* ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o /app/server .

FROM scratch
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=builder /app/server /server
USER 65534
ENTRYPOINT ["/server"]
```

Key: `scratch` base (zero overhead). `-ldflags="-s -w"` strips debug info for smaller binary. Copy CA certs for HTTPS.

### Java (Spring Boot / Gradle)

```dockerfile
FROM eclipse-temurin:21-jdk-alpine AS builder
WORKDIR /app
COPY gradle/ gradle/
COPY gradlew build.gradle.kts settings.gradle.kts ./
RUN ./gradlew dependencies --no-daemon
COPY src/ src/
RUN ./gradlew bootJar --no-daemon

FROM eclipse-temurin:21-jre-alpine
WORKDIR /app
COPY --from=builder /app/build/libs/*.jar app.jar
RUN addgroup -S app && adduser -S app -G app
USER app
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
```

Key: Use JRE (not JDK) in final stage. Cache Gradle dependencies layer. Consider layered JARs for better caching.

### Rust

```dockerfile
FROM rust:1.77-alpine AS builder
WORKDIR /app
RUN apk add --no-cache musl-dev
COPY Cargo.toml Cargo.lock ./
RUN mkdir src && echo "fn main() {}" > src/main.rs
RUN cargo build --release
RUN rm -rf src
COPY src/ src/
RUN touch src/main.rs && cargo build --release

FROM scratch
COPY --from=builder /app/target/release/myapp /myapp
USER 65534
ENTRYPOINT ["/myapp"]
```

Key: Dummy build to cache dependencies. Musl for static binary. `scratch` final image.

## Base Image Comparison

| Base Image | Compressed Size | Shell | Package Manager | Security Surface | Debugging | Best For |
|-----------|----------------|-------|----------------|-----------------|-----------|----------|
| `scratch` | 0 MB | No | No | Minimal | None - must attach sidecar | Go, Rust static binaries |
| `distroless` | 2-20 MB | No | No | Very small | Limited - debug variant available | Java, Python, Node production |
| `alpine` | 3-5 MB | Yes (ash) | apk | Small | Good | Most production workloads |
| `-slim` (Debian) | 25-80 MB | Yes (bash) | apt | Medium | Good | Apps needing glibc, native extensions |
| Full (Debian/Ubuntu) | 100-300 MB | Yes (bash) | apt | Large | Full | Development, complex native deps |

### Decision Tree

```
Need a shell for debugging?
  NO  → Static binary? → YES → scratch
                       → NO  → distroless
  YES → Need glibc / native extensions?
          NO  → alpine
          YES → Need full toolchain?
                  NO  → -slim
                  YES → full (dev only)
```

## Docker Layer Caching Optimization

### Layer Order (Least to Most Frequently Changed)

```
1. Base image + system packages     (changes: rarely)
2. Language runtime setup           (changes: rarely)
3. Dependency manifests + install   (changes: weekly)
4. Source code copy                  (changes: every commit)
5. Build step                       (changes: every commit)
```

### Caching Patterns

| Pattern | When to Use | Example |
|---------|------------|---------|
| Separate COPY for deps | Always | `COPY package.json` before `COPY .` |
| Mount cache for package managers | CI with BuildKit | `RUN --mount=type=cache,target=/root/.npm npm ci` |
| Dummy build for compiled deps | Rust, Go | Copy manifests, build empty project, then copy real source |
| Cache busting with ARG | Periodic dependency updates | `ARG CACHE_BUST=1` before `RUN apt update` |
| BuildKit inline cache | CI pipelines | `docker build --build-arg BUILDKIT_INLINE_CACHE=1` |

### BuildKit Cache Mounts

```dockerfile
# npm
RUN --mount=type=cache,target=/root/.npm npm ci

# pip
RUN --mount=type=cache,target=/root/.cache/pip pip install -r requirements.txt

# go
RUN --mount=type=cache,target=/go/pkg/mod go mod download

# cargo
RUN --mount=type=cache,target=/usr/local/cargo/registry cargo build --release

# apt
RUN --mount=type=cache,target=/var/cache/apt apt-get install -y curl
```

## Health Check Patterns

| Type | Use When | Dockerfile Example |
|------|----------|-------------------|
| HTTP | Web servers, APIs | `HEALTHCHECK CMD wget -qO- http://localhost:3000/health \|\| exit 1` |
| TCP | Databases, message brokers | `HEALTHCHECK CMD nc -z localhost 5432 \|\| exit 1` |
| Command | Workers, custom checks | `HEALTHCHECK CMD /app/healthcheck \|\| exit 1` |

### Health Check Configuration

| Parameter | Default | Recommended | Notes |
|-----------|---------|-------------|-------|
| `--interval` | 30s | 10-30s | How often to check |
| `--timeout` | 30s | 5s | Max wait per check |
| `--start-period` | 0s | 10-60s | Grace period on startup (no failures counted) |
| `--retries` | 3 | 3 | Consecutive failures before "unhealthy" |

### Health Endpoint Design

```
GET /health       → 200 if app can serve requests
GET /health/ready → 200 if app + all dependencies are reachable
GET /health/live  → 200 if process is alive (for liveness probes)
```

| Check Level | What to Verify | Failure Means |
|------------|---------------|---------------|
| Liveness | Process is running, not deadlocked | Restart the container |
| Readiness | DB connected, cache reachable, deps healthy | Remove from load balancer |
| Startup | Initial data loaded, migrations done | Don't start health checks yet |

## Container Security Checklist

### Image Build

- [ ] Non-root USER directive in Dockerfile
- [ ] Base image pinned to specific version (tag + digest for critical)
- [ ] No secrets in any layer (ENV, COPY, ARG are all visible in image history)
- [ ] `.dockerignore` excludes `.env`, `.git`, credentials, test fixtures
- [ ] Minimal packages installed (no curl, wget, editors in production unless needed for healthcheck)
- [ ] Image scanned for CVEs before deploy (Trivy, Grype, Docker Scout)
- [ ] Multi-stage build so build tools are excluded from final image

### Runtime

- [ ] Read-only root filesystem where possible (`--read-only`)
- [ ] Tmpfs for writable directories (`--tmpfs /tmp`)
- [ ] No `--privileged` flag
- [ ] Drop all capabilities, add only what's needed (`--cap-drop ALL --cap-add NET_BIND_SERVICE`)
- [ ] Resource limits set (memory, CPU)
- [ ] No host network mode in production (`--network host`)
- [ ] Secrets injected via runtime env/mount, never baked in

### Capability Reference

| Capability | Purpose | Common Need |
|-----------|---------|-------------|
| `NET_BIND_SERVICE` | Bind to ports below 1024 | Web servers on port 80/443 |
| `CHOWN` | Change file ownership | Usually droppable |
| `SETUID` / `SETGID` | Change user/group | Usually droppable |
| `SYS_PTRACE` | Debug processes | Dev/debug only |
| `NET_RAW` | Raw sockets | Network tools only |

## Docker Compose vs Kubernetes

| Concern | Docker Compose | Kubernetes |
|---------|---------------|------------|
| Best for | Local dev, small deployments, CI | Production at scale |
| Scaling | Manual (`replicas` or `--scale`) | Auto-scaling (HPA, VPA) |
| Service discovery | Container name DNS | Service + DNS + Ingress |
| Secrets | `.env` files, Docker secrets | Kubernetes Secrets, external operators |
| Health checks | HEALTHCHECK in Dockerfile | Liveness, readiness, startup probes |
| Rolling updates | Limited (`deploy.update_config`) | Built-in with rollback |
| Load balancing | Basic round-robin | Flexible (Service, Ingress) |
| Config management | Env vars, mounted files | ConfigMaps, Secrets |
| Storage | Named volumes, bind mounts | PV, PVC, StorageClasses |
| Networking | Bridge network | CNI plugins, network policies |
| Complexity | Low | High |
| Ops team required | No | Typically yes |

### When to Use What

| Scenario | Use |
|----------|-----|
| Local development environment | Docker Compose |
| CI/CD test environment | Docker Compose |
| Single-server deployment (< 5 services) | Docker Compose |
| Multi-node production, need auto-scaling | Kubernetes |
| Multiple teams deploying independently | Kubernetes |
| Compliance requires network policies, RBAC | Kubernetes |
| Prototype / MVP | Docker Compose |

## Resource Limit Guidelines

| Workload Type | CPU Request | CPU Limit | Memory Request | Memory Limit | Notes |
|--------------|-------------|-----------|---------------|--------------|-------|
| API server (Node.js) | 100m-250m | 500m-1000m | 128Mi-256Mi | 512Mi | Node is single-threaded; scale horizontally |
| API server (Go) | 100m-250m | 500m-1000m | 64Mi-128Mi | 256Mi | Lower memory baseline than Node/Java |
| API server (Java) | 250m-500m | 1000m-2000m | 512Mi-1Gi | 1Gi-2Gi | JVM heap + metaspace; set -Xmx to 75% of limit |
| Background worker | 100m-500m | 500m-2000m | 128Mi-512Mi | 512Mi-2Gi | Depends on job type |
| Database (Postgres) | 250m-1000m | 2000m-4000m | 256Mi-1Gi | 1Gi-8Gi | Memory-hungry for caching |
| Cache (Redis) | 100m-250m | 500m | 64Mi-256Mi | Match `maxmemory` | Set `maxmemory` in Redis config |
| Reverse proxy (Nginx) | 50m-100m | 250m-500m | 32Mi-64Mi | 128Mi | Very lightweight |
| ML inference | 500m-2000m | 4000m+ | 1Gi-4Gi | 4Gi-16Gi | GPU limits separate |

### Resource Limit Rules

- **Request = guaranteed minimum.** Set to normal operating usage.
- **Limit = hard cap.** Set to peak expected usage + buffer.
- **Request:Limit ratio of 1:2 to 1:4** is a reasonable starting point.
- **OOMKilled?** Memory limit too low or you have a leak. Check before increasing.
- **CPU throttled?** CPU limit hit. May cause latency spikes. Consider raising or removing CPU limit.
- **Java/JVM:** Set `-Xmx` to 75% of memory limit (leave room for non-heap, native memory).
- **Node.js:** Set `--max-old-space-size` to ~75% of memory limit.
