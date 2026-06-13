# Architecture — Multi-Stage Dockerfile

## Why Multi-Stage?

A naive single-stage Dockerfile copies everything into one image:
```
FROM node:18
COPY . .
RUN npm install   # includes jest, nodemon, eslint...
CMD ["node", "src/index.js"]
# Result: ~900MB with all devDeps baked in
```

Multi-stage solves three problems:
1. **Size** — final image only has what runtime needs
2. **Security** — no build tools, test frameworks, or source maps in prod
3. **Quality gate** — tests run inside Docker; broken code never reaches release

## Layer Caching Strategy

```
COPY package.json ./      ← changes rarely  → layer cached on most rebuilds
RUN npm install           ← expensive        → skipped if package.json unchanged
COPY src/ ./              ← changes often    → only this layer rebuilds
```

If you put `COPY src/` before `npm install`, every source change would
re-run `npm install` — wasting minutes per build.

## Stage Outputs Used By Release

| What | From stage | Why not re-do it |
|---|---|---|
| `node_modules/` | build | Already stripped of devDeps |
| `src/` | test | We know tests passed |
| `public/` | test | Static assets verified |
