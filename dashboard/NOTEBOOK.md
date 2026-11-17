# Disk Audit — Live State

## 🔄 CREATING BOOTABLE USB (in progress)

**Rufus writing Windows 11 Pro 26H2 ISO to G: (USB 115GB)** — ~21% done, USB 3.0 write speed (~1.6-3.1 MB/s), ETA ~7 min.

**Rufus options set (clean headless install):**
- ✅ Remove 4GB/SecureBoot/TPM requirement
- ✅ Remove MS account requirement
- ✅ Create local account (Snacky)
- ✅ Disable data collection
- ✅ Disable BitLocker

**ISO:** `I:\en-us_windows_11_consumer_editions_version_26h2_x64_dvd_af326c9d.iso` (8.43 GB)

## ✅ F: COMPLETELY CLEAR — ready for Windows install
- F: (980 PRO) = 931G free, only system folders remain
- All data moved/backed up

## Videos moved (all safe)
| Data | Destination | Size |
|------|------------|------|
| camera dump | E:\Videos\camera dump | 178 GB |
| camera dump | R:\Videos\camera dump | 197.4 GB |
| camera dump | I:\Videos\camera dump | 278.9 GB |
| loose files | R:\Videos\loose | 54.7 GB |
| loose files | J:\Videos\2022 | ~98 GB |

## Backups
- Save games → R:\QuickBackup\saves
- MIDI SPA projects → GitHub (toxicwind/midi-arrangement-spa)
- Firefox/SSH/dev → R:\QuickBackup

## Drive mapping (install target)
- **980 PRO (F:) → new C:** (Windows 11 Pro)
- 960 EVO (C:) → data drive
- I:/J: NVMe keep data, E:/R: keep data, D: degrading untouched

## NEXT (A7 - reinstall)
1. ✅ Bootable USB being created (Rufus → G:)
2. Boot from USB (F11/F12), install Windows 11 Pro to 980 PRO (F:)
3. Old C: (960 EVO) preserved as data drive
4. Restore Firefox/SSH/saves from R:\QuickBackup
5. Point Steam/WoW/Ableton at I:/J: libraries
6. Activate with MAS