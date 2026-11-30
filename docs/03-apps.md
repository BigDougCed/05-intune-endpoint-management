# 3 – App deployment

| App | Type | Assignment |
|---|---|---|
| Microsoft 365 Apps (Word, Excel, Outlook, Teams…) | Microsoft 365 Apps for Windows, 64-bit, Current Channel, German + English | Required → `GG_AllStaff` |
| Company Portal | Microsoft Store app (new) | Required → `GG_AllStaff` |
| 7-Zip | **Win32 app** (`.intunewin`), see [`apps/7-Zip`](../apps/7-Zip/) | Required → `GG_AllStaff` |
| Adobe Acrobat Reader | Microsoft Store app (new) | Available → `GG_AllStaff` (users install it from Company Portal) |

## Packaging the Win32 app
1. Download the 7-Zip **x64 MSI** from 7-zip.org and save it as `apps/7-Zip/source/7z-x64.msi` (the MSI itself is not committed)
2. Download the **Microsoft Win32 Content Prep Tool** (`IntuneWinAppUtil.exe`, from Microsoft's GitHub)
3. Package:
   ```cmd
   IntuneWinAppUtil.exe -c apps\7-Zip\source -s Install.ps1 -o apps\7-Zip\output
   ```
   (copy `Install.ps1`, `Uninstall.ps1` into `source` first)
4. Intune › *Apps › Windows › Add › Windows app (Win32)* → upload `Install.intunewin`

| Field | Value |
|---|---|
| Install command | `powershell.exe -ExecutionPolicy Bypass -NoProfile -File .\Install.ps1` |
| Uninstall command | `powershell.exe -ExecutionPolicy Bypass -NoProfile -File .\Uninstall.ps1` |
| Install behaviour | System |
| Return codes | 0 success, 1707 success, 3010 soft reboot, 1641 hard reboot, 1618 retry |
| Requirements | 64-bit, Windows 11 22H2+ |
| Detection | Custom script: [`Detect.ps1`](../apps/7-Zip/Detect.ps1) (checks `7z.exe` file version) |

## Troubleshooting
- Client log: `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\IntuneManagementExtension.log` (open with CMTrace)
- Install script log: `C:\ProgramData\Northwind\Logs\7-Zip-install.log` (written by `Install.ps1`)
- Force a check-in: Company Portal › Settings › *Sync*, or restart the *Microsoft Intune Management Extension* service

📸 `screenshots/win32-app.png`, `screenshots/company-portal.png`
