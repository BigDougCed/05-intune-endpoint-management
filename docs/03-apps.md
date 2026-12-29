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

## Lab case: Win32 app stuck at "waiting for install status" (2026-12-28/29)
**Symptom:** 7-Zip assigned as *Required*, device NW-81021 showed *"Es wird auf den Installationsstatus gewartet"* for hours. *Settings › Access work or school › Info* listed *"Some apps have failed to install: {308f9749-…}: DownloadFailed"*.

**Diagnosis**
1. The failing ID was **not** 7-Zip (7-Zip's app ID in the Intune URL: `ce26473f-…`), so a second, hidden install had failed.
2. Neither `C:\Program Files (x86)\Microsoft Intune Management Extension` nor the IME service existed: the **Intune Management Extension**, the agent that installs every Win32 app, was missing. 7-Zip was waiting for it.
3. *Export management log files* → `MdmDiagReport_RegistryDump.reg` (searched with `Select-String`, never double-clicked: that would import it) → key `EnterpriseDesktopAppManagement\…\MSI\{308f9749-…}`:
   - `CurrentDownloadUrl` = `…/IntuneWindowsAgent.msi` → the ID **is** the IME
   - `Status` = `0x1e` (download failed), `LastError` = **`0x80070003`** *"The system cannot find the path specified"*, `DownloadLocation` empty
4. Root cause: BITS downloads the MSI as SYSTEM into `C:\Windows\System32\config\systemprofile\AppData\Local\mdm`, and that folder did not exist on this fresh install.

**Getting admin rights on a standard-user Autopilot device**
- LAPS account `.\nw-lapsadmin`: UAC first failed because of a typo (`nw/lapsadmin`), then `runas` returned **1327** *"Account restrictions are preventing this user from signing in"*. `Get-LocalUser` later showed why: `nw-lapsadmin` **Enabled = False**. LAPS rotated its password, but the "enable account" setting of automatic account management had not taken effect → fix in `WIN-CFG-LAPS`: *Automatic Account Management Enable Account = True*.
- Workaround used: temporary elevation through Intune (*Endpoint security › Account protection › Local user group membership*, `WIN-TEMP-LocalAdmin-Anna`, Administrators, Add (Update), assigned to the Autopilot device group). Works through MDM directly, so it doesn't need the missing IME.

**Fix** (elevated PowerShell as Anna) → [screenshot](../screenshots/ime-fix.png)
```powershell
New-Item -ItemType Directory -Force "C:\Windows\System32\config\systemprofile\AppData\Local\mdm"
# force a fresh attempt: remove the failed MSI enforcement entry
Remove-Item "HKLM:\SOFTWARE\Microsoft\EnterpriseDesktopAppManagement\S-0-0-00-0000000000-0000000000-000000000-000\MSI\{308f9749-1782-48c3-ab68-61d432024897}" -Recurse
# back to least privilege in the same session
Remove-LocalGroupMember -Group Administrators -Member "AzureAD\AnnaSchmidt"
```
Then sync. Afterwards the temporary policy was deleted: deleting a *Local user group membership* policy does **not** remove the member, which is why it was removed by command first.

**Status 29.12.:** after the IME fix, the agent installed and ran `Install.ps1`, which logged *"MSI not found at …\IMECache\ce26473f-…_1\7z-x64.msi"* (exit 1 → Intune **0x80070001**). Install.ps1 now finds any `7z*x64*.msi` and logs the package contents; the app was repackaged and the content replaced, but the install still didn't succeed by the end of the day. **Next steps:** read `C:\ProgramData\Northwind\Logs\7-Zip-install.log` (now lists the files in the package) and `IntuneManagementExtension.log` (search for `ce26473f`), check that Intune shows the new content version, test `Install.ps1` locally as SYSTEM (`psexec -s`).
