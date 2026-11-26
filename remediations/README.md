# Remediations (detection + fix scripts)

Intune › *Devices › Scripts and remediations › Remediations › Create*

| Setting | Value |
|---|---|
| Detection script | `Detect-TimeZone.ps1` |
| Remediation script | `Remediate-TimeZone.ps1` |
| Run as logged-on user | No (runs as SYSTEM) |
| Run in 64-bit PowerShell | Yes |
| Schedule | Daily |
| Assignment | `DYN_Autopilot_Devices` |

Results: *Device status* shows "Without issues", "Issue fixed" or "Issue recurred".

> Remediations need Windows Enterprise E3/E5 (or equivalent) licensing. Check whether your trial tenant includes it. If not, deploy the same fix as a one-off *platform script*.
