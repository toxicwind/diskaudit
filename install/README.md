# Install

Headless post-install automation for the fresh Windows 11 install.

## post-install.ps1

Run as Administrator on the fresh install (980 PRO = new C:). Automates:

1. **Preflight** — verifies USB drivers + R:\QuickBackup exist, aborts if
   videos are still on the target drive
2. **Drivers** — extracts + installs all 8 ASUS drivers from the USB, then
   NVIDIA 610.88 (clean install)
3. **Tools** — Firefox, HWiNFO, ASIO4ALL (winget)
4. **Restore** — Firefox profile, SSH keys, saves from R:\QuickBackup
5. **Libraries** — detects Steam/WoW/Ableton on I:/J:
6. **Audio** — high-performance power plan, notes for Ableton ASIO
7. **Verify** — reports what's done + what needs a human

```powershell
powershell -ExecutionPolicy Bypass -File post-install.ps1
```

## Driver install order (manual reference)

1. LAN (network for updates)
2. Chipset
3. ME (Management Engine)
4. Audio (Realtek S1220A — Ableton-critical)
5. NVIDIA 610.88 (clean install)
6. SerialIO, GNA, DTT, RST

## Notes

- Old C: (960 EVO) is **preserved** as a data drive — nothing here touches it.
- D: is degrading (400 reallocated + 53 pending) — never stage data there.
- The USB is slow (~1.6-3.1 MB/s) — drivers are small, but don't stage big
  data on it; use R:\QuickBackup instead.