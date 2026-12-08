#!/usr/bin/env bash

# ============================================
# Docker 네트워크 확인/생성 및 컨테이너 실행 스크립트
# ============================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
NETWORK_NAME="docker-link"

# 터미널 출력 시 색상 활성화
if [[ -t 1 ]]; then
  GREEN='\033[0;32m'
  BLUE='\033[0;34m'
  RED='\033[0;31m'
  BOLD='\033[1m'
  NC='\033[0m'
else
  GREEN=''
  BLUE=''
  RED=''
  BOLD=''
  NC=''
fi

log_step() {
  printf '\n%b==> %s%b\n' "${BOLD}${BLUE}" "$1" "${NC}"
}

log_info() {
  printf '%b[INFO]%b %s\n' "${GREEN}" "${NC}" "$1"
}

log_error() {
  printf '%b[ERROR]%b %s\n' "${RED}" "${NC}" "$1" >&2
}

if ! command -v docker >/dev/null 2>&1; then
  log_error "docker 명령어를 찾을 수 없습니다. Docker가 설치되어 있는지 확인하세요."
  exit 1
fi

if ! command -v make >/dev/null 2>&1; then
  log_error "make 명령어를 찾을 수 없습니다. make가 설치되어 있는지 확인하세요."
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  log_error "Docker 데몬에 연결할 수 없습니다. Docker가 실행 중인지 확인하세요."
  exit 1
fi

log_step "Docker 네트워크 확인 (${NETWORK_NAME})"
if docker network inspect "$NETWORK_NAME" >/dev/null 2>&1; then
  log_info "Docker 네트워크 '${NETWORK_NAME}'가 이미 존재합니다."
else
  log_info "Docker 네트워크 '${NETWORK_NAME}'가 없어 생성합니다."
  docker network create "$NETWORK_NAME"
fi

log_step "Docker 컨테이너 실행 (make docker-up)"
cd "$PROJECT_ROOT"
make docker-up
