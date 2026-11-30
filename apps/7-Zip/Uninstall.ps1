<#
.SYNOPSIS
    Intune Win32 uninstall script for 7-Zip. Finds the MSI product code in the registry
    (so it works for any 7-Zip MSI version) and removes it silently.
#>
$ErrorActionPreference = 'Stop'
$logDir = Join-Path $env:ProgramData 'Northwind\Logs'
New-Item -Path $logDir -ItemType Directory -Force | Out-Null
$log = Join-Path $logDir '7-Zip-uninstall.log'

$uninstallKeys = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$products = Get-ItemProperty $uninstallKeys -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName -like '7-Zip*' -and $_.PSChildName -match '^\{[0-9A-F-]+\}$' }

if (-not $products) {
    Add-Content $log "$(Get-Date -Format s) 7-Zip MSI not found - nothing to do"
    exit 0
}

$exitCode = 0
foreach ($p in $products) {
    Add-Content $log "$(Get-Date -Format s) Uninstalling $($p.DisplayName) $($p.PSChildName)"
    $proc = Start-Process msiexec.exe -ArgumentList @('/x', $p.PSChildName, '/qn', '/norestart') -Wait -PassThru -WindowStyle Hidden
    Add-Content $log "$(Get-Date -Format s) exit code $($proc.ExitCode)"
    if ($proc.ExitCode -notin 0, 1605, 3010) { $exitCode = $proc.ExitCode }   # 1605 = not installed
}
exit $exitCode
