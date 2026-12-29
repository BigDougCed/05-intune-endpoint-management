<p align="center"><img src="assets/banner.svg" alt="Intune Endpoint Management" width="100%"></p>

<p align="center"><a href="https://github.com/BigDougCed/05-intune-endpoint-management/actions/workflows/ci.yml"><img src="https://github.com/BigDougCed/05-intune-endpoint-management/actions/workflows/ci.yml/badge.svg" alt="CI"></a> <img src="https://img.shields.io/badge/Intune-0078D4?style=flat-square&logo=microsoft&logoColor=white" alt="Intune"> <img src="https://img.shields.io/badge/Autopilot-0078D4?style=flat-square&logo=windows11&logoColor=white" alt="Autopilot"> <img src="https://img.shields.io/badge/Windows_11-0078D4?style=flat-square&logo=windows11&logoColor=white" alt="Windows 11"> <img src="https://img.shields.io/badge/PowerShell-5391FE?style=flat-square&logo=powershell&logoColor=white" alt="PowerShell"></p>

> [!IMPORTANT]
> **Status: mostly built (December 2026).** Autopilot, Entra join, compliance, silent BitLocker with the key in Entra and Windows LAPS are working in my lab, with screenshots below. **Open:** the 7-Zip Win32 app (packaged, uploaded, the Intune Management Extension fixed, the install still fails; see [the lab case](docs/03-apps.md#lab-case-win32-app-stuck-at-waiting-for-install-status-2026-12-2829)), Company Portal and the compliance report.
> *DE: Großteils im Lab aufgebaut – offene Punkte siehe oben.*

> [!NOTE]
> **Kurzfassung (DE):** Verwaltung von Windows-11-Geräten mit **Microsoft Intune**: automatische Registrierung (Entra Join), Compliance-Richtlinien, Konfigurationsprofile (Settings Catalog), **BitLocker**, Windows-Update-Ringe, Softwareverteilung (Win32-App 7-Zip, Microsoft 365 Apps) und **Windows Autopilot**. Inklusive Compliance-Bericht per Microsoft Graph und Win32-Paket mit Install-/Uninstall-/Erkennungsskript.

Uses the tenant from [project 04](https://github.com/BigDougCed/04-m365-entra-id) and a Windows 11 VM from [project 01](https://github.com/BigDougCed/01-homelab-build) (Hyper-V with a virtual TPM).

## Scenario
Northwind's new laptops should be **ready for work straight out of the box**: the user signs in with their company account, and Intune installs apps, encrypts the disk, applies security settings and reports whether the device is compliant. Conditional Access (CA005 in project 04) only lets compliant devices open company data.

## What's configured
| Area | Configuration | Guide |
|---|---|---|
| Enrollment | Automatic MDM enrollment for `GG_AllStaff`, Entra join, enrollment restrictions (Windows only, no personal devices) | [docs/01-enrollment.md](docs/01-enrollment.md) |
| Compliance | `WIN-Compliance-Baseline`: BitLocker, Secure Boot, Defender on, firewall, min. OS build, password; mark non-compliant after 1 day, e-mail the user | [docs/02-compliance-config.md](docs/02-compliance-config.md) |
| Configuration | Settings Catalog: screen lock 10 min, Edge homepage, OneDrive Known Folder Move, block USB storage, Windows LAPS | [docs/02-compliance-config.md](docs/02-compliance-config.md) |
| Encryption | Endpoint security › Disk encryption: BitLocker silent, recovery key escrowed to Entra ID | [docs/02-compliance-config.md](docs/02-compliance-config.md) |
| Updates | Update rings: `Ring0-IT` (0 days deferral), `Ring1-Pilot` (3 days), `Ring2-Broad` (7 days) | [docs/02-compliance-config.md](docs/02-compliance-config.md) |
| Apps | Microsoft 365 Apps (required), Company Portal, **7-Zip as Win32 app** (required), Adobe Reader from Store (available) | [docs/03-apps.md](docs/03-apps.md) |
| Autopilot | Hardware hash upload, deployment profile "Northwind-UserDriven", Enrollment Status Page | [docs/04-autopilot.md](docs/04-autopilot.md) |

## Code in this repo
| Path | Purpose |
|---|---|
| [`apps/7-Zip/`](apps/7-Zip/) | Win32 app package: `Install.ps1`, `Uninstall.ps1`, `Detect.ps1` + packaging notes |
| [`remediations/`](remediations/) | Detection/remediation pair: makes sure the time zone is *W. Europe Standard Time* |
| [`scripts/Get-IntuneComplianceReport.ps1`](scripts/Get-IntuneComplianceReport.ps1) | Graph report: non-compliant, not encrypted, not synced for 7+ days, exported to CSV |
| [`scripts/Get-AutopilotHash.ps1`](scripts/Get-AutopilotHash.ps1) | Collects the Autopilot hardware hash on a device |

## Lab evidence
- [x] Automatic enrollment: MDM user scope **All**, WIP **None** (WIP is retired) → [screenshot](screenshots/auto-enrollment.png)
- [x] New VM `NW-WS-002` (vTPM, Secure Boot) registered in Autopilot from OOBE with `Get-WindowsAutopilotInfo -Online -GroupTag NW-Std` → [screenshot](screenshots/autopilot-import.png) · [details](docs/04-autopilot.md#1-register-the-device-hardware-hash)
- [x] Autopilot run: Anna signs in at OOBE → Entra joined, enrolled, Windows Hello PIN, desktop. `NW-81021` in Intune as **corporate** device with Anna as primary user → [Intune](screenshots/device-enrolled.png) · [desktop](screenshots/autopilot-desktop.png). Error **8018000a** on the first attempt (admin sign-in in OOBE had already enrolled the VM) found and fixed → [details](docs/04-autopilot.md#lab-run-2026-12-2223)
- [x] `NW-81021` **compliant**: all 8 settings of `WIN-Compliance-Baseline` green, including encryption once BitLocker was on → [screenshot](screenshots/device-compliant.png)
- [x] Compliance: default for devices **without** a policy changed from *Compliant* to **Not compliant**; `WIN-Compliance-Baseline` (Secure Boot, min. OS 10.0.26100, encryption, firewall, antivirus, antispyware, Defender + real-time protection; mark non-compliant immediately in the lab, 1 day in production; all users) → [settings](screenshots/compliance-policy.png) · [actions & assignment](screenshots/compliance-policy-2.png)
- [x] `WIN-BitLocker-Silent` (Endpoint security › Disk encryption): device encryption required, no warning/pop-up, **standard users allowed**, recovery password rotation for Entra-joined devices, OS drive recovery: store in AD DS/Entra and **don't encrypt until the key is stored**; all devices → [assignment](screenshots/bitlocker-policy.png) · [settings](screenshots/bitlocker-policy-2.png) · [recovery settings](screenshots/bitlocker-policy-3.png)
- [x] **C: BitLocker on**, silently, without admin rights or a prompt for Anna (*"some settings are managed by your system administrator"*). First stuck at *waiting for activation*: event 853, the Windows ISO was still in the virtual DVD drive → ejected, restarted → [screenshot](screenshots/bitlocker-on.png) · [event 853](screenshots/bitlocker-error-853.png)
- [x] BitLocker recovery key escrowed to Entra (key ID, OS drive, saved 26.12.2026 17:13; the key itself not shown) → [screenshot](screenshots/bitlocker-key.png)
- [x] Windows LAPS (`WIN-CFG-LAPS`): Entra LAPS enabled, backup to Entra only, 30 days, managed account `nw-lapsadmin` (the built-in Administrator is disabled on Autopilot devices), 14 characters, reset + log off 24 h after use. First rotation 28.12.2026, next 27.01.2027; password not revealed → [screenshot](screenshots/laps.png)
- [ ] 7-Zip app: install status "Installed" → `screenshots/win32-app.png`
- [ ] Company Portal on the client → `screenshots/company-portal.png`
- [x] Dynamic device group `DG_Autopilot_NW-Std` (group tag rule) and deployment profile `Northwind_UserDriven` (user-driven, Entra joined, standard user, name `NW-%RAND:5%`): profile status **Zugewiesen** → [devices](screenshots/autopilot.png) · [profile](screenshots/autopilot-profile.png) · [group](screenshots/autopilot-group.png)
- [ ] Output of `Get-IntuneComplianceReport.ps1` → `screenshots/compliance-report.png`

## Help desk scenarios practised
| Ticket | Steps |
|---|---|
| "My laptop says it's not compliant, I can't open Outlook" | Intune › device › *Device compliance* → which setting fails? Often: BitLocker not finished or pending reboot → Company Portal › *Check status* / Settings › Accounts › Access work or school › *Sync* |
| "App didn't install" | Device › *Managed apps* → error code; on the client: `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\IntuneManagementExtension.log` |
| "BitLocker recovery screen after BIOS update" | Verify identity → Intune/Entra device › *Recovery keys* → read the 48-digit key (shown key ID must match) |
| "Laptop stolen" | Intune › device › **Wipe**, revoke user sessions (project 04), document the incident |
| Lost local admin password | Windows LAPS: Intune › device › *Local admin password* |

## Skills shown
Microsoft Intune · Entra join · compliance & configuration profiles · Settings Catalog · BitLocker · Windows LAPS · update rings · Win32 app packaging (IntuneWinAppUtil) · Windows Autopilot · Remediations · Microsoft Graph PowerShell

---

<p align="center"><sub><a href="https://github.com/BigDougCed/04-m365-entra-id">04 M365 &amp; Entra ID</a> &nbsp;·&nbsp; <a href="https://github.com/BigDougCed">Portfolio</a> &nbsp;·&nbsp; <a href="https://github.com/BigDougCed/06-helpdesk-ticketing-zammad">06 Help desk ticketing</a></sub></p>
