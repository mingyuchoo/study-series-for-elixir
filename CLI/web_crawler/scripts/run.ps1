# ============================================
# WebCrawler 통합 빌드/검증/실행 스크립트 (Windows / PowerShell)
# 의존성 설치 -> 포맷팅 -> 린팅 -> 빌드 -> 테스트 -> 실행
# ============================================

param(
    [Parameter(Position = 0)]
    [string]$Command = 'all',

    [Alias('h')]
    [switch]$Help,

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ExtraArgs = @()
)

$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir

if ($ExtraArgs.Count -gt 0 -and $ExtraArgs[0] -eq '--') {
    $ExtraArgs = if ($ExtraArgs.Count -gt 1) { $ExtraArgs[1..($ExtraArgs.Count - 1)] } else { @() }
}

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
사용법: .\scripts\run.ps1 [all|deps|format|lint|build|test|run|help] [-- [크롤러 옵션] URL]

명령어:
  all     의존성 설치 -> 포맷팅 -> 린팅 -> 빌드 -> 테스트 -> 실행 (기본값)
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
  .\scripts\run.ps1 run -- https://example.com
  .\scripts\run.ps1 all -- -d 2 -f example.com https://example.com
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

function Ensure-ConsolidatedDir {
    param([string]$MixEnv = 'dev')
    $dir = Join-Path $ProjectRoot "_build\$MixEnv\consolidated"
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
}

function Install-Deps {
    Write-Step '1. 의존성 설치 (Hex, Rebar, Mix)'
    Invoke-Native 'mix' @('local.hex', '--if-missing', '--force')
    Invoke-Native 'mix' @('local.rebar', '--if-missing', '--force')
    Invoke-Native 'mix' @('deps.get')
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
    Write-Step '4. 애플리케이션 빌드'
    Ensure-ConsolidatedDir 'dev'
    Invoke-Native 'mix' @('compile', '--warnings-as-errors')
    Write-Info '빌드 완료'
}

function Test-App {
    Write-Step '5. 테스트 실행 (MIX_ENV=test)'
    Ensure-ConsolidatedDir 'test'
    Invoke-WithEnv @{ MIX_ENV = 'test' } {
        Invoke-Native 'mix' @('test', '--no-start')
    }
    Write-Info '모든 테스트 통과'
}

function Start-App {
    Write-Step '6. WebCrawler 애플리케이션 실행'

    if ($env:USE_IEX -eq '1') {
        $iexCmd = Get-Command -CommandType Application 'iex' -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $iexCmd) {
            Write-Err 'Elixir iex 실행 파일을 찾을 수 없습니다.'
            exit 127
        }
        Write-Info 'IEx 대화형 모드로 실행합니다. 예: WebCrawler.start("https://example.com")'
        Invoke-Native $iexCmd.Source @('-S', 'mix', 'run', '--no-start')
        return
    }

    $crawlerArgs = @()
    if ($ExtraArgs.Count -gt 0) {
        $crawlerArgs = $ExtraArgs
    } elseif (-not [string]::IsNullOrWhiteSpace($env:CRAWL_URL)) {
        if (-not [string]::IsNullOrWhiteSpace($env:MAX_DEPTH)) {
            $crawlerArgs += @('-d', $env:MAX_DEPTH)
        }
        if (-not [string]::IsNullOrWhiteSpace($env:SAVE_TO)) {
            $crawlerArgs += @('-s', $env:SAVE_TO)
        }
        if (-not [string]::IsNullOrWhiteSpace($env:FILTER_DOMAIN)) {
            $crawlerArgs += @('-f', $env:FILTER_DOMAIN)
        }
        $crawlerArgs += $env:CRAWL_URL
    } else {
        Write-Info '대상 URL이 지정되지 않아 CLI 도움말을 출력합니다. (예: .\scripts\run.ps1 run -- https://example.com)'
        $crawlerArgs = @('--help')
    }

    Invoke-Native 'mix' (@('run', '--') + $crawlerArgs)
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
        Start-App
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
        Start-App
    }
    default {
        Write-Err "알 수 없는 명령어입니다: $Command"
        Show-Usage
        exit 64
    }
}
