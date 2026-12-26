# 2 – Compliance, configuration, BitLocker, updates

## Compliance policy `WIN-Compliance-Baseline`
*Devices › Compliance › Create policy › Windows 10 and later*. Assigned to `GG_AllStaff` (users).

| Category | Setting | Value |
|---|---|---|
| Device Health | Require BitLocker | Require |
| | Require Secure Boot | Require |
| | Require code integrity | Require |
| Device Properties | Minimum OS version | e.g. `10.0.26100` (Windows 11 24H2); raise it after each feature update |
| System Security | Require a password to unlock | Require, min. 8 characters / PIN for Windows Hello |
| | Firewall | Require |
| | Microsoft Defender Antimalware / real-time protection | Require |
| | Defender security intelligence up to date | Require |
| Actions for noncompliance | Mark device noncompliant | after **1 day** (grace period) |
| | Send e-mail to end user | immediately, German template |

Tenant setting: *Compliance settings › Mark devices with no compliance policy assigned as* → **Not compliant**.

## Configuration profiles (Settings Catalog)
| Profile | Settings |
|---|---|
| `WIN-CFG-Security` | Device Lock › Max inactivity time 10 min · Removable storage: deny write for non-IT · Disable "Store" consumer features |
| `WIN-CFG-Edge` | Homepage + startup page `https://intranet.northwind.internal`, password manager off |
| `WIN-CFG-OneDrive` | Silently sign in, **Known Folder Move** (Desktop, Documents, Pictures) with tenant ID, Files On-Demand |
| `WIN-CFG-LAPS` | *Endpoint security › Account protection › Windows LAPS*: backup to Entra ID, 14 characters, rotate every 30 days |

Same idea as the on-prem GPOs in [project 02](https://github.com/BigDougCed/02-active-directory-gpo), but for cloud-managed devices.

## BitLocker
*Endpoint security › Disk encryption › BitLocker*
- Hide prompt about third-party encryption: Yes · Allow standard users to enable encryption during Autopilot: Yes
- OS drive: XTS-AES 256, **silent** encryption with TPM, recovery key **backed up to Entra ID** before encryption starts
- Check on the client: `manage-bde -status C:` and `Get-BitLockerVolume`

## Windows Update rings
| Ring | Members | Quality deferral | Feature deferral | Deadline |
|---|---|---|---|---|
| `Ring0-IT` | IT devices | 0 days | 0 days | 2 days |
| `Ring1-Pilot` | 1–2 users per department | 3 days | 30 days | 3 days |
| `Ring2-Broad` | Everyone else | 7 days | 90 days | 5 days |

Active hours 07:00–18:00, automatic restart outside active hours. A **feature update policy** pins the Windows 11 version so devices don't upgrade before IT has tested it.

📸 `screenshots/compliance-policy.png`, `screenshots/settings-catalog.png`, `screenshots/bitlocker-key.png`, `screenshots/update-rings.png`

## Lab notes (2026-12-23)
- The freshly enrolled device showed **Konform** before any policy existed: the tenant default *"Mark devices with no compliance policy assigned as: Compliant"*. Changed to **Not compliant**, otherwise a Conditional Access rule "require compliant device" lets unmanaged-policy devices through.
- No password rule in the compliance policy: users sign in with a **Windows Hello for Business** PIN, and a password requirement would conflict with it.
- *Encryption of data storage on device* used instead of the health-attestation *BitLocker* check: it reads the encryption state directly and is more reliable in a Hyper-V VM.
- Lab grace period **0 days** (immediately non-compliant) to see the effect; production: 1 day plus an e-mail to the user.
- BitLocker policy `WIN-BitLocker-Silent`: *Allow warning for other disk encryption = Disabled* and *Allow standard user encryption = Enabled* are both needed for **silent** encryption when the user is not a local admin (Autopilot profile: standard user). *Do not enable BitLocker until recovery information is stored* = True: no encrypted device without a key in Entra. The portal shows the OS-drive recovery sub-settings under the *Removable Data Drives* heading: a display quirk, they belong to *Choose how BitLocker-protected operating system drives can be recovered*.
- **BitLocker stuck at "waiting for activation"** although the policy showed *Erfolgreich*: event log *BitLocker-API › Management*, **event 853**: *"Failed to enable Silent Encryption … detected bootable media (CD or DVD) in the computer"* → [screenshot](../screenshots/bitlocker-error-853.png). The Windows ISO was still attached to the VM's DVD drive after setup. Fix: eject the ISO (`Set-VMDvdDrive -VMName NW-WS-002 -Path $null`), restart, sync. Real-world equivalent: a USB installer stick or DVD left in a new laptop. Lesson: "policy succeeded" in Intune only means the setting arrived; the device's own event log says why it didn't act on it.
