# ============================================
# Playa Umbrella 통합 빌드/검증/실행 스크립트 (Windows / PowerShell)
# 의존성 설치 -> 포맷팅 -> 린팅 -> 빌드 -> 테스트 -> 실행
# ============================================

param(
    [Parameter(Position = 0)]
    [string]$Command = 'all',

    [Alias('h')]
    [switch]$Help
)

$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir

function Write-Step {
    param([string]$Message)
    Write-Host ''
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Write-Info {
    param([string]$Message)
    Write-Host '[INFO]' -ForegroundColor Green -NoNewline
    Write-Host " $Message"
}

function Write-Warn {
    param([string]$Message)
    Write-Host '[WARN]' -ForegroundColor Yellow -NoNewline
    Write-Host " $Message"
}

function Write-Err {
    param([string]$Message)
    Write-Host '[ERROR]' -ForegroundColor Red -NoNewline
    Write-Host " $Message"
}

function Show-Usage {
    @"
사용법: .\scripts\run.ps1 [all|deps|format|lint|build|test|run|help]

명령어:
  all     의존성 설치 -> 포맷팅 -> 린팅 -> 빌드 -> 테스트 -> 서버 실행 (기본값)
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
"@ | Write-Host
}

function Initialize-ToolPaths {
    $erlangVersion = $null
    $elixirVersion = $null
    $toolVersions = Join-Path $ProjectRoot '.tool-versions'

    if (Test-Path -LiteralPath $toolVersions) {
        foreach ($line in Get-Content -LiteralPath $toolVersions) {
            if ($line -match '^\s*erlang\s+(\S+)') {
                $erlangVersion = $Matches[1]
            } elseif ($line -match '^\s*elixir\s+(\S+)') {
                $elixirVersion = $Matches[1]
            }
        }
    }

    $erlangCandidates = @()
    if ($erlangVersion) {
        $erlangCandidates += (Join-Path $HOME ".asdf\installs\erlang\$erlangVersion")
        $erlangCandidates += (Join-Path $HOME ".local\share\mise\installs\erlang\$erlangVersion")
    }
    $erlangCandidates += 'C:\Program Files\Erlang OTP'

    $elixirCandidates = @()
    if ($elixirVersion) {
        $elixirCandidates += (Join-Path $HOME ".asdf\installs\elixir\$elixirVersion")
        $elixirCandidates += (Join-Path $HOME ".local\share\mise\installs\elixir\$elixirVersion")
    }
    $elixirCandidates += 'C:\Program Files\Elixir'

    $extraPaths = @()
    if (-not (Get-Command 'erl' -ErrorAction SilentlyContinue)) {
        $erlangHome = $erlangCandidates | Where-Object { Test-Path -LiteralPath (Join-Path $_ 'bin') } | Select-Object -First 1
        if ($erlangHome) {
            $env:ERLANG_HOME = $erlangHome
            $extraPaths += (Join-Path $erlangHome 'bin')
        }
    }

    if (-not (Get-Command 'mix' -ErrorAction SilentlyContinue)) {
        $elixirHome = $elixirCandidates | Where-Object { Test-Path -LiteralPath (Join-Path $_ 'bin') } | Select-Object -First 1
        if ($elixirHome) {
            $env:ELIXIR_HOME = $elixirHome
            $extraPaths += (Join-Path $elixirHome 'bin')
        }
    }

    if ($extraPaths.Count -gt 0) {
        $sep = [System.IO.Path]::PathSeparator
        $env:PATH = ($extraPaths -join $sep) + $sep + $env:PATH
    }
}

function Import-DotEnv {
    $dotEnvPath = Join-Path $ProjectRoot '.env'
    if (-not (Test-Path -LiteralPath $dotEnvPath)) {
        return
    }

    Write-Info '.env 환경 변수 파일을 로드합니다.'
    foreach ($line in Get-Content -LiteralPath $dotEnvPath) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith('#')) {
            continue
        }
        if ($trimmed -match '^(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$') {
            $name = $Matches[1]
            $value = $Matches[2].Trim()
            if ($value.Length -ge 2 -and (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'")))) {
                $value = $value.Substring(1, $value.Length - 2)
            }
            Set-Item -Path ("Env:$name") -Value $value
        }
    }
}

