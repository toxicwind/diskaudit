# diskaudit

Disk audit + migration toolkit for a Windows clean-install. Tracks the full
drive-by-drive migration (which folders moved where, what's backed up, the
drive layout plan) and provides the tooling to move folders safely with
robocopy + NTFS junctions.

Built for the 2026-11 Windows 11 reinstall on the sovereign machine
(ASUS PRIME Z690-A + RTX 5090). See the sibling repo
[`win11-clean-install-prep`](https://github.com/toxicwind/win11-clean-install-prep)
for the driver staging.

## Layout

```
diskaudit/
├── README.md
├── dashboard/     ← the live web UI (hot-reload, serves on :8788)
├── scripts/       ← migration + server tooling
└── logs/          ← robocopy / rclone / move audit logs
```

## Dashboard (`dashboard/`)

A self-updating hot-reload web UI that shows the disk state, migration
progress, and the plan. Run it with:

```bash
python scripts/_server.py
# serves http://127.0.0.1:8788/
```

| File | What |
|------|------|
| `index.html` | Main disk-state view (verdict · mess · drives · plan) |
| `plan.html` | The full migration plan |
| `live.html` | Live view |
| `app.js` / `style.css` | Frontend |
| `health.json` / `status.json` / `todo.json` | Live data (re-render without reload) |
| `meta.json` | Build bump → triggers reload |
| `smart.txt` | SMART health dump (7 drives) |
| `bench.html` / `bench.json` | Benchmark view |
| `NOTEBOOK.md` | Live state notes (what's done, what's next) |
| `index_v1/v2/v3_backup.html` | Prior versions of the main view |

## Scripts (`scripts/`)

| File | What |
|------|------|
| `move.py` | **The folder relocator** — robocopy + junction logic. Hard-excludes system-critical paths, classifies risk, supports dry-run. |
| `fr.py` | Folder relocator variant |
| `monitor_move.py` | Monitors in-progress moves |
| `test_move.ps1` / `test_move_dry_run.py` | Dry-run tests |
| `_server.py` | The dashboard hot-reload server |

## Logs (`logs/`)

Robocopy / rclone / move audit logs from the migration:

- `robocopy_transfer.log` — the big transfer log (10 MB)
- `move_audit.log` — audit of move runs (scan-only, 18 runs, no moves executed)
- `fc_*.log` — file-copy logs per destination drive (i, g, r, loose2022)
- `copy_dump_*.log` / `move_dump_*.log` — dump copy/move logs per drive
- `missing_files.txt` — files that didn't transfer
- `move_pid.txt` — PID of the last move process

## The migration (2026-11)

**Drive layout (install target):**
- **980 PRO (F:) → new C:** — Windows 11 Pro (fresh install)
- 960 EVO (C:) → data drive (AI models, music, projects)
- I:/J: NVMe keep data, E:/R: keep data, **D: untouched (degrading — 400 reallocated + 53 pending sectors)**

**Videos moved off F: (before it became C:):**
| Data | Destination | Size |
|------|------------|------|
| camera dump | E:\Videos\camera dump | 178 GB |
| camera dump | R:\Videos\camera dump | 197.4 GB |
| camera dump | I:\Videos\camera dump | 278.9 GB |
| loose files | R:\Videos\loose | 54.7 GB |
| loose files | J:\Videos\2022 | ~98 GB |

**Backups:**
- Save games → `R:\QuickBackup\saves`
- MIDI SPA projects → GitHub (`toxicwind/midi-arrangement-spa`)
- Firefox / SSH / dev → `R:\QuickBackup`

## License

MIT

## The heat problem (why the old install ran hot)

The old install ran **hot constantly** — not a hardware fault. Three fan-control
stacks fought each other for the fans:

| App | CPU time (old install) | Role |
|-----|------------------------|------|
| **iCUE** (Corsair) | 45,939s | Fan/RGB control — huge CPU hog |
| **GPU Tweak III** (ASUS) | 8,397s | GPU fan curve |
| **Armoury Crate** (ASUS) | 5+ processes | Motherboard fan control |

They conflict over fan curves → fans don't ramp properly → heat. The fix
(automated in `install/post-install.ps1` phase 5b): install **one** fan-control
stack (iCUE for the HS80 headset + Armoury Crate for board fans), skip GPU
Tweak III, and set curves in Armoury Crate Q-Fan.

## The audio hardware problem (why he's not using his gear)

The old install had a **studio's worth of hardware showing as phantom devices**:

| Hardware | Status (old install) |
|----------|----------------------|
| Arturia MiniLab 3 (MIDI controller) | ⚠️ CM_PROB_PHANTOM — not working |
| AudioFuse / MiniFuse ASIO drivers | Registered but interfaces not connected |
| Ableton Push / Move ASIO | Registered but no hardware |
| Pioneer DDJ-FLX10 / DDJ-SB2 ASIO | Registered but no hardware |
| VB-Audio Virtual Cable ×3 | 2 broken (error 10) |

**Result:** in Ableton he was stuck on onboard Realtek + broken virtual cables,
**not actually using his hardware**. The fix (automated in
`install/post-install.ps1` phase 5a): remove phantom devices, reinstall Arturia
drivers, use the interface's ASIO driver instead of virtual cables.

## Related repos

- [**win11-clean-install-prep**](https://github.com/toxicwind/win11-clean-install-prep)
  — the driver staging + NVIDIA 610.88 decision for this reinstall.
- [**omp-windows**](https://github.com/toxicwind/omp-windows) — the omp configs
  restored by `install/post-install.ps1`.
- [**omp-model-benchmarks**](https://github.com/toxicwind/omp-model-benchmarks)
  — the model catalog/benchmark data gathered during this prep.