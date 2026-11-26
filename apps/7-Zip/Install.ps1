<#
.SYNOPSIS
    Intune Win32 install script for 7-Zip (x64 MSI). Runs as SYSTEM.
.DESCRIPTION
    Installs 7z-x64.msi silently, writes a log to C:\ProgramData\NordLicht\Logs and
    passes the msiexec exit code back to Intune (0 / 3010 / 1641 = success).
#>
$ErrorActionPreference = 'Stop'
$logDir = Join-Path $env:ProgramData 'NordLicht\Logs'
New-Item -Path $logDir -ItemType Directory -Force | Out-Null
$log = Join-Path $logDir '7-Zip-install.log'

$msi = Join-Path $PSScriptRoot '7z-x64.msi'
if (-not (Test-Path $msi)) {
    Add-Content $log "$(Get-Date -Format s) ERROR MSI not found at $msi"
    exit 1
}

Add-Content $log "$(Get-Date -Format s) Installing $msi"
$arguments = @('/i', "`"$msi`"", '/qn', '/norestart', '/l*v', "`"$logDir\7-Zip-msi.log`"")
$process = Start-Process -FilePath 'msiexec.exe' -ArgumentList $arguments -Wait -PassThru -WindowStyle Hidden

Add-Content $log "$(Get-Date -Format s) msiexec exit code $($process.ExitCode)"
exit $process.ExitCode
