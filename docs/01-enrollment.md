# 1 – Enrollment

## Automatic enrollment
Intune admin center › *Devices › Enrollment › Windows › Automatic Enrollment* (in older tenants: Entra › Mobility (MDM and WIP) › Microsoft Intune)
- MDM user scope: **Some** → `GG_AllStaff` (start with a pilot group in production)
- MAM user scope: None

## Enrollment restrictions
*Devices › Enrollment › Device platform restriction*
| Platform | Allowed | Personally owned |
|---|---|---|
| Windows | ✅ | Blocked |
| iOS / Android | ✅ (for company phones) | Blocked |
| macOS | ❌ | – |

*Device limit restriction*: 5 devices per user.

## Enrol the lab VM
The VM must **not** be joined to the on-prem lab domain for this test, so use a separate VM `NW-WS-003` or reset NW-WS-002.
1. Windows 11 setup (OOBE) → *Set up for work or school* → sign in as `anna.schmidt@northwindlabcka.onmicrosoft.com`
2. Or on an existing local account: *Settings › Accounts › Access work or school › Connect › Join this device to Microsoft Entra ID*
3. Check: `dsregcmd /status` → `AzureAdJoined : YES`, and the MDM URL is set
4. Intune admin center › *Devices › Windows*: the device appears within a few minutes

## Hybrid option (lab domain)
Domain-joined NW-WS-001 can be enrolled with a GPO: *Computer › Admin Templates › Windows Components › MDM › Enable automatic MDM enrollment using default Azure AD credentials* (requires Entra Connect with hybrid join, an optional extension of project 04).

📸 `screenshots/auto-enrollment.png`, `screenshots/dsregcmd.png`
