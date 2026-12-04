# Local development launcher; does not install dependencies or alter system settings.
# CW_FAST_LAUNCH_V1
param([switch]$PrepareOnly, [switch]$Prepared)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$client = Join-Path $root "client"
$server = Join-Path $root "server"
$installRoot = if ($env:CW_INSTALL_ROOT) { $env:CW_INSTALL_ROOT } else { $root }
$build = Join-Path $installRoot "build"
$ownProcess = $null

function Find-Godot {
    if ($env:GODOT_EXE -and (Test-Path -LiteralPath $env:GODOT_EXE -PathType Leaf)) { return (Resolve-Path -LiteralPath $env:GODOT_EXE).Path }
    # Explicit local filenames also support renamed executables.
    foreach ($dir in @((Join-Path $installRoot "tools\godot"), $installRoot, (Join-Path $root "tools\godot"), $root)) {
        foreach ($name in @("GODOT_EXE.exe", "godot.exe", "godot4.exe")) {
            $candidate = Join-Path $dir $name
            if (Test-Path -LiteralPath $candidate -PathType Leaf) { return (Resolve-Path -LiteralPath $candidate).Path }
        }
    }
    foreach ($name in @("godot.exe", "godot4.exe")) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    foreach ($dir in @($installRoot, (Join-Path $installRoot "tools\godot"), $root, (Join-Path $root "tools\godot"))) {
        if (Test-Path $dir) {
            $exe = Get-ChildItem -LiteralPath $dir -Filter "Godot_v4*_win64_console.exe" -File | Select-Object -First 1
            if (-not $exe) { $exe = Get-ChildItem -LiteralPath $dir -Filter "Godot_v4*_win64.exe" -File | Select-Object -First 1 }
            if ($exe) { return $exe.FullName }
        }
    }
    throw "Godot 4.7.2 nao encontrado. Baixe em https://godotengine.org/download/windows/ e coloque o executavel como tools\godot\GODOT_EXE.exe, mantenha o nome original do Godot ou defina a variavel de ambiente GODOT_EXE."
}
function Get-Health {
    try {
        $h = Invoke-RestMethod -Uri "http://127.0.0.1:3000/healthz" -TimeoutSec 1
        return ($h.service -eq "colony-world" -and $h.status -eq "ok" -and $h.phase -eq "P3.2.2" -and $h.protocol_version -eq 1)
    } catch { return $false }
}
function Invoke-NativeLogged($program, [string[]]$arguments, $stdout, $stderr, $workingDirectory = (Get-Location).ProviderPath) {
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $program
    $info.Arguments = $arguments -join ' '
    $info.WorkingDirectory = $workingDirectory
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $info
    $outFile = $null
    $errFile = $null
    try {
        $outFile = [IO.File]::Create($stdout)
        $errFile = [IO.File]::Create($stderr)
        if (-not $process.Start()) { throw "Nao foi possivel iniciar $program." }
        $outTask = $process.StandardOutput.BaseStream.CopyToAsync($outFile)
        $errTask = $process.StandardError.BaseStream.CopyToAsync($errFile)
        $process.WaitForExit()
        [void]$outTask.GetAwaiter().GetResult()
        [void]$errTask.GetAwaiter().GetResult()
        return $process.ExitCode
    } finally {
        if ($outFile) { $outFile.Dispose() }
        if ($errFile) { $errFile.Dispose() }
        $process.Dispose()
    }
}

