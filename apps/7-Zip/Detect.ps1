<#
.SYNOPSIS
    Intune Win32 custom detection script for 7-Zip.
.DESCRIPTION
    Intune rule: the app counts as INSTALLED when the script exits 0 AND writes something to STDOUT.
    Exit 0 with no output (or a non-zero exit) = not installed.
    Raise $MinimumVersion when you package a newer MSI, so Intune upgrades older installs.
#>
$MinimumVersion = [version]'24.0'
$exe = Join-Path $env:ProgramFiles '7-Zip\7z.exe'

if (Test-Path $exe) {
    try {
        $raw = (Get-Item $exe).VersionInfo.ProductVersion
        $installed = [version]($raw -replace '[^0-9.]', '')
        if ($installed -ge $MinimumVersion) {
            Write-Output "7-Zip $installed detected"
            exit 0
        }
    } catch {
        # Unreadable version -> treat as not detected so Intune reinstalls
        exit 0
    }
}
exit 0   # no output -> not detected
