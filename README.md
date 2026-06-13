# 🐳 Day 06 — Multi-Stage Dockerfile for Node.js App

> **30 Days of DevOps** | Day 6/30 — Docker & Containerization

A production-grade multi-stage Dockerfile that builds a Node.js/Express app
through 4 stages — **deps → test → build → release** — reducing the final
image from ~900MB to ~**180MB** while enforcing tests in the build pipeline
and running as a non-root user.

---

## 🏗️ The 4 Build Stages

```
┌─────────────────────────────────────────────────────────────────────┐
│  STAGE 1 — deps                                                     │
│  node:18-alpine  +  npm ci (all deps including devDeps)             │
│  Purpose: cache-efficient dependency install layer                  │
└──────────────────────────┬──────────────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────────────┐
│  STAGE 2 — test                                                     │
│  FROM deps  +  app source  →  npm test                              │
│  Purpose: run Jest tests — BUILD FAILS if tests fail                │
└──────────────────────────┬──────────────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────────────┐
│  STAGE 3 — build                                                    │
│  node:18-alpine  +  npm ci --omit=dev                               │
│  Purpose: production-only node_modules (strips jest, nodemon, etc.) │
└──────────────────────────┬──────────────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────────────┐
│  STAGE 4 — release  (final image)                                   │
│  node:18-alpine  +  prod node_modules + app source                  │
│  Non-root user  +  HEALTHCHECK  +  OCI labels                       │
│  No devDeps. No test files. No cache. ~180MB.                       │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 📁 Project Structure

```
day-06-dockerfile-nodejs/
├── Dockerfile                    # 4-stage multi-stage build (main deliverable)
├── docker-compose.yml            # prod + dev services
├── .dockerignore                 # keeps build context lean
├── build.sh                      # build helper + size comparison script
├── app/
│   ├── package.json
│   ├── src/
│   │   └── index.js              # Express app (health, info, greet endpoints)
│   ├── public/
│   │   └── index.html            # dark-themed UI with live API calls
│   └── tests/
│       └── app.test.js           # Jest + Supertest tests
├── .github/
│   └── workflows/
│       └── docker-build.yml      # GitHub Actions CI
├── docs/
│   └── architecture.md
├── .gitignore
└── README.md
```

---

## ⚙️ Key Optimisations

| Technique | What it does | Saving |
|---|---|---|
| Alpine base image | `node:18-alpine` vs `node:18` | ~650MB |
| Multi-stage build | Strips devDeps in final image | ~200MB |
| `npm ci --omit=dev` | No jest/nodemon/eslint in prod | ~80MB |
| `.dockerignore` | Excludes tests/docs/node_modules from context | Faster builds |
| Layer caching | `COPY package.json` before source | Faster rebuilds |
| Non-root user | `appuser:appgroup` (UID 1001) | Security |
| `HEALTHCHECK` | Docker marks container unhealthy if /health fails | Reliability |
| `CMD ["node"]` exec form | SIGTERM reaches Node directly for graceful shutdown | Correctness |

---

## 🚀 Quick Start

### Prerequisites
- [Docker Desktop](https://docs.docker.com/get-docker/) installed and running

### 1. Clone
```bash
git clone https://github.com/YOUR_USERNAME/day-06-dockerfile-nodejs.git
cd day-06-dockerfile-nodejs
```

### 2. Build the image
```bash
docker build --target release -t day06-nodejs:latest .
```

### 3. Run it
```bash
docker run -p 3000:3000 day06-nodejs:latest
```

Open **http://localhost:3000** in your browser.

### 4. Test the endpoints
```bash
curl http://localhost:3000/health
curl http://localhost:3000/info
curl "http://localhost:3000/api/greet?name=Rohit"
```

### 5. Use the build helper (shows size comparison)
```bash
chmod +x build.sh
bash build.sh
```

### 6. Docker Compose
```bash
# Production
docker compose up

# Development (with live reload on port 3001)
docker compose --profile dev up
```

---

## 📊 Image Size Comparison

| Image | Size | Notes |
|---|---|---|
| `node:18` (no Dockerfile) | ~1000MB | Full Node.js image |
| Single-stage with devDeps | ~450MB | Naive approach |
| **Multi-stage (this project)** | **~180MB** | ✅ Optimised |

**80% smaller than a naive build.**

---

## 🔒 Security Features

- **Non-root user** — runs as `appuser` (UID 1001), not root
- **Read-only source** — app files owned by non-root user
- **No devDependencies** — jest, nodemon, eslint not in final image
- **Pinned base image** — `node:18-alpine3.18` (reproducible)
- **OCI labels** — image metadata for traceability
- **Graceful shutdown** — SIGTERM handled correctly via exec CMD form

---

## 🌐 API Endpoints

| Method | Path | Response |
|---|---|---|
| GET | `/` | HTML dashboard |
| GET | `/health` | `{status, uptime, timestamp}` |
| GET | `/info` | `{app, node, platform, memory}` |
| GET | `/api/greet?name=X` | `{message: "Hello, X!"}` |

---

## ⏰ CI/CD with GitHub Actions

The `.github/workflows/docker-build.yml` workflow:
1. Builds the multi-stage image on every push to `main`
2. Runs a smoke test (hits `/health`)
3. Optionally pushes to DockerHub (uncomment + add secrets)

---

## 🤝 Part of 30 Days of DevOps

| Day | Topic |
|---|---|
| Days 1–5 | ✅ Linux & Shell Scripting |
| Day 6 | ✅ Multi-Stage Dockerfile (this project) |
| Day 7 | Docker Compose Full-Stack App |
| Day 8 | Docker Networks & Volumes |

---

## 📄 License
MIT — free to use, modify, and distribute.
