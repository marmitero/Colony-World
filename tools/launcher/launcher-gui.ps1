# Colony World - Windows PowerShell 5.1 / WinForms. No external UI dependencies.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'process-runner.ps1')
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$build = Join-Path $root 'build'
New-Item -ItemType Directory -Path $build -Force | Out-Null
$exe = Join-Path $build 'colony-launcher.exe'
$versionFile = Join-Path $PSScriptRoot 'launcher-version.txt'
$compiledVersion = Join-Path $build 'launcher-version.txt'
$mutex = New-Object Threading.Mutex($false, 'Local\ColonyWorldGraphicalLauncher')
$owned = $false
try { $owned = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $owned = $true }
if (-not $owned) {
    [Windows.Forms.MessageBox]::Show('O launcher ja esta aberto.','Colony World') | Out-Null
    $mutex.Dispose()
    exit
}
function Color($hex) { [Drawing.ColorTranslator]::FromHtml($hex) }
$gold = Color '#D7B678'
$cream = Color '#EEE1C5'
$muted = Color '#B6B8AB'
$dark = Color '#172C2A'
$panel = Color '#233B35'
$form = New-Object Windows.Forms.Form
$form.Text = 'Colony World | Portal de Bravamar'
$form.ClientSize = New-Object Drawing.Size(940,650)
$form.MinimumSize = New-Object Drawing.Size(956,689)
$form.MaximumSize = New-Object Drawing.Size(956,689)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.BackColor = $dark
$form.ForeColor = $cream
$form.Font = New-Object Drawing.Font('Segoe UI',10)
$form.AutoScaleMode = 'Dpi'
function Label($parent,$text,$x,$y,$w,$h,$size=10,$color=$cream,$font='Segoe UI') {
    $l = New-Object Windows.Forms.Label
    $l.Text=$text; $l.Location=New-Object Drawing.Point($x,$y); $l.Size=New-Object Drawing.Size($w,$h)
    $l.Font=New-Object Drawing.Font($font,$size); $l.ForeColor=$color; $l.BackColor=[Drawing.Color]::Transparent
    $parent.Controls.Add($l); return $l
}
function Panel($x,$y,$w,$h,$bg) {
    $p=New-Object Windows.Forms.Panel
    $p.Location=New-Object Drawing.Point($x,$y); $p.Size=New-Object Drawing.Size($w,$h)
    $p.BackColor=$bg; $form.Controls.Add($p); return $p
}
function Button($parent,$text,$x,$y,$w,$h,$primary=$false) {
    $b=New-Object Windows.Forms.Button
    $b.Text=$text; $b.Location=New-Object Drawing.Point($x,$y); $b.Size=New-Object Drawing.Size($w,$h)
    $b.FlatStyle='Flat'; $b.FlatAppearance.BorderColor=$gold; $b.Cursor=[Windows.Forms.Cursors]::Hand
    $b.BackColor=if($primary){Color '#B58A48'}else{Color '#30473D'}
    $b.ForeColor=if($primary){Color '#172C2A'}else{$cream}
    $b.Font=New-Object Drawing.Font('Segoe UI',$(if($primary){18}else{10}),[Drawing.FontStyle]::Bold)
    $parent.Controls.Add($b); return $b
}
$hero=Panel 0 0 940 150 (Color '#344B3C')
$hero.Add_Paint({
    param($sender,$e)
    $r=$sender.ClientRectangle
    $brush=New-Object Drawing.Drawing2D.LinearGradientBrush($r,(Color '#23413D'),(Color '#AC854D'),0)
    $e.Graphics.FillRectangle($brush,$r); $brush.Dispose()
    $pen=New-Object Drawing.Pen($gold,2)
    $e.Graphics.DrawLine($pen,0,148,940,148); $pen.Dispose()
})
$null=Label $hero 'C O L O N Y   W O R L D' 28 22 880 65 31 $cream 'Georgia'
$null=Label $hero 'PORTAL DE BRAVAMAR  /  UMA NOVA FRONTEIRA' 32 94 880 30 12 $gold
$feature=Panel 20 168 535 280 $panel
$art=Join-Path $root 'docs\p0\bravamar-overview.png'
if(Test-Path -LiteralPath $art -PathType Leaf) {
    try {
        $image=[Drawing.Image]::FromFile($art)
        $feature.BackgroundImage=New-Object Drawing.Bitmap($image)
        $image.Dispose(); $feature.BackgroundImageLayout='Zoom'
    } catch {}
}
$caption=New-Object Windows.Forms.Panel
$caption.Location=New-Object Drawing.Point(0,170); $caption.Size=New-Object Drawing.Size(535,110); $caption.BackColor=$panel
$feature.Controls.Add($caption)
$featureTitle=Label $caption '' 16 8 500 35 21 $gold 'Georgia'
$featureText=Label $caption '' 18 49 415 52 11 $cream
$prev=Button $caption '<' 442 63 35 33
$next=Button $caption '>' 485 63 35 33
$slides=@(
    @{Title='Bem-vindo a Bravamar';Text='Explore a vila, conheca seus habitantes e escreva sua propria historia.'},
    @{Title='Construa o seu lar';Text='Personalize sua residencia e desenvolva sua vocacao no mundo.'},
    @{Title='Contratos e comercio';Text='Conheca o sistema de contratos de servico da fase P1.8.'}
)
$script:slide=0
function Render-Slide {
    $featureTitle.Text=$slides[$script:slide].Title
    $featureText.Text=$slides[$script:slide].Text
}
$prev.Add_Click({$script:slide=($script:slide+$slides.Count-1)%$slides.Count; Render-Slide})
$next.Add_Click({$script:slide=($script:slide+1)%$slides.Count; Render-Slide})
Render-Slide
$news=Panel 570 168 350 280 $panel
$null=Label $news 'CRONICAS DA COLONIA' 15 12 320 34 15 $gold 'Georgia'
$null=Label $news 'P1.8  |  DESENVOLVIMENTO' 15 57 320 25 11 $gold
$null=Label $news 'Contratos de servico, prazos e entregas verificadas.' 15 85 320 48 10 $cream
$null=Label $news 'P1.7  |  RESIDENCIAS' 15 137 320 25 11 $gold
$null=Label $news 'Construcoes, inventario e melhorias de interface.' 15 164 320 45 10 $cream
$newsButton=Button $news 'Ver notas no GitHub' 15 224 320 40
$newsButton.Add_Click({Start-Process 'https://github.com/marmitero/colony-world/commits/main/'})
$statusPanel=Panel 20 465 900 165 (Color '#20332F')
$status=Label $statusPanel 'Preparando launcher...' 12 8 675 26 12 $gold
$versions=Label $statusPanel 'Local: --  |  Disponivel: --' 12 37 670 21 9 $muted
$file=Label $statusPanel 'Arquivo: aguardando' 12 62 675 20 9 $cream
$file.AutoEllipsis=$true
$fileBar=New-Object Windows.Forms.ProgressBar
$fileBar.Location=New-Object Drawing.Point(12,84); $fileBar.Size=New-Object Drawing.Size(660,9); $statusPanel.Controls.Add($fileBar)
$total=Label $statusPanel 'Total: aguardando' 12 98 675 20 9 $cream
$totalBar=New-Object Windows.Forms.ProgressBar
$totalBar.Location=New-Object Drawing.Point(12,118); $totalBar.Size=New-Object Drawing.Size(660,12); $statusPanel.Controls.Add($totalBar)
$check=Button $statusPanel 'Verificar' 690 10 98 32
$repair=Button $statusPanel 'Reparar' 797 10 90 32
$play=Button $statusPanel 'JOGAR' 690 52 197 78 $true
$offline=Button $statusPanel 'Modo local' 690 135 197 25
$logLink=Label $statusPanel 'Logs e diagnostico: pasta build' 12 137 660 22 9 $muted
$logLink.Cursor=[Windows.Forms.Cursors]::Hand
$logLink.Add_Click({Start-Process explorer.exe -ArgumentList ('"'+$build+'"')})
$script:proc=$null
$script:stage=''
$script:ready=$false
$script:remote='--'
$script:local='--'
$script:mode=''
$script:stdout=''
$script:stderr=''
$script:sequence=0
$script:job=$null
$script:gameSession=''
$script:gameCount=''
$script:gameRequest=''
$script:diagnostic=Join-Path $build 'launcher-diagnostic.log'
$script:command=''
function Write-Diagnostic($message) {
    $line=("[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'),$message)
    Add-Content -LiteralPath $script:diagnostic -Value $line -Encoding UTF8
    Write-Host $line
}
Write-Diagnostic 'Launcher visual V3.3 iniciado.'

function Set-Buttons($busy) {
    $check.Enabled=(-not $busy); $repair.Enabled=(-not $busy)
    $offline.Enabled=(-not $busy); $play.Enabled=(-not $busy -and $script:ready)
}
function Read-Version {
    $script:local='original / nao verificada'
    try {
        $state=Get-Content -LiteralPath (Join-Path $root '.cw-launcher\state.json') -Raw | ConvertFrom-Json
        if($state.active.commit -match '^[0-9a-f]{40}$') { $script:local=$state.active.commit.Substring(0,8) }
    } catch {}
    $versions.Text="Local: $script:local  |  Disponivel: $script:remote"
}
function Begin-Process($program,$arguments,$stage) {
    $script:sequence++
    $script:stdout=Join-Path $build "launcher-gui-$PID-$script:sequence.out.log"
    $script:stderr=Join-Path $build "launcher-gui-$PID-$script:sequence.err.log"
    $script:stage=$stage
    $script:command=$program+' '+($arguments -join ' ')
    Write-Diagnostic ("Iniciando {0}: {1}" -f $stage,$script:command)
    $script:job=Start-CWProcess $program $arguments $root $script:stdout $script:stderr
    $script:proc=$script:job.Process
    Write-Diagnostic ("PID: {0}; stdout: {1}; stderr: {2}" -f $script:proc.Id,$script:stdout,$script:stderr)
}
function Fail($message) {
    $script:proc=$null; $script:job=$null; $script:ready=$false
    $details=@()
    foreach($log in @($script:stderr,$script:stdout)){
        if($log -and (Test-Path -LiteralPath $log)){
            $details+=@(Get-Content -LiteralPath $log -Tail 12 -ErrorAction SilentlyContinue)
        }
    }
    $detail=($details -join [Environment]::NewLine).Trim()
    if(-not $detail){$detail='O processo nao escreveu no stdout/stderr. Consulte o codigo de saida e o comando no diagnostico.'}
    Write-Diagnostic ("FALHA: {0} | {1}" -f $message,$detail)
    $status.Text=$message; $file.Text='Diagnostico: build\launcher-diagnostic.log'
    $total.Text='Operacao interrompida'
    [void][Windows.Forms.MessageBox]::Show(($message+[Environment]::NewLine+[Environment]::NewLine+$detail+[Environment]::NewLine+[Environment]::NewLine+'Arquivo: '+$script:diagnostic),'Colony World - Diagnostico')
    $fileBar.Style='Blocks'; $totalBar.Style='Blocks'; Set-Buttons $false
}
function Start-Update {
    try {
        $argsList=@('-root',('"'+$root+'\."'),'-prepare-game')
        if($script:mode -eq 'repair'){$argsList+='-repair'}
        if($script:mode -eq 'offline'){$argsList+='-offline'}
        Begin-Process $exe $argsList 'update'
        $status.Text='Verificando arquivos do Colony World...'
    } catch { Fail $_.Exception.Message }
}
function Prepare($mode) {
    $script:mode=$mode; $script:ready=$false; $script:remote='--'; $script:stdout=''; $script:stderr=''; Read-Version
    Set-Buttons $true
    $status.Text='Preparando atualizador...'; $file.Text='Aguardando'; $total.Text='Verificando versao'
    $fileBar.Style='Marquee'; $totalBar.Style='Marquee'; $fileBar.Value=0; $totalBar.Value=0
    try {
        $needsBuild= -not (Test-Path -LiteralPath $exe -PathType Leaf)
        if(-not $needsBuild) {
            $needsBuild= -not (Test-Path -LiteralPath $compiledVersion -PathType Leaf)
            if(-not $needsBuild){$needsBuild=(Get-Content -LiteralPath $compiledVersion -Raw) -ne (Get-Content -LiteralPath $versionFile -Raw)}
        }
        if($needsBuild) {
            $go=(Get-Command go.exe -ErrorAction Stop).Source
            $argsList=@('-C',('"'+$PSScriptRoot+'"'),'build','-buildvcs=false','-trimpath','-o',('"'+$exe+'"'),'.')
            Begin-Process $go $argsList 'build'
        } else { Start-Update }
    } catch { Fail $_.Exception.Message }
}
$check.Add_Click({Prepare 'normal'})
$repair.Add_Click({Prepare 'repair'})
$offline.Add_Click({Prepare 'offline'})
function Update-GameButton {
    $count=0
    if(Test-Path -LiteralPath $script:gameCount -PathType Leaf) {
        $value=Get-Content -LiteralPath $script:gameCount -ErrorAction SilentlyContinue
        if($value -match '^[012]$'){$count=[int]$value}
    }
    $pending=Test-Path -LiteralPath $script:gameRequest -PathType Leaf
    $play.Enabled=($count -eq 1 -and -not $pending)
    $play.Text=if($count -eq 2){'2 JANELAS ABERTAS'}elseif($pending){'ABRINDO...'}else{'JOGAR (2a JANELA)'}
    if($count -gt 0){
        $status.Text="$count de 2 janelas abertas."
        $file.Text='Use contas diferentes para testar multiplayer.'
    }
}
$play.Add_Click({
    if(-not $script:ready){return}
    if($null -ne $script:proc) {
        if($script:stage -ne 'game' -or -not $play.Enabled){return}
        try {
            New-Item -ItemType File -Path $script:gameRequest -ErrorAction Stop | Out-Null
            Update-GameButton
        } catch {
            Write-Diagnostic $_.Exception.Message
            Update-GameButton
        }
        return
    }
    Set-Buttons $true
    $script:gameSession=[Guid]::NewGuid().ToString('N')
    $script:gameCount=Join-Path $build "game-session.$script:gameSession.count"
    $script:gameRequest=Join-Path $build "game-session.$script:gameSession.request"
    $status.Text='Iniciando o jogo...'; $file.Text='Abrindo o cliente.'
    try {
        $env:CW_GAME_SESSION=$script:gameSession
        Begin-Process $exe @('-root',('"'+$root+'\."'),'-play-prepared') 'game'
    } catch { Fail $_.Exception.Message }
    finally { Remove-Item Env:CW_GAME_SESSION -ErrorAction SilentlyContinue }
})
$env:CW_LAUNCHER_GUI='1'
$timer=New-Object Windows.Forms.Timer
$timer.Interval=350
$timer.Add_Tick({
    if($null -eq $script:proc){return}
    try {
        $lines=@(Get-Content -LiteralPath $script:stdout -Tail 30 -ErrorAction SilentlyContinue)
        foreach($line in $lines) {
            if($line -match '^CW_REMOTE ([0-9a-f]{8})$'){$script:remote=$Matches[1]; Read-Version}
            elseif($line -match '^CW_PROGRESS (\d+) (\d+)$'){
                $done=[int]$Matches[1]; $count=[int]$Matches[2]
                if($count -gt 0){$totalBar.Style='Blocks';$totalBar.Value=[Math]::Min(100,[int](100*$done/$count));$total.Text="Total: $done / $count arquivos verificados"}
                $fileBar.Style='Blocks'; $fileBar.Value=100
            }
            elseif($line -match '^CW_PREP (server|godot)$'){
                $status.Text=if($Matches[1] -eq 'server'){'Preparando o servidor local...'}else{'Importando o cliente Godot...'}
                $file.Text='Jogar sera habilitado ao terminar.'
                $fileBar.Style='Marquee'
                $totalBar.Style='Marquee'
                $total.Text='Preparando a versao local'
            }
            elseif($line -match '^\[\d+/\d+\] Baixando (.+)$'){
                $file.Text='Arquivo: '+$Matches[1]; $fileBar.Style='Marquee'
            }
        }
        if(-not $script:proc.HasExited){
            if($script:stage -eq 'game'){Update-GameButton}
            return
        }
        $job=$script:job
        $script:proc=$null; $script:job=$null
        $code=Complete-CWProcess $job
        Write-Diagnostic ("Etapa {0} finalizada: codigo {1}" -f $script:stage,$code)
        if($script:stage -eq 'build') {
            if($code -ne 0){Fail "Falha ao compilar o atualizador (codigo $code).";return}
            if(-not (Test-Path -LiteralPath $exe -PathType Leaf)){Fail 'Compilador retornou sucesso, mas o executavel nao existe.';return}
            Copy-Item -LiteralPath $versionFile -Destination $compiledVersion -Force
            Start-Update;return
        }
        if($script:stage -eq 'game') {
            Remove-Item -LiteralPath @($script:gameCount,$script:gameRequest) -Force -ErrorAction SilentlyContinue
            $play.Text='JOGAR'
            $form.WindowState='Normal'
            if($code -ne 0){Fail "O jogo terminou com erro (codigo $code).";return}
            $status.Text='Jogo encerrado. Pronto para jogar.'; Set-Buttons $false;return
        }
        if($code -ne 0){Fail "Falha ao preparar o jogo (codigo $code).";return}
        $all=@(Get-Content -LiteralPath $script:stdout -ErrorAction SilentlyContinue)
        $remoteLine=$all | Where-Object {$_ -match '^CW_REMOTE [0-9a-f]{8}$'} | Select-Object -Last 1
        if($remoteLine){$script:remote=$remoteLine.Substring(10)}
        Read-Version
        $recoveryLine=$all | Where-Object {$_ -match '^CW_RECOVERY [0-9a-f]{8}$'} | Select-Object -Last 1
        if($recoveryLine -and -not $remoteLine){$script:remote=$recoveryLine.Substring(12); Read-Version}
        $fallback=($script:mode -eq 'offline' -or ($all -match '^Atualizacao indisponivel:').Count -gt 0)
        $legacy=$all -contains 'CW_PREP legacy'
        $status.Text=if($legacy){'Versao anterior: preparacao ao clicar em Jogar.'}elseif($recoveryLine){'Versao de recuperacao pronta para jogar.'}elseif($fallback){'Modo local pronto para jogar.'}else{'Pronto para jogar!'}
        $file.Text=if($legacy){'Atualize para habilitar a abertura rapida.'}else{'Cliente e servidor preparados.'}
        $total.Text=if($recoveryLine){'API indisponivel. Recuperacao verificada.'}elseif($fallback){'GitHub: consulta nao confirmada (veja o log)'}else{'Total: versao pronta'}
        $fileBar.Style='Blocks';$totalBar.Style='Blocks'
        $fileBar.Value=100;$totalBar.Value=100
        $script:ready=$true;Set-Buttons $false
    } catch { if($null -eq $script:proc){Fail $_.Exception.Message} else { Write-Diagnostic ('Erro ao monitorar processo: '+$_.Exception.Message) } }
})
$form.Add_FormClosing({
    param($sender,$e)
    if($null -ne $script:proc){$e.Cancel=$true; [Windows.Forms.MessageBox]::Show('Aguarde a operacao ou feche o jogo antes de sair.','Colony World') | Out-Null}
})
$form.Add_Shown({$timer.Start(); Prepare 'normal'})
try { [void]$form.ShowDialog() }
finally {
    $timer.Stop();$timer.Dispose()
    if($feature.BackgroundImage){$feature.BackgroundImage.Dispose()}
    $form.Dispose();$mutex.ReleaseMutex();$mutex.Dispose()
}
