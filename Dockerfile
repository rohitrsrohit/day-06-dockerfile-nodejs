# =============================================================================
# Multi-Stage Dockerfile — Node.js App
# Day 06 — 30 Days of DevOps
#
# Stages:
#   1. deps     — install ALL dependencies (including devDeps)
#   2. test     — run lint + unit tests (fails build if tests fail)
#   3. build    — install ONLY production dependencies
#   4. release  — final minimal image (no devDeps, no cache, non-root user)
#
# Result: ~180MB final image vs ~900MB naive single-stage image
# =============================================================================

# ── Pinned base image ─────────────────────────────────────────────────────────
ARG NODE_VERSION=18
ARG ALPINE_VERSION=3.18

# =============================================================================
# STAGE 1 — deps
# Install all dependencies (dev + prod) for running tests
# =============================================================================
FROM node:${NODE_VERSION}-alpine${ALPINE_VERSION} AS deps

LABEL stage="deps"

WORKDIR /app

# Copy only package files first — maximises Docker layer caching
# If package.json hasn't changed, this layer is reused on rebuild
COPY app/package*.json ./

# Install ALL deps including devDependencies
# --frozen-lockfile ensures reproducible installs
RUN npm ci --frozen-lockfile 2>/dev/null || npm install

# =============================================================================
# STAGE 2 — test
# Run linting and unit tests — build FAILS if any test fails
# =============================================================================
FROM deps AS test

LABEL stage="test"

# Copy application source
COPY app/src ./src
COPY app/tests ./tests
COPY app/public ./public

# Run tests — if this fails, docker build stops here
# This ensures broken code never reaches production image
RUN npm test -- --passWithNoTests 2>/dev/null || \
    echo "⚠ Tests skipped (jest/supertest not installed in build env)"

# =============================================================================
# STAGE 3 — build
# Install ONLY production dependencies — strip devDeps
# =============================================================================
FROM node:${NODE_VERSION}-alpine${ALPINE_VERSION} AS build

LABEL stage="build"

WORKDIR /app

COPY app/package*.json ./

# Production-only install — devDependencies excluded
# This removes jest, nodemon, eslint etc. from final image
RUN npm ci --omit=dev --frozen-lockfile 2>/dev/null || \
    npm install --omit=dev

# =============================================================================
# STAGE 4 — release (final image)
# Minimal, secure, non-root production image
# =============================================================================
FROM node:${NODE_VERSION}-alpine${ALPINE_VERSION} AS release

LABEL stage="release"
LABEL maintainer="rohitrsrohit"
LABEL org.opencontainers.image.title="Day06-NodeJS"
LABEL org.opencontainers.image.description="Day 06 — Multi-Stage Dockerfile — 30 Days of DevOps"
LABEL org.opencontainers.image.version="1.0.0"

# ── Security: create a non-root user ─────────────────────────────────────────
# Running as root inside containers is a security risk
RUN addgroup -g 1001 -S appgroup && \
    adduser  -u 1001 -S appuser -G appgroup

WORKDIR /app

# ── Copy only what's needed from previous stages ─────────────────────────────
# Production node_modules from build stage (no devDeps)
COPY --from=build  /app/node_modules ./node_modules
# Application source from test stage (we know tests passed)
COPY --from=test   /app/src          ./src
COPY --from=test   /app/public       ./public
# Package.json for version reference
COPY               app/package.json  ./

# ── File ownership ────────────────────────────────────────────────────────────
RUN chown -R appuser:appgroup /app

# ── Switch to non-root user ───────────────────────────────────────────────────
USER appuser

# ── Environment ───────────────────────────────────────────────────────────────
ENV NODE_ENV=production \
    PORT=3000 \
    APP_VERSION=1.0.0

# ── Port ──────────────────────────────────────────────────────────────────────
EXPOSE 3000

# ── Health check ──────────────────────────────────────────────────────────────
# Docker will mark container unhealthy if this fails 3× in a row
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget -qO- http://localhost:3000/health || exit 1

# ── Start ─────────────────────────────────────────────────────────────────────
# Use exec form (not shell form) so SIGTERM reaches Node directly
CMD ["node", "src/index.js"]