function Assert-Command {
    param(
        [string]$Name,
        [string]$Hint = ''
    )

    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        Write-Err "필수 명령어를 찾을 수 없습니다: $Name"
        if ($Hint) {
            Write-Host "        $Hint"
        }
        exit 127
    }
}

function Assert-Prerequisites {
    Initialize-ToolPaths
    Assert-Command 'erl' '.tool-versions에 지정된 Erlang/OTP를 설치하거나 PATH를 설정하세요.'
    Assert-Command 'mix' '.tool-versions에 지정된 Elixir를 설치하거나 PATH를 설정하세요.'
}

function Invoke-Native {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        [string[]]$Arguments = @()
    )

    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) {
        $argText = $Arguments -join ' '
        throw "명령 실행 실패 (exit=$LASTEXITCODE): $FilePath $argText"
    }
}

function Invoke-WithEnv {
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$Overrides,
        [Parameter(Mandatory = $true)]
        [scriptblock]$ScriptBlock
    )

    $previous = @{}
    foreach ($key in $Overrides.Keys) {
        $envPath = "Env:$key"
        if (Test-Path -LiteralPath $envPath) {
            $previous[$key] = (Get-Item -LiteralPath $envPath).Value
        } else {
            $previous[$key] = $null
        }

        if ($null -eq $Overrides[$key]) {
            Remove-Item -LiteralPath $envPath -ErrorAction SilentlyContinue
        } else {
            Set-Item -LiteralPath $envPath -Value $Overrides[$key]
        }
    }

    try {
        & $ScriptBlock
    } finally {
        foreach ($key in $previous.Keys) {
            $envPath = "Env:$key"
            if ($null -eq $previous[$key]) {
                Remove-Item -LiteralPath $envPath -ErrorAction SilentlyContinue
            } else {
                Set-Item -LiteralPath $envPath -Value $previous[$key]
            }
        }
    }
}

function Assert-PostgresReady {
    $pgHost = if (-not [string]::IsNullOrWhiteSpace($env:DATABASE_HOST)) {
        $env:DATABASE_HOST
    } elseif (-not [string]::IsNullOrWhiteSpace($env:PGHOST)) {
        $env:PGHOST
    } else {
        'localhost'
    }
    $pgPort = if ([string]::IsNullOrWhiteSpace($env:PGPORT)) { 5432 } else { [int]$env:PGPORT }

    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $asyncResult = $client.BeginConnect($pgHost, $pgPort, $null, $null)
        $connected = $asyncResult.AsyncWaitHandle.WaitOne(2000, $false)
        if (-not $connected -or -not $client.Connected) {
            throw 'Connection timed out'
        }
        $client.EndConnect($asyncResult)
    } catch {
        Write-Err "PostgreSQL(${pgHost}:${pgPort})에 연결할 수 없습니다."
        Write-Host '        PostgreSQL 서버를 먼저 실행해주세요.'
        Write-Host '        예) docker network create docker-link; docker compose up -d'
        Write-Host '        예) Windows 서비스에서 postgresql 서비스를 시작하세요.'
        exit 1
    } finally {
        $client.Close()
    }
}

function Ensure-ConsolidatedDir {
    param([string]$MixEnv = 'dev')
    $dir = Join-Path $ProjectRoot "_build\$MixEnv\consolidated"
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
}

function Install-Deps {
    Write-Step '1. 의존성 설치 (Hex, Rebar, Mix, Assets)'
    Invoke-Native 'mix' @('local.hex', '--if-missing', '--force')
    Invoke-Native 'mix' @('local.rebar', '--if-missing', '--force')
    Invoke-Native 'mix' @('deps.get')
    Invoke-Native 'mix' @('assets.setup')
    Write-Info '의존성 설치 완료'
}

function Format-Code {
    Write-Step '2. 자동 코드 포맷팅 (mix format)'
    Invoke-Native 'mix' @('format')
    Write-Info '코드 포맷팅 완료'
}

