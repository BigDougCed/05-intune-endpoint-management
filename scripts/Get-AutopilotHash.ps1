#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Collects the Windows Autopilot hardware hash of this device into a CSV for import in Intune.

.DESCRIPTION
    Wraps Microsoft's Get-WindowsAutopilotInfo script from the PowerShell Gallery.
    The CSV goes to C:\Autopilot\<serial>.csv. Import it under
    Intune > Devices > Windows > Enrollment > Windows Autopilot devices > Import.
    (Get-WindowsAutopilotInfo -Online can upload directly, but needs admin consent for its app.)

.EXAMPLE
    .\Get-AutopilotHash.ps1 -GroupTag NL-Sales
#>
[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z0-9-]{0,40}$')][string]$GroupTag = '',
    [string]$OutputFolder = 'C:\Autopilot'
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if (-not (Get-Command Get-WindowsAutopilotInfo -ErrorAction SilentlyContinue)) {
    Write-Host 'Installing Get-WindowsAutopilotInfo from the PowerShell Gallery...'
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope CurrentUser | Out-Null
    Install-Script -Name Get-WindowsAutopilotInfo -Force -Scope CurrentUser
    $docs = [Environment]::GetFolderPath('MyDocuments')     # respects OneDrive folder redirection
    $env:Path += ";$docs\WindowsPowerShell\Scripts;$docs\PowerShell\Scripts"
}

New-Item -Path $OutputFolder -ItemType Directory -Force | Out-Null
$serial = (Get-CimInstance Win32_BIOS).SerialNumber -replace '[^A-Za-z0-9-]', ''
$file = Join-Path $OutputFolder "$serial.csv"

$params = @{ OutputFile = $file }
if ($GroupTag) { $params.GroupTag = $GroupTag }
Get-WindowsAutopilotInfo @params

Write-Host "Hardware hash saved to $file" -ForegroundColor Green
Write-Host 'Do not commit this file to GitHub: it identifies the physical device.' -ForegroundColor Yellow
