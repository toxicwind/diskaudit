# Emergent Windows Tools (Nov 2026)

Curated set of **emergent** GitHub repos — recently-pushed, low/zero stars,
high activity — that make a fresh Windows install snappy. Found via GitHub
search (pushed > 2026-11-08, stars 0–5, real code). Cloned to
`C:\Users\Snacky\AppData\Local\Temp\emergent\`.

## Install automation (our headless install, leveled up)

| Repo | Lang | What | Why it matters |
|------|------|------|----------------|
| [`3th1nk/mammoth`](https://github.com/3th1nk/mammoth) | Go | Self-contained bare-metal provisioning engine: declarative install specs, kickstart/autoinstall/preseed + Windows unattend, wimboot-PXE & agent apply-image, BMC virtual media, in-band inventory. Single Go binary. | The industrial-grade version of our autounattend — PXE + BMC |
| [`claytona-nait/Build-UnattendedWindows11ISO`](https://github.com/claytona-nait/Build-UnattendedWindows11ISO) | PowerShell | Builds a bootable fully-unattended Windows 11 ISO from an extracted install folder + autounattend.xml (oscdimg) | Cross-check our manual autounattend approach |
| [`Hemal1k/HeMimizer`](https://github.com/Hemal1k/HeMimizer) | Rust | Gets a fresh Windows ready: drivers, programs via winget, settings from old PC, debloat — after a short wizard | Our post-install.ps1 as a polished Rust app |
| [`minimalhandle/Freshkit`](https://github.com/minimalhandle/Freshkit) | C# | Portable single-EXE Windows 11 setup: bulk-install apps (Chocolatey/winget/Store/GitHub), drivers, tweaks, settings backup | Same niche as HeMimizer |

## Audio (Ableton / routing)

| Repo | Lang | What | Why it matters |
|------|------|------|----------------|
| [`fer-RR/ruse`](https://github.com/fer-RR/ruse) | C# | Windows audio router: per-app capture, VST3 effects, ASIO, virtual cables, timeline recording, network audio | **Modern replacement for the broken VB-Cable setup** |
| [`cavi-ai/ableton-mcp`](https://github.com/cavi-ai/ableton-mcp) | JS | AI production assistant for Ableton Live: develop ideas, edit MIDI, record | AI in the DAW |
| [`legsmechanical/dbxhost`](https://github.com/legsmechanical/dbxhost) | JS | dAVEBOx — standalone 8-track MIDI sequencer + live environment for Ableton | MIDI sequencing |

## Fan control / thermals (our heat fix)

| Repo | Lang | What | Why it matters |
|------|------|------|----------------|
| [`aaronparayil/RaptorSense`](https://github.com/aaronparayil/RaptorSense) | C# | Free open-source fan control alternative to PredatorSense/NitroSense | Open fan control — no vendor bloat |

## Windows utilities (snappy desktop)

| Repo | Lang | What |
|------|------|------|
| [`sachahjkl/gui_toolkit`](https://github.com/sachahjkl/gui_toolkit) | Odin | Fast native immediate-mode GUI toolkit |
| [`maliquem/Prisma`](https://github.com/maliquem/Prisma) | Rust | All-in-one Windows 11 utility: Task Manager replacement, pure Rust |
| [`siddarth1872004/PowerKit`](https://github.com/siddarth1872004/PowerKit) | Rust | Power-user utilities: window zones, launcher, key remapping |
| [`JeromeX/Win11-Control-Center-Pro`](https://github.com/JeromeX/Win11-Control-Center-Pro) | — | Modern Win11 app management + privacy controls |
| [`Crster/codale`](https://github.com/Crster/codale) | C# | Native Windows GUI workbench for Claude Code |
| [`akaiserg/devknife`](https://github.com/akaiserg/devknife) | Go | 46 dev tools in one native desktop Go binary |
| [`r2cuerdame/WSLPad`](https://github.com/r2cuerdame/WSLPad) | TS | WSL GUI dashboard + troubleshooting for Windows |
| [`Xenonesis/memclean`](https://github.com/Xenonesis/memclean) | — | Memory optimization daemon |
| [`martinambrus/clipmonger`](https://github.com/martinambrus/clipmonger) | Rust | Clipboard history manager (Win/macOS/Linux) |
| [`yzzxzinbin/DiskAudit`](https://github.com/yzzxzinbin/DiskAudit) | Python | Read-only disk space analyzer with per-directory drill-down |

## Cutting-edge agents (maximal velocity — 100+ commits in 17 days)

These are the repos where agents are **actually working**, not just frameworks.
All pushed daily, all real code.

| Repo | Stars | Lang | What | Velocity |
|------|-------|------|------|----------|
| [`casonadams/rho`](https://github.com/casonadams/rho) | 8 | Rust | Fast, clean, local, private coding agent CLI. Zero telemetry, subagents, workflows, MCP. | 68 commits/17d |
| [`bigduu/Bamboo-agent`](https://github.com/bigduu/Bamboo-agent) | 24 | Rust | Local-first Rust agent harness with sessions, tools, MCP. | 100/17d |
| [`repoachhq/repoach`](https://github.com/repoachhq/repoach) | 1 | Python | **Evidence-first merge gate**: 4 reviewers + adversarial refuter, refuses unproven LGTM. Builds itself (65 PRs by its own bot). | 27/17d |
| [`Cotal-AI/Cotal`](https://github.com/Cotal-AI/Cotal) | 395 | TS | **Open pub/sub standard for AI agents** — connect Claude Code/OpenCode/Codex/Hermes across machines. NATS + JetStream. | 100/17d |
| [`NeoPanic/Ant3`](https://github.com/NeoPanic/Ant3) | 9 | Rust | Swarm intelligence for agents (stigmergy, ant-colony coordination). | 55/17d |
| [`kottlerg/seraph`](https://github.com/kottlerg/seraph) | 3 | Rust | Rust microkernel OS (x86-64 + RISC-V). | 100/17d |
| [`morluto/rea`](https://github.com/morluto/rea) | 464k | TS | Reverse-engineer anything with agents. | 100/17d |
| [`elizaOS/eliza`](https://github.com/elizaOS/eliza) | 19.8k | TS | Open-source agentic operating system. | 100/17d |

## How to use

All cloned to `C:\Users\Snacky\AppData\Local\Temp\emergent\`. For the fresh
install, the highest-value additions:

1. **`ruse`** — replace the broken VB-Cable audio routing (Ableton)
2. **`RaptorSense`** — open fan control (our heat fix, no vendor bloat)
3. **`Prisma` / `PowerKit`** — snappy Rust utilities for the desktop
4. **`HeMimizer` / `Freshkit`** — reference for the post-install wizard
5. **`mammoth`** — the next-level provisioning engine (future)

> Note: some "Download Utility" repos in the search results are likely
> malware/scam (fake driver downloaders). Only the verified repos above are
> included.