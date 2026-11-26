# 7-Zip as Intune Win32 app

| File | Role |
|---|---|
| `Install.ps1` | Silent MSI install, log in `C:\ProgramData\NordLicht\Logs`, returns msiexec exit code |
| `Uninstall.ps1` | Finds the 7-Zip MSI product code in the registry and removes it (version-independent) |
| `Detect.ps1` | Custom detection: `7z.exe` exists and version ≥ minimum, writes to STDOUT |
| `source/` | Put `7z-x64.msi` here before packaging (not committed: see `.gitignore`) |

Package and upload: see [docs/03-apps.md](../../docs/03-apps.md).

Test locally before uploading (as admin, ideally as SYSTEM with `psexec -s`):
```powershell
Copy-Item .\source\7z-x64.msi .\
.\Install.ps1;  $LASTEXITCODE      # 0
.\Detect.ps1                        # "7-Zip 24.x detected"
.\Uninstall.ps1; $LASTEXITCODE     # 0
.\Detect.ps1                        # (no output)
```
