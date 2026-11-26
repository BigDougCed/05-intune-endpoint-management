<#
.SYNOPSIS
    Intune Remediations - remediation: set the time zone to W. Europe Standard Time and resync the clock.
#>
try {
    Set-TimeZone -Id 'W. Europe Standard Time'
    & w32tm.exe /resync /force | Out-Null
    Write-Output 'Time zone set to W. Europe Standard Time'
    exit 0
} catch {
    Write-Output "Failed: $($_.Exception.Message)"
    exit 1
}
