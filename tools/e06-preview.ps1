$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$build = Join-Path $root "build"
$exe = Join-Path $build "cw-prepared\colony-server.exe"
$launcher = Join-Path $PSScriptRoot "launch.ps1"

try {
    $env:CW_INSTALL_ROOT = ""
    $env:CW_RUNTIME_IMMUTABLE = ""
    $env:CW_GAME_SESSION = ""
    $env:CW_E04_TOOLS = "1"
    $env:CW_DATA_DIR = Join-Path $build "e06-data"

    $listeners = @(Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue)
    if ($listeners.Count -gt 0) {
        $samePreview = $false
        foreach ($listener in $listeners) {
            $process = Get-Process -Id $listener.OwningProcess -ErrorAction SilentlyContinue
            if ($process -and $process.Path -eq $exe) {
                $samePreview = $true
                break
            }
        }
        if (-not $samePreview) {
            throw "A porta 3000 esta ocupada por outra versao. Feche o jogo e o servidor dessa versao antes de iniciar a previa E06."
        }
        & $launcher -Prepared
        exit $LASTEXITCODE
    }

    if (-not (Test-Path -LiteralPath $env:CW_DATA_DIR)) {
        $source = Join-Path $env:LOCALAPPDATA "ColonyWorld\dev\accounts-v1.json"
        New-Item -ItemType Directory -Path $env:CW_DATA_DIR -Force | Out-Null
        if (Test-Path -LiteralPath $source -PathType Leaf) {
            Copy-Item -LiteralPath $source -Destination $env:CW_DATA_DIR
        }
    }
    & $launcher
    exit $LASTEXITCODE
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