try {
    New-Item -ItemType Directory -Path $build -Force | Out-Null
    $immutable = $env:CW_RUNTIME_IMMUTABLE -eq "1"
    $godot = Find-Godot
    $godotFile = Get-Item -LiteralPath $godot
    $godotKey = "{0}|{1}|{2}" -f $godotFile.FullName, $godotFile.Length, $godotFile.LastWriteTimeUtc.Ticks
    $prep = if ($immutable) { Join-Path $root ".cw-prepared" } else { Join-Path $build "cw-prepared" }
    $stamp = Join-Path $prep "ready.txt"
    $exe = Join-Path $prep "colony-server.exe"
    $imported = Join-Path $client ".godot\imported"
    $artifactsReady = (Test-Path -LiteralPath $stamp -PathType Leaf) -and
        ((Get-Content -LiteralPath $stamp -Raw).Trim() -eq $godotKey) -and
        (Test-Path -LiteralPath $exe -PathType Leaf) -and
        (Test-Path -LiteralPath $imported -PathType Container)
    if ($Prepared -and -not $artifactsReady) {
        throw "A preparacao desta versao esta ausente. Clique em Verificar ou Reparar no launcher."
    }
    if (-not $Prepared -and (-not $immutable -or -not $artifactsReady)) {
        New-Item -ItemType Directory -Path $prep -Force | Out-Null
        if (Test-Path -LiteralPath $stamp) { Remove-Item -LiteralPath $stamp -Force }
        Write-Host "CW_PREP server"
        $go = Get-Command go.exe -CommandType Application -ErrorAction SilentlyContinue
        if (-not $go) { throw "Go 1.24+ nao encontrado. Instale em https://go.dev/dl/ e reabra o launcher." }
        Push-Location $server
        try {
            $buildOut = Join-Path $build "server-build.$PID.out.log"
            $buildErr = Join-Path $build "server-build.$PID.err.log"
            $code = Invoke-NativeLogged $go.Source @("build", "-buildvcs=false", "-trimpath", "-o", ('"{0}"' -f $exe), "./cmd/colony") $buildOut $buildErr
            if ($code -ne 0 -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) {
                if (Test-Path -LiteralPath $buildErr) { Get-Content -LiteralPath $buildErr -Tail 12 | Write-Host }
                throw "Falha na compilacao do servidor (codigo $code). Log: $buildErr"
            }
        } finally { Pop-Location }

        Write-Host "CW_PREP godot"
        $versionOut = Join-Path $build "godot-version.$PID.out.log"
        $versionErr = Join-Path $build "godot-version.$PID.err.log"
        $code = Invoke-NativeLogged $godot @("--version") $versionOut $versionErr
        $version = Get-Content -LiteralPath $versionOut -Raw
        if ($code -ne 0 -or "$version" -notmatch "^4\.7\.2(?:\.|\s|$)") {
            throw "Godot 4.7.2 esperado. Detectado: $version. Log: $versionErr"
        }
        $importOut = Join-Path $build "godot-import.$PID.out.log"
        $importErr = Join-Path $build "godot-import.$PID.err.log"
        $importArgs = @("--headless", "--editor", "--import", "--verbose", "--path", ('"{0}"' -f $client))
        $code = Invoke-NativeLogged $godot $importArgs $importOut $importErr $client
        if ($code -eq -1073741819 -and $env:OS -eq "Windows_NT") {
            # Recover the Windows editor launch path used before V3.2, with separate file redirects.
            $firstOut = $importOut
            $firstErr = $importErr
            $importOut = Join-Path $build "godot-import.$PID.retry.out.log"
            $importErr = Join-Path $build "godot-import.$PID.retry.err.log"
            Write-Host "Godot encerrou com 0xC0000005. Repetindo a importacao com o modo anterior. Logs iniciais: $firstOut e $firstErr"
            $retry = Start-Process -FilePath $godot -WorkingDirectory $client -ArgumentList $importArgs -PassThru -Wait -WindowStyle Hidden -RedirectStandardOutput $importOut -RedirectStandardError $importErr
            $code = $retry.ExitCode
        }
        if ($null -eq $code -or $code -ne 0 -or -not (Test-Path -LiteralPath $imported -PathType Container)) {
            foreach ($log in @($importOut, $importErr)) {
                if (Test-Path -LiteralPath $log -PathType Leaf) {
                    Write-Host "Ultimas linhas de $log"
                    Get-Content -LiteralPath $log -Tail 4 | Write-Host
                }
            }
            $result = if ($code -eq -1073741819) { "0xC0000005: falha de acesso a memoria no Godot" } elseif ($null -eq $code) { "codigo de saida indisponivel" } else { "codigo $code" }
            throw "Falha ao importar Godot ($result). Logs: $importOut e $importErr"
        }
        Set-Content -LiteralPath $stamp -Value $godotKey -Encoding UTF8
    }
    if ($PrepareOnly) {
        Write-Host "CW_PREP ready"
        exit 0
    }
    if (-not (Get-Health)) {
        # An older server can still report healthy but not support /creative.
        # Never stop another process automatically.
        $existing = $null
        try { $existing = Invoke-RestMethod -Uri "http://127.0.0.1:3000/healthz" -TimeoutSec 1 } catch {}
        if ($existing -and $existing.service -eq "colony-world") {
            throw "Servidor Colony World antigo em execucao (fase $($existing.phase)). Feche o jogo anterior e seu CMD, depois execute jogar.bat novamente. Esperado P3.2.2."
        }

        $env:CW_ADDR = "127.0.0.1:3000"
        # Auxiliary local residence and voyage tests; server defaults to disabled.
        $env:CW_RESIDENCE_TEST = "1"
        Write-Host "Comandos locais: Enter, /residence, /creative ou /barco, Enter."
        if (-not $env:CW_DATA_DIR) { $env:CW_DATA_DIR = Join-Path $env:LOCALAPPDATA "ColonyWorld\dev" }
        Write-Host "Dados de conta local: $env:CW_DATA_DIR"
        $ownProcess = Start-Process -FilePath $exe -WorkingDirectory $server -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $build "server.out.log") -RedirectStandardError (Join-Path $build "server.err.log")
        $ready = $false
        for ($i=0; $i -lt 150; $i++) {
            if (Get-Health) { $ready = $true; break }
            if ($ownProcess.HasExited) { break }
            Start-Sleep -Milliseconds 100
        }
        if (-not $ready) { throw "Servidor nao respondeu. Verifique build\server.err.log e a porta 3000." }
    }
    $session = $env:CW_GAME_SESSION
    if (-not $Prepared -or $session -notmatch '^[a-f0-9]{32}$') { $session = "" }
    $request = if ($session) { Join-Path $build "game-session.$session.request" } else { "" }
    $countFile = if ($session) { Join-Path $build "game-session.$session.count" } else { "" }
    $games = @()
    $launchNumber = 0
    $lastCount = ""
    $failed = $false
    do {
        $remaining = @()
        foreach ($game in $games) {
            if ($game.HasExited) {
                $game.WaitForExit()
                if ($game.ExitCode -ne 0) {
                    Write-Host "Cliente finalizado com erro: $($game.ExitCode)"
                    $failed = $true
                }
                $game.Dispose()
            } else {
                $remaining += $game
            }
        }
        $games = $remaining
        $requested = $session -and (Test-Path -LiteralPath $request -PathType Leaf)
        if ($launchNumber -eq 0 -or ($requested -and $games.Count -lt 2)) {
            $launchNumber++
            $gameLog = Join-Path $build "godot-game.$PID.$launchNumber.log"
            try {
                $info = New-Object System.Diagnostics.ProcessStartInfo
                $info.FileName = $godot
                $info.WorkingDirectory = $client
                $info.UseShellExecute = $false
                $info.Arguments = '--path "{0}" --rendering-method gl_compatibility --log-file "{1}"' -f $client, $gameLog
                $game = [System.Diagnostics.Process]::Start($info)
                if ($null -eq $game) { throw "O cliente nao iniciou." }
                $games += $game
            } catch {
                Write-Host "Falha ao abrir cliente: $($_.Exception.Message)"
                $failed = $true
            }
        }
        if ($session) {
            $count = [string]$games.Count
            if ($count -ne $lastCount) {
                Set-Content -LiteralPath $countFile -Value $count -Encoding ASCII
                $lastCount = $count
            }
            if ($requested) { Remove-Item -LiteralPath $request -Force }
        }
        if ($games.Count -gt 0) { Start-Sleep -Milliseconds 120 }
    } while ($games.Count -gt 0)
    if ($failed) { throw "Um cliente terminou com erro. Confira os logs godot-game na pasta build." }
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host "Diagnostico: build\server.err.log e build\godot-game.*.log (arquivo mais recente)."
    exit 1
} finally {
    if ($null -ne $ownProcess -and -not $ownProcess.HasExited) {
        Stop-Process -Id $ownProcess.Id -ErrorAction SilentlyContinue
    }
}
