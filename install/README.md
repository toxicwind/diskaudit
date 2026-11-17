# Install

Fully **headless** Windows 11 install + post-install automation. Boot the USB,
walk away — Windows installs itself, then runs the post-install on first boot.

## The three pieces

| File | Where it goes | What it does |
|------|---------------|--------------|
| `autounattend.xml` | **USB root** (`G:\`) | Automates the entire Windows Setup: partitions the 980 PRO, installs Windows 11 Pro, creates local account `Snacky`, no MS account / BitLocker / telemetry |
| `firstboot.cmd` | `G:\sources\$OEM$\$1\setup\` | Self-elevates, runs `post-install.ps1` on first logon |
| `post-install.ps1` | `G:\sources\$OEM$\$1\setup\` | Drivers, tools, restore, omp configs, audio |

## Setup (one-time, on the USB)

```
G:\
├── autounattend.xml              ← copy here
└── sources\
    └── $OEM$\
        └── $1\
            └── setup\
                ├── firstboot.cmd      ← copy here
                └── post-install.ps1   ← copy here
```

`$OEM$\$1\` contents get copied to `C:\` during install, so
`C:\setup\firstboot.cmd` exists on first boot.

## The flow (zero clicks)

1. **Boot the USB** (F11/F12) → Windows Setup reads `autounattend.xml`
2. Setup partitions the **980 PRO** (Disk 0), installs **Windows 11 Pro**
3. Creates local account **Snacky** (password `Snacky2026!`), no MS account
4. First logon → `C:\setup\firstboot.cmd` runs automatically (elevated)
5. `post-install.ps1` runs: UAC off, telemetry off, all 8 ASUS drivers via
   `pnputil`, NVIDIA 610.88, Firefox/HWiNFO/ASIO4ALL, restores Firefox
   profile/SSH/saves/omp configs from `R:\QuickBackup`, sets High-Performance
   power plan
6. Log written to `C:\setup\firstboot.log`

## What's still manual (can't be automated)

- Point Steam/WoW/Ableton at their I:/J: libraries (Steam Settings > Storage)
- Ableton: ASIO driver + 128 buffer + theme
- Activate Windows (MAS)
- Verify audio has no crackling

## Notes

- **Old C: (960 EVO) is preserved** — autounattend only touches Disk 0 (the
  980 PRO). Nothing wipes the old C:.
- **D: is degrading** (400 reallocated + 53 pending) — never stage data there.
- The USB is slow (~1.6-3.1 MB/s) — drivers are small, but don't stage big
  data on it; use `R:\QuickBackup` instead.
- `post-install.ps1` auto-detects the USB drive (removable drive with a
  `Drivers` folder), so it works even if the USB letter changes after install.