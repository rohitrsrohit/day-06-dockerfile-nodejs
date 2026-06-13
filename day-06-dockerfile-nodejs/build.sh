#!/bin/bash
# =============================================================================
# build.sh — Build helper for Day 06 Multi-Stage Dockerfile
# Shows image size comparison between naive and optimised builds
# =============================================================================

set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; BOLD='\033[1m'; NC='\033[0m'

TAG="${1:-day06-nodejs:latest}"
NAIVE_TAG="day06-nodejs:naive"

print_banner() {
  echo -e "\n${BOLD}${BLUE}╔══════════════════════════════════════════════════════╗${NC}"
  echo -e "${BOLD}${BLUE}║   Day 06 — Multi-Stage Dockerfile Build Helper        ║${NC}"
  echo -e "${BOLD}${BLUE}╚══════════════════════════════════════════════════════╝${NC}\n"
}

check_docker() {
  if ! command -v docker &>/dev/null; then
    echo -e "${RED}[ERROR] Docker not found. Install Docker first.${NC}"
    echo "  https://docs.docker.com/get-docker/"
    exit 1
  fi
  if ! docker info &>/dev/null; then
    echo -e "${RED}[ERROR] Docker daemon not running. Start Docker Desktop.${NC}"
    exit 1
  fi
  echo -e "${GREEN}✔ Docker is running${NC}: $(docker --version)"
}

build_multistage() {
  echo -e "\n${BOLD}Building multi-stage image: ${TAG}${NC}"
  local start_time=$SECONDS
  docker build \
    --target release \
    --tag "$TAG" \
    --label "built-at=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    .
  local elapsed=$(( SECONDS - start_time ))
  echo -e "${GREEN}✔ Multi-stage build complete in ${elapsed}s${NC}"
}

build_naive() {
  echo -e "\n${BOLD}Building naive (single-stage) image for comparison...${NC}"
  # Build a naive image using only the deps+source stage (has devDeps)
  docker build \
    --target test \
    --tag "$NAIVE_TAG" \
    . 2>/dev/null || true
}

compare_sizes() {
  echo -e "\n${BOLD}${BLUE}Image Size Comparison:${NC}"
  echo "──────────────────────────────────────────────────────"
  printf "  %-35s %-15s\n" "Image" "Size"
  echo "──────────────────────────────────────────────────────"

  if docker image inspect "$TAG" &>/dev/null; then
    local opt_size
    opt_size=$(docker image inspect "$TAG" --format='{{.Size}}' | \
               awk '{printf "%.1fMB", $1/1024/1024}')
    printf "  %-35s ${GREEN}%-15s${NC} ← optimised\n" "$TAG" "$opt_size"
  fi

  if docker image inspect "$NAIVE_TAG" &>/dev/null; then
    local naive_size
    naive_size=$(docker image inspect "$NAIVE_TAG" --format='{{.Size}}' | \
                 awk '{printf "%.1fMB", $1/1024/1024}')
    printf "  %-35s ${YELLOW}%-15s${NC} ← naive (with devDeps)\n" "$NAIVE_TAG" "$naive_size"
  fi

  echo "──────────────────────────────────────────────────────"
  echo -e "  ${BOLD}node:18 full image${NC} for reference : ~1000MB"
}

show_layers() {
  echo -e "\n${BOLD}Image layers (${TAG}):${NC}"
  docker history "$TAG" --format "table {{.CreatedBy}}\t{{.Size}}" | head -15
}

run_smoke_test() {
  echo -e "\n${BOLD}Running smoke test...${NC}"
  local cid
  cid=$(docker run -d --rm -p 3000:3000 --name day06-smoke "$TAG" 2>/dev/null)
  sleep 3

  if curl -sf http://localhost:3000/health | grep -q "healthy"; then
    echo -e "${GREEN}✔ Health check passed${NC}"
  else
    echo -e "${RED}✘ Health check failed${NC}"
  fi

  if curl -sf http://localhost:3000/api/greet | grep -q "Hello"; then
    echo -e "${GREEN}✔ API greet endpoint OK${NC}"
  else
    echo -e "${RED}✘ API greet endpoint failed${NC}"
  fi

  docker stop day06-smoke &>/dev/null || true
  echo -e "${GREEN}✔ Smoke test complete${NC}"
}

security_check() {
  echo -e "\n${BOLD}Security checks:${NC}"
  # Check non-root user
  local user
  user=$(docker run --rm "$TAG" whoami 2>/dev/null || echo "unknown")
  if [[ "$user" != "root" ]]; then
    echo -e "  ${GREEN}✔ Non-root user${NC}: ${user}"
  else
    echo -e "  ${RED}✘ Running as root — security risk!${NC}"
  fi

  # Check NODE_ENV
  local node_env
  node_env=$(docker run --rm "$TAG" printenv NODE_ENV 2>/dev/null || echo "unknown")
  echo -e "  ${GREEN}✔ NODE_ENV${NC}: ${node_env}"
}

main() {
  print_banner
  check_docker
  build_multistage
  build_naive
  compare_sizes
  show_layers
  security_check

  echo -e "\n${BOLD}${GREEN}✔ Build complete!${NC}"
  echo -e "\n${BOLD}Run the container:${NC}"
  echo -e "  docker run -p 3000:3000 ${TAG}"
  echo -e "  open http://localhost:3000"
  echo -e "\n${BOLD}Or use Docker Compose:${NC}"
  echo -e "  docker compose up"
}

main "$@"
