# Test accounts are created only in a separate, newly generated directory.
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$go = Get-Command go.exe -ErrorAction Stop
$parent = Join-Path $env:LOCALAPPDATA "ColonyWorld\residence-demo"
New-Item -ItemType Directory -Path $parent -Force | Out-Null
$dir = Join-Path $parent ([guid]::NewGuid().ToString("N"))
$previous = $env:CW_DATA_DIR
$previousNewServer = $env:CW_NEW_SERVER_ONLY
try {
    # Do not accidentally open an existing server using the normal account store.
    $probe = New-Object Net.Sockets.TcpClient
    try { $probe.Connect("127.0.0.1",3000) } catch {} 
    $connected = $probe.Connected
    $probe.Dispose()
    if ($connected) { throw "Feche o Colony World antes de iniciar a demonstracao (porta 3000 em uso)." }
    Push-Location (Join-Path $root "server")
    try {
        & $go.Source run -buildvcs=false ./cmd/residence-demo $dir
        if ($LASTEXITCODE -ne 0) { throw "Falha ao preparar a demonstracao." }
    } finally { Pop-Location }
    $env:CW_DATA_DIR = $dir
    $env:CW_NEW_SERVER_ONLY = "1"
    Write-Host "DEMONSTRACAO ISOLADA - suas contas normais nao serao alteradas."
    Write-Host "Proprietario: residencia@demo.test"
    Write-Host "Visitante: visitante@demo.test"
    Write-Host "Senha de ambas: ColonyDemo2026!"
    Write-Host "Abra R (Terrenos) perto de Sela. Cada conta tem 10.000 gold de TESTE."
    & (Join-Path $root "tools\launch.ps1")
    exit $LASTEXITCODE
} finally { $env:CW_DATA_DIR = $previous; $env:CW_NEW_SERVER_ONLY = $previousNewServer }
