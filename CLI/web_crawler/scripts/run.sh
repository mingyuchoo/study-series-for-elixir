#!/usr/bin/env bash

# ============================================
# WebCrawler 통합 빌드/검증/실행 스크립트 (macOS / Linux)
# 의존성 설치 → 포맷팅 → 린팅 → 빌드 → 테스트 → 실행
# ============================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
COMMAND="${1:-all}"
if [[ $# -gt 0 ]]; then
  shift
fi
if [[ "${1:-}" == "--" ]]; then
  shift
fi
RUN_ARGS=("$@")

# 터미널 출력 시 색상 활성화
if [[ -t 1 ]]; then
  GREEN='\033[0;32m'
  BLUE='\033[0;34m'
  YELLOW='\033[1;33m'
  RED='\033[0;31m'
  BOLD='\033[1m'
  NC='\033[0m'
else
  GREEN=''
  BLUE=''
  YELLOW=''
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

log_warn() {
  printf '%b[WARN]%b %s\n' "${YELLOW}" "${NC}" >&2
}

log_error() {
  printf '%b[ERROR]%b %s\n' "${RED}" "${NC}" "$1" >&2
}

usage() {
  cat <<'USAGE'
사용법: ./scripts/run.sh [all|deps|format|lint|build|test|run|help] [-- [크롤러 옵션] URL]

명령어:
  all     의존성 설치 → 포맷팅 → 린팅 → 빌드 → 테스트 → 실행 (기본값)
  deps    Hex/Rebar 및 Mix 의존성 설치
  format  Elixir 코드 자동 포맷팅 (mix format)
  lint    포맷 검증, 컴파일 경고 검사(--warnings-as-errors), Credo 정적 분석
  build   Elixir 애플리케이션 컴파일
  test    전체 테스트 실행 (MIX_ENV=test mix test --no-start)
  run     WebCrawler CLI 실행 (인자/CRAWL_URL 미지정 시 --help 출력)
  help    도움말 출력

환경 변수:
  CRAWL_URL      크롤링할 대상 URL (CLI 인자가 주어지면 인자 우선)
  MAX_DEPTH      최대 크롤링 깊이 (선택 사항, -d 옵션으로 전달)
  SAVE_TO        결과 저장 파일 경로 (선택 사항, -s 옵션으로 전달)
  FILTER_DOMAIN  허용할 도메인 필터 (선택 사항, -f 옵션으로 전달)
  USE_IEX        1로 설정하면 iex -S mix run --no-start 로 대화형 셸 실행

예시:
  ./scripts/run.sh run -- https://example.com
  ./scripts/run.sh all -- -d 2 -f example.com https://example.com
  CRAWL_URL=https://example.com ./scripts/run.sh run
USAGE
}

setup_tool_paths() {
  local tool_versions="$PROJECT_ROOT/.tool-versions"
  if [[ -f "$tool_versions" ]]; then
    local erlang_version elixir_version
    erlang_version="$(awk '$1 == "erlang" { print $2; exit }' "$tool_versions")"
    elixir_version="$(awk '$1 == "elixir" { print $2; exit }' "$tool_versions")"

    if [[ -n "$erlang_version" ]]; then
      if [[ -x "$HOME/.asdf/installs/erlang/$erlang_version/bin/erl" ]]; then
        export ERLANG_HOME="$HOME/.asdf/installs/erlang/$erlang_version"
        export PATH="$ERLANG_HOME/bin:$PATH"
      elif [[ -x "$HOME/.local/share/mise/installs/erlang/$erlang_version/bin/erl" ]]; then
        export ERLANG_HOME="$HOME/.local/share/mise/installs/erlang/$erlang_version"
        export PATH="$ERLANG_HOME/bin:$PATH"
      fi
    fi

    if [[ -n "$elixir_version" ]]; then
      if [[ -x "$HOME/.asdf/installs/elixir/$elixir_version/bin/mix" ]]; then
        export ELIXIR_HOME="$HOME/.asdf/installs/elixir/$elixir_version"
        export PATH="$ELIXIR_HOME/bin:$PATH"
      elif [[ -x "$HOME/.local/share/mise/installs/elixir/$elixir_version/bin/mix" ]]; then
        export ELIXIR_HOME="$HOME/.local/share/mise/installs/elixir/$elixir_version"
        export PATH="$ELIXIR_HOME/bin:$PATH"
      fi
    fi
  fi
}

load_dotenv() {
  if [[ -f "$PROJECT_ROOT/.env" ]]; then
    log_info ".env 환경 변수 파일을 로드합니다."
    set -a
    # shellcheck disable=SC1091
    source "$PROJECT_ROOT/.env"
    set +a
  fi
}

require_command() {
  local cmd="$1"
  local hint="${2:-}"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    log_error "필수 명령어를 찾을 수 없습니다: $cmd"
    if [[ -n "$hint" ]]; then
      printf '        %s\n' "$hint" >&2
    fi
    exit 127
  fi
}

check_prerequisites() {
  setup_tool_paths
  require_command erl ".tool-versions에 지정된 Erlang/OTP를 설치하거나 PATH를 설정하세요."
  require_command mix ".tool-versions에 지정된 Elixir를 설치하거나 PATH를 설정하세요."
}

install_deps() {
  log_step "1. 의존성 설치 (Hex, Rebar, Mix)"
  mix local.hex --if-missing --force
  mix local.rebar --if-missing --force
  mix deps.get
  log_info "의존성 설치 완료"
}

format_code() {
  log_step "2. 자동 코드 포맷팅 (mix format)"
  mix format
  log_info "코드 포맷팅 완료"
}

lint_code() {
  log_step "3. 자동 코드 린팅 (포맷 검증, 컴파일 경고, Credo)"
  mix format --check-formatted
  mix compile --warnings-as-errors
  mix credo
  log_info "코드 린팅 통과"
}

build_app() {
  log_step "4. 애플리케이션 빌드"
  mix compile --warnings-as-errors
  log_info "빌드 완료"
}

test_app() {
  log_step "5. 테스트 실행 (MIX_ENV=test)"
  MIX_ENV=test mix test --no-start
  log_info "모든 테스트 통과"
}

run_app() {
  log_step "6. WebCrawler 애플리케이션 실행"

  if [[ "${USE_IEX:-0}" == "1" ]]; then
    require_command iex "Elixir iex 실행 파일을 찾을 수 없습니다."
    log_info "IEx 대화형 모드로 실행합니다. 예: WebCrawler.start(\"https://example.com\")"
    exec iex -S mix run --no-start
  fi

  local args=()
  if [[ ${#RUN_ARGS[@]} -gt 0 ]]; then
    args=("${RUN_ARGS[@]}")
  elif [[ -n "${CRAWL_URL:-}" ]]; then
    if [[ -n "${MAX_DEPTH:-}" ]]; then
      args+=(-d "$MAX_DEPTH")
    fi
    if [[ -n "${SAVE_TO:-}" ]]; then
      args+=(-s "$SAVE_TO")
    fi
    if [[ -n "${FILTER_DOMAIN:-}" ]]; then
      args+=(-f "$FILTER_DOMAIN")
    fi
    args+=("$CRAWL_URL")
  else
    log_info "대상 URL이 지정되지 않아 CLI 도움말을 출력합니다. (예: ./scripts/run.sh run -- https://example.com)"
    args=(--help)
  fi

  exec mix run -- "${args[@]}"
}

main() {
  if [[ "$COMMAND" == "-h" || "$COMMAND" == "--help" || "$COMMAND" == "help" ]]; then
    usage
    exit 0
  fi

  cd "$PROJECT_ROOT"
  check_prerequisites
  load_dotenv

  case "$COMMAND" in
    all)
      install_deps
      format_code
      lint_code
      build_app
      test_app
      run_app
      ;;
    deps)
      install_deps
      ;;
    format)
      format_code
      ;;
    lint)
      lint_code
      ;;
    build)
      build_app
      ;;
    test)
      test_app
      ;;
    run)
      run_app
      ;;
    *)
      log_error "알 수 없는 명령어입니다: $COMMAND"
      usage >&2
      exit 64
      ;;
  esac
}

main
