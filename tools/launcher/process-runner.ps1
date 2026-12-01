# Own the .NET Process handle from creation until exit. Windows PowerShell's
# Start-Process -PassThru can lose exit-code information for a fast child.
function Start-CWProcess($program,$arguments,$workingDirectory,$stdout,$stderr) {
    $info=New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName=$program
    $info.Arguments=($arguments -join ' ')
    $info.WorkingDirectory=$workingDirectory
    $info.UseShellExecute=$false
    $info.CreateNoWindow=$true
    $info.RedirectStandardOutput=$true
    $info.RedirectStandardError=$true
    $process=New-Object System.Diagnostics.Process
    $process.StartInfo=$info
    $outStream=$null; $errStream=$null
    try {
        $outStream=New-Object IO.FileStream($stdout,[IO.FileMode]::Create,[IO.FileAccess]::Write,[IO.FileShare]::ReadWrite,1)
        $errStream=New-Object IO.FileStream($stderr,[IO.FileMode]::Create,[IO.FileAccess]::Write,[IO.FileShare]::ReadWrite,1)
        if(-not $process.Start()){throw 'Processo nao iniciado.'}
        $outTask=$process.StandardOutput.BaseStream.CopyToAsync($outStream)
        $errTask=$process.StandardError.BaseStream.CopyToAsync($errStream)
        return [pscustomobject]@{Process=$process;OutTask=$outTask;ErrTask=$errTask;OutStream=$outStream;ErrStream=$errStream}
    } catch {
        if($outStream){$outStream.Dispose()}
        if($errStream){$errStream.Dispose()}
        $process.Dispose()
        throw
    }
}
function Complete-CWProcess($job) {
    try {
        $job.Process.WaitForExit()
        [void]$job.OutTask.GetAwaiter().GetResult()
        [void]$job.ErrTask.GetAwaiter().GetResult()
        $job.OutStream.Flush(); $job.ErrStream.Flush()
        $code=$job.Process.ExitCode
        if($null -eq $code){throw 'Codigo de saida indisponivel.'}
        return [int]$code
    } finally {
        $job.OutStream.Dispose(); $job.ErrStream.Dispose(); $job.Process.Dispose()
    }
}
