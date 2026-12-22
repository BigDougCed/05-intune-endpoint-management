# 4 – Windows Autopilot

Goal: a new laptop is unpacked, connected to Wi-Fi, the user signs in, and **without IT touching it** the device is Entra-joined, enrolled, encrypted and has all required apps.

## 1. Register the device (hardware hash)
**Lab (done 2026-12-22):** new VM `NW-WS-002` (Gen 2, vTPM, Secure Boot, 4 GB fixed RAM, *Default Switch* for internet, no domain join). Windows 11 **Pro** installed and stopped at the first OOBE screen. Region **Germany** and keyboard **German** set first, then **Shift+F10**:
```powershell
powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force   # applies to this window only: repeat in every new window
Install-Script -Name Get-WindowsAutopilotInfo -Force
Get-WindowsAutopilotInfo -Online -GroupTag NW-Std                   # sign in as adm-cedric (Intune admin)
```
Result: *1 devices imported successfully* (123 s) → [screenshot](../screenshots/autopilot-import.png) (tenant ID and serial removed)

Offline alternative: `.\scripts\Get-AutopilotHash.ps1 -GroupTag NW-Std` → CSV → Intune › *Devices › Enrollment › Windows › Devices (Windows Autopilot)* › **Import**. In production the vendor or reseller registers devices directly.

**Lab findings**
- The English ISO starts OOBE with a **US keyboard**: on a German keyboard `y`/`z` and `-` come out wrong, so set the German layout before opening the prompt.
- `cmd` doesn't run PowerShell commands: start `powershell` first and check for the `PS` prompt.
- *"Microsoft account doesn't exist"* at sign-in = address typed wrong or incomplete (full UPN needed; `@` depends on the layout).
- A second PowerShell window blocked the script again (*running scripts is disabled*): the process-scope execution policy doesn't carry over.
- The Intune device list stayed empty after the first attempt; re-running the import in the right window showed the real result. Lesson: always read the script output to the end before checking the portal.

## 2. Dynamic device group
`DG_Autopilot_NW-Std`, rule: `(device.devicePhysicalIds -any (_ -eq "[OrderID]:NW-Std"))`
The **group tag** is stored as `[OrderID]` on the device: one tag per device type/department means one profile per tag. → [group](../screenshots/autopilot-group.png)

Note: the group overview still showed *0 members / processing not started* while the Autopilot list already said **Zugewiesen**: the Autopilot service evaluates the rule on its own; Entra's member count catches up later.

## 3. Deployment profile `Northwind_UserDriven`
| Setting | Value |
|---|---|
| Deployment mode | User-driven |
| Join type | Microsoft Entra joined |
| Microsoft Software License Terms | Hide |
| Privacy settings | Hide |
| Hide change account options | Hide |
| User account type | **Standard** (not local admin) |
| Apply device name template | `NW-%RAND:5%` in the lab (VM serials are long); `NW-%SERIAL%` on real hardware (max 15 characters) |
| Language / region | Operating system default, keyboard automatically configured |

Assigned to `DG_Autopilot_NW-Std` → [profile](../screenshots/autopilot-profile.png). Profile status on the device: **Zugewiesen** (Assigned) → [Autopilot devices](../screenshots/autopilot.png) (serial removed)

## 4. Enrollment Status Page (ESP)
Show app and profile installation progress; block device use until **Microsoft 365 Apps, Company Portal and 7-Zip** are installed; timeout 60 min; allow reset on error.

## 5. Test
1. Reset the VM: *Settings › System › Recovery › Reset this PC* (or a clean checkpoint before OOBE)
2. OOBE shows "Welcome to Northwind Handel GmbH" (company branding from project 04)
3. Sign in → ESP → desktop with all apps, BitLocker enabled, device named `NW-xxxxx`

Troubleshooting: `mdmdiagnosticstool.exe -area Autopilot -cab C:\Temp\autopilot.cab`, and the Autopilot event log *Microsoft-Windows-ModernDeployment-Diagnostics-Provider*.

📸 `screenshots/autopilot.png`, `screenshots/esp.png`
