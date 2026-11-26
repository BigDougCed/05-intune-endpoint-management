# 4 – Windows Autopilot

Goal: a new laptop is unpacked, connected to Wi-Fi, the user signs in, and **without IT touching it** the device is Entra-joined, enrolled, encrypted and has all required apps.

## 1. Register the device (hardware hash)
On the device (or the Hyper-V VM with a vTPM), in PowerShell as administrator:
```powershell
.\scripts\Get-AutopilotHash.ps1 -GroupTag NL-Sales
```
Upload the CSV: Intune › *Devices › Windows › Enrollment › Devices (Windows Autopilot)* › **Import**.
In production the hardware vendor or reseller registers devices directly.

## 2. Dynamic device group
`DYN_Autopilot_Devices`, rule: `(device.devicePhysicalIDs -any (_ -startsWith "[ZTDId]"))`

## 3. Deployment profile `NordLicht-UserDriven`
| Setting | Value |
|---|---|
| Deployment mode | User-driven |
| Join type | Microsoft Entra joined |
| Microsoft Software License Terms | Hide |
| Privacy settings | Hide |
| User account type | **Standard** (not local admin) |
| Apply device name template | `NL-%SERIAL%` (max 15 characters) |
| Language / region | Operating system default / German keyboard |

## 4. Enrollment Status Page (ESP)
Show app and profile installation progress; block device use until **Microsoft 365 Apps, Company Portal and 7-Zip** are installed; timeout 60 min; allow reset on error.

## 5. Test
1. Reset the VM: *Settings › System › Recovery › Reset this PC* (or a clean checkpoint before OOBE)
2. OOBE shows "Welcome to NordLicht Handel GmbH" (company branding from project 04)
3. Sign in → ESP → desktop with all apps, BitLocker enabled, device named `NL-<serial>`

Troubleshooting: `mdmdiagnosticstool.exe -area Autopilot -cab C:\Temp\autopilot.cab`, and the Autopilot event log *Microsoft-Windows-ModernDeployment-Diagnostics-Provider*.

📸 `screenshots/autopilot.png`, `screenshots/esp.png`
