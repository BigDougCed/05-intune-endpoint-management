#Requires -Modules Microsoft.Graph.Authentication, Microsoft.Graph.DeviceManagement
<#
.SYNOPSIS
    Intune device health report: non-compliant, unencrypted and stale devices.

.DESCRIPTION
    Pulls all managed Windows devices from Microsoft Graph and flags:
      - ComplianceState other than 'compliant'
      - IsEncrypted = false (BitLocker missing)
      - LastSyncDateTime older than -StaleDays (default 7) -> device off, broken agent, or lost
    Exports a CSV and prints a summary for the weekly IT meeting.

.EXAMPLE
    .\Get-IntuneComplianceReport.ps1
    .\Get-IntuneComplianceReport.ps1 -StaleDays 14 -IncludeAllPlatforms
#>
[CmdletBinding()]
param(
    [int]$StaleDays = 7,
    [switch]$IncludeAllPlatforms,
    [string]$OutputPath = (Join-Path (Split-Path $PSScriptRoot -Parent) ('output\intune-report-{0:yyyyMMdd}.csv' -f (Get-Date)))
)

$ErrorActionPreference = 'Stop'
Connect-MgGraph -Scopes 'DeviceManagementManagedDevices.Read.All' -NoWelcome

$properties = 'id', 'deviceName', 'userPrincipalName', 'operatingSystem', 'osVersion', 'complianceState',
              'isEncrypted', 'lastSyncDateTime', 'model', 'serialNumber', 'managedDeviceOwnerType'
$devices = Get-MgDeviceManagementManagedDevice -All -Property $properties
if (-not $IncludeAllPlatforms) { $devices = $devices | Where-Object OperatingSystem -eq 'Windows' }

$cutoff = (Get-Date).AddDays(-$StaleDays)
$report = foreach ($d in $devices) {
    $issues = @()
    if ($d.ComplianceState -ne 'compliant') { $issues += "Compliance: $($d.ComplianceState)" }
    if (-not $d.IsEncrypted)                { $issues += 'Not encrypted' }
    if ($d.LastSyncDateTime -lt $cutoff)    { $issues += "No sync for $([int]((Get-Date) - $d.LastSyncDateTime).TotalDays) days" }

    [pscustomobject]@{
        Device     = $d.DeviceName
        User       = $d.UserPrincipalName
        OS         = "$($d.OperatingSystem) $($d.OsVersion)"
        Compliance = $d.ComplianceState
        Encrypted  = $d.IsEncrypted
        LastSync   = $d.LastSyncDateTime
        Model      = $d.Model
        Serial     = $d.SerialNumber
        Ownership  = $d.ManagedDeviceOwnerType
        Issues     = ($issues -join '; ')
        Status     = if ($issues) { 'ACTION' } else { 'OK' }
    }
}

$report = @($report | Sort-Object Status, Device)
$dir = Split-Path $OutputPath -Parent
if (-not (Test-Path $dir)) { New-Item $dir -ItemType Directory -Force | Out-Null }
$report | Export-Csv $OutputPath -NoTypeInformation -Encoding UTF8 -Delimiter ';'

$ok = @($report | Where-Object Status -eq 'OK').Count
Write-Host "`nIntune devices: $($report.Count) total, $ok OK, $($report.Count - $ok) need action" -ForegroundColor Cyan
$report | Where-Object Status -eq 'ACTION' | Format-Table Device, User, Compliance, Encrypted, LastSync, Issues -AutoSize -Wrap
Write-Host "CSV: $OutputPath"
