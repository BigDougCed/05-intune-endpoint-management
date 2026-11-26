<#
.SYNOPSIS
    Intune Remediations - detection: is the device in the German time zone?
.DESCRIPTION
    Exit 0 = compliant (nothing to do), exit 1 = run the remediation script.
    Real-world reason: devices set up abroad or reset show wrong meeting times in Outlook/Teams.
#>
$expected = 'W. Europe Standard Time'
$current = (Get-TimeZone).Id
if ($current -eq $expected) {
    Write-Output "OK: $current"
    exit 0
}
Write-Output "Wrong time zone: $current"
exit 1
