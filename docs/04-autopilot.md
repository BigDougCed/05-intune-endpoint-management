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

## Lab run (2026-12-22/23)
**Result:** Anna signs in at OOBE → Entra join + Intune enrollment → Windows Hello for Business PIN → desktop. Device `NW-81021`, ownership **Unternehmen** (corporate), primary user Anna → [Intune](../screenshots/device-enrolled.png) · [desktop](../screenshots/autopilot-desktop.png)

**Problem 1: error 8018000a "This device is already enrolled"** at Anna's sign-in.
- Cause: during the hash upload in OOBE, `adm-cedric` signed in interactively. The Windows sign-in broker (WAM) quietly **registered the VM in Entra for adm-cedric**, and because the MDM user scope is *All*, it was even **enrolled in Intune as adm-cedric's personal device**. Anna's enrollment then hit the existing one.
- Diagnosis: Entra › Devices showed the same name twice: one *Entra joined* (Autopilot object, owner Anna, keep!) and one *Entra registered* (owner adm-cedric, MDM Intune).
- Fix: delete the stale record in **Intune first, then Entra** (never the Autopilot object), give the VM a new empty disk (same VM = same serial = Autopilot registration still valid), reinstall, sign in as the user only.
- Lesson: **never sign in with an admin account inside an Autopilot device.** Export the hash offline (`Get-AutopilotHash.ps1` → CSV) and import it on the admin PC.

**Problem 2: "wrong password"** for Anna: two different Annas exist (on-prem AD from project 02, cloud from project 04, no sync yet). Cloud password reset in Entra, then changed straight away in a browser (InPrivate) so OOBE wasn't the first test.

**Problem 3: "We've seen that password too many times before"**: Entra Password Protection's global banned password list also blocks variations (`Northwind2026!`, `Winter2025!`). Use a passphrase of unrelated words. Production: add a custom banned list (company name, city, products) and the Password Protection agent for on-prem AD.

**Notes**
- The ISO turned out to be **Windows 11 Enterprise Evaluation** (90 days), not Pro: Autopilot and Intune work the same; a lab VM only.
- Hyper-V offered an *enhanced session* (RDP) at the Windows Hello step: closed it and stayed in the basic console, because Entra accounts often can't sign in over the enhanced session.
- The device name changed from `NW-23393` (first attempt) to `NW-81021`: `%RAND:5%` is generated per enrollment.

## 4. Enrollment Status Page (ESP)
Show app and profile installation progress; block device use until **Microsoft 365 Apps, Company Portal and 7-Zip** are installed; timeout 60 min; allow reset on error.

## 5. Test
1. Reset the VM: *Settings › System › Recovery › Reset this PC* (or a clean checkpoint before OOBE)
2. OOBE shows "Welcome to Northwind Handel GmbH" (company branding from project 04)
3. Sign in → ESP → desktop with all apps, BitLocker enabled, device named `NW-xxxxx`

Troubleshooting: `mdmdiagnosticstool.exe -area Autopilot -cab C:\Temp\autopilot.cab`, and the Autopilot event log *Microsoft-Windows-ModernDeployment-Diagnostics-Provider*.

📸 `screenshots/autopilot.png`, `screenshots/esp.png`
