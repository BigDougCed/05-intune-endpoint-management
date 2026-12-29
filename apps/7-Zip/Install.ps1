<#
.SYNOPSIS
    Intune Win32 install script for 7-Zip (x64 MSI). Runs as SYSTEM.
.DESCRIPTION
    Installs 7z-x64.msi silently, writes a log to C:\ProgramData\Northwind\Logs and
    passes the msiexec exit code back to Intune (0 / 3010 / 1641 = success).
#>
$ErrorActionPreference = 'Stop'
$logDir = Join-Path $env:ProgramData 'Northwind\Logs'
New-Item -Path $logDir -ItemType Directory -Force | Out-Null
$log = Join-Path $logDir '7-Zip-install.log'

# Accept any 7-Zip x64 MSI name (7z-x64.msi, 7z2409-x64.msi, ...): a wrong file name broke the first lab deployment
$msiFile = Get-ChildItem -Path $PSScriptRoot -Filter '7z*x64*.msi' -File | Select-Object -First 1
if (-not $msiFile) {
    Add-Content $log "$(Get-Date -Format s) ERROR no 7z*x64*.msi in $PSScriptRoot. Files: $((Get-ChildItem $PSScriptRoot).Name -join ', ')"
    exit 1
}
$msi = $msiFile.FullName

Add-Content $log "$(Get-Date -Format s) Installing $msi"
$arguments = @('/i', "`"$msi`"", '/qn', '/norestart', '/l*v', "`"$logDir\7-Zip-msi.log`"")
$process = Start-Process -FilePath 'msiexec.exe' -ArgumentList $arguments -Wait -PassThru -WindowStyle Hidden

Add-Content $log "$(Get-Date -Format s) msiexec exit code $($process.ExitCode)"
exit $process.ExitCode