function Test-Lint {
    Write-Step '3. 자동 코드 린팅 (포맷 검증, 컴파일 경고, Credo)'
    Ensure-ConsolidatedDir 'dev'
    Invoke-Native 'mix' @('format', '--check-formatted')
    Invoke-Native 'mix' @('compile', '--warnings-as-errors')
    Invoke-Native 'mix' @('credo')
    Write-Info '코드 린팅 통과'
}

function Build-App {
    Write-Step '4. 애플리케이션 및 프론트엔드 자산 빌드'
    Ensure-ConsolidatedDir 'dev'
    Invoke-Native 'mix' @('compile', '--warnings-as-errors')
    Invoke-Native 'mix' @('assets.build')
    Write-Info '빌드 완료'
}

function Test-App {
    Write-Step '5. 테스트 실행 (MIX_ENV=test)'
    Assert-PostgresReady
    Ensure-ConsolidatedDir 'test'
    Invoke-WithEnv @{ MIX_ENV = 'test'; PHX_SERVER = $null; PORT = $null } {
        Invoke-Native 'mix' @('ecto.create', '--quiet')
        Invoke-Native 'mix' @('ecto.migrate', '--quiet', '--repo', 'Playa.Repo')
        Invoke-Native 'mix' @('ecto.migrate', '--quiet', '--repo', 'Productivity.Repo')
        Invoke-Native 'mix' @('run', 'apps/playa/priv/repo/seeds.exs')
        Invoke-Native 'mix' @('test')
    }
    Write-Info '모든 테스트 통과'
}

function Initialize-Database {
    Write-Step '6. 개발 데이터베이스 준비 (생성 / 마이그레이션 / 시드)'
    Assert-PostgresReady
    Invoke-WithEnv @{ PHX_SERVER = $null } {
        Invoke-Native 'mix' @('ecto.create')
        Invoke-Native 'mix' @('ecto.migrate', '--repo', 'Playa.Repo')
        Invoke-Native 'mix' @('ecto.migrate', '--repo', 'Productivity.Repo')
        if ($env:SKIP_SEED -eq '1') {
            Write-Warn 'SKIP_SEED=1 설정으로 시드 실행을 건너뜁니다.'
        } else {
            Invoke-Native 'mix' @('run', 'apps/playa/priv/repo/seeds.exs')
            Invoke-Native 'mix' @('run', 'apps/productivity/priv/repo/seeds.exs')
        }
    }
    Write-Info '데이터베이스 준비 완료'
}

function Start-Server {
    Initialize-Database
    Write-Step '7. Phoenix 서버 실행'
    Write-Info '접속 주소: http://localhost:4000'
    Write-Info '개발 대시보드: http://localhost:4000/dev/dashboard'
    Write-Info '로컬 메일박스: http://localhost:4000/dev/mailbox'
    Write-Info '테스트 계정: ghost@email.com / qwe123QWE!@#'
    Write-Host ''

    if ($env:USE_IEX -eq '1') {
        $iexCmd = Get-Command -CommandType Application 'iex' -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $iexCmd) {
            Write-Err 'Elixir iex 실행 파일을 찾을 수 없습니다.'
            exit 127
        }
        Invoke-Native $iexCmd.Source @('-S', 'mix', 'phx.server')
    } else {
        Invoke-Native 'mix' @('phx.server')
    }
}

$normalizedCommand = $Command.ToLowerInvariant()
if ($Help -or $normalizedCommand -in @('-h', '--help', 'help')) {
    Show-Usage
    exit 0
}

Set-Location -LiteralPath $ProjectRoot
Assert-Prerequisites
Import-DotEnv

switch ($normalizedCommand) {
    'all' {
        Install-Deps
        Format-Code
        Test-Lint
        Build-App
        Test-App
        Start-Server
    }
    'deps' {
        Install-Deps
    }
    'format' {
        Format-Code
    }
    'lint' {
        Test-Lint
    }
    'build' {
        Build-App
    }
    'test' {
        Test-App
    }
    'run' {
        Start-Server
    }
    default {
        Write-Err "알 수 없는 명령어입니다: $Command"
        Show-Usage
        exit 64
    }
}
