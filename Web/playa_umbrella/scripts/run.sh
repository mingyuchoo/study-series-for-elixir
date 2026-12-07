#!/usr/bin/env bash

# ============================================
# Playa Umbrella 통합 빌드/검증/실행 스크립트 (macOS / Linux)
# 의존성 설치 → 포맷팅 → 린팅 → 빌드 → 테스트 → 실행
# ============================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
COMMAND="${1:-all}"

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
  printf '%b[WARN]%b %s\n' "${YELLOW}" "${NC}" "$1" >&2
}

log_error() {
  printf '%b[ERROR]%b %s\n' "${RED}" "${NC}" "$1" >&2
}

usage() {
  cat <<'USAGE'
사용법: ./scripts/run.sh [all|deps|format|lint|build|test|run|help]

명령어:
  all     의존성 설치 → 포맷팅 → 린팅 → 빌드 → 테스트 → 서버 실행 (기본값)
  deps    Hex/Rebar, Mix 의존성 및 프론트엔드 자산 도구(Tailwind, esbuild) 설치
  format  Elixir / HEEx 코드 자동 포맷팅 (mix format)
  lint    포맷 검증, 컴파일 경고 검사(--warnings-as-errors), Credo 정적 분석
  build   Elixir 앱 컴파일 및 프론트엔드 자산(CSS/JS) 빌드
  test    테스트 데이터베이스 준비 및 전체 테스트 실행 (MIX_ENV=test mix test)
  run     개발 PostgreSQL 데이터베이스 준비(생성/마이그레이션/시드) 및 Phoenix 서버 실행
  help    도움말 출력

환경 변수:
  DATABASE_HOST  PostgreSQL 호스트 (기본값: PGHOST 또는 localhost)
  PGHOST         PostgreSQL 호스트 대체값 (기본값: localhost)
  PGPORT         PostgreSQL 포트 (기본값: 5432)
  USE_IEX        1로 설정하면 iex -S mix phx.server 로 서버 실행
  SKIP_SEED      1로 설정하면 서버 실행 전 시드 데이터 적재를 건너뜀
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

check_postgres() {
  local host="${DATABASE_HOST:-${PGHOST:-localhost}}"
  local port="${PGPORT:-5432}"

  if ! CHECK_PG_HOST="$host" CHECK_PG_PORT="$port" elixir -e '
    host = String.to_charlist(System.fetch_env!("CHECK_PG_HOST"))
    port = String.to_integer(System.fetch_env!("CHECK_PG_PORT"))
    case :gen_tcp.connect(host, port, [], 2_000) do
      {:ok, sock} -> :gen_tcp.close(sock); System.halt(0)
      {:error, _} -> System.halt(1)
    end
  ' >/dev/null 2>&1; then
    log_error "PostgreSQL(${host}:${port})에 연결할 수 없습니다."
    printf '        PostgreSQL 서버를 먼저 실행해주세요.\n' >&2
    printf '        예) docker compose: docker network create docker-link 2>/dev/null || true && docker compose up -d\n' >&2
    printf '        예) 로컬 서비스:    brew services start postgresql@16 (macOS) / sudo systemctl start postgresql (Linux)\n' >&2
    exit 1
  fi
}

install_deps() {
  log_step "1. 의존성 설치 (Hex, Rebar, Mix, Assets)"
  mix local.hex --if-missing --force
  mix local.rebar --if-missing --force
  mix deps.get
  mix assets.setup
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
  log_step "4. 애플리케이션 및 프론트엔드 자산 빌드"
  mix compile --warnings-as-errors
  mix assets.build
  log_info "빌드 완료"
}

test_app() {
  log_step "5. 테스트 실행 (MIX_ENV=test)"
  check_postgres
  env -u PHX_SERVER -u PORT MIX_ENV=test mix ecto.create --quiet
  env -u PHX_SERVER -u PORT MIX_ENV=test mix ecto.migrate --quiet --repo Playa.Repo
  env -u PHX_SERVER -u PORT MIX_ENV=test mix ecto.migrate --quiet --repo Productivity.Repo
  env -u PHX_SERVER -u PORT MIX_ENV=test mix run apps/playa/priv/repo/seeds.exs
  env -u PHX_SERVER -u PORT MIX_ENV=test mix test
  log_info "모든 테스트 통과"
}

prepare_database() {
  log_step "6. 개발 데이터베이스 준비 (생성 / 마이그레이션 / 시드)"
  check_postgres
  env -u PHX_SERVER mix ecto.create
  env -u PHX_SERVER mix ecto.migrate --repo Playa.Repo
  env -u PHX_SERVER mix ecto.migrate --repo Productivity.Repo
  if [[ "${SKIP_SEED:-0}" == "1" ]]; then
    log_warn "SKIP_SEED=1 설정으로 시드 실행을 건너뜁니다."
  else
    env -u PHX_SERVER mix run apps/playa/priv/repo/seeds.exs
    env -u PHX_SERVER mix run apps/productivity/priv/repo/seeds.exs
  fi
  log_info "데이터베이스 준비 완료"
}

run_server() {
  prepare_database
  log_step "7. Phoenix 서버 실행"
  log_info "접속 주소: http://localhost:4000"
  log_info "개발 대시보드: http://localhost:4000/dev/dashboard"
  log_info "로컬 메일박스: http://localhost:4000/dev/mailbox"
  log_info "테스트 계정: ghost@email.com / qwe123QWE!@#"
  printf '\n'

  if [[ "${USE_IEX:-0}" == "1" ]]; then
    exec iex -S mix phx.server
  else
    exec mix phx.server
  fi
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
      run_server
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
      run_server
      ;;
    *)
      log_error "알 수 없는 명령어입니다: $COMMAND"
      usage >&2
      exit 64
      ;;
  esac
}

main "$@"
