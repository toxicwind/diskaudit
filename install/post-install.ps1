# post-install.ps1 — headless Windows 11 post-install for the sovereign machine
# Run as Administrator on the FRESH install (980 PRO = new C:).
# Old C: (960 EVO) is preserved as a data drive — nothing here touches it.
#
# Usage:  powershell -ExecutionPolicy Bypass -File post-install.ps1
#
# Phases:
#   0. Preflight — verify drives, warn if videos still on F:
#   1. Drivers   — LAN, Chipset, ME, Audio, NVIDIA (from the USB)
#   2. Tools     — Firefox, HWiNFO, DDU, ASIO4ALL
#   3. Restore   — Firefox profile, SSH, saves from R:\QuickBackup
#   4. Libraries — point Steam/WoW/Ableton at I:/J:
#   5. Audio     — ASIO4ALL + Ableton max-settings
#   6. Verify    — report what's done / what needs a human

param(
    [string]$UsbDrive = "G:",          # bootable USB with drivers
    [string]$BackupDrive = "R:",       # QuickBackup location
    [string]$OldCDrive = "D:"          # old C: (960 EVO) after reinstall — VERIFY
)

$ErrorActionPreference = "Stop"
$log = "$env:TEMP\post-install.log"
function Log($m) { $ts = Get-Date -Format "HH:mm:ss"; Write-Host "[$ts] $m"; Add-Content $log "[$ts] $m" }
function Step($n, $m) { Log "─── Phase $n: $m ───" }

# ── 0. PREFLIGHT ─────────────────────────────────────────────────────────
Step 0 "Preflight"
Log "USB: $UsbDrive  Backup: $BackupDrive  Old-C: $OldCDrive"
if (-not (Test-Path "$UsbDrive\Drivers")) { Log "WARN: no Drivers folder on $UsbDrive" }
if (-not (Test-Path "$BackupDrive\QuickBackup")) { Log "WARN: no QuickBackup on $BackupDrive" }
if (Test-Path "$UsbDrive\pics and videos") { Log "ERROR: videos still on $UsbDrive — aborting"; exit 1 }
Log "Preflight OK"

# ── 1. DRIVERS ───────────────────────────────────────────────────────────
Step 1 "Drivers"
$drv = "$UsbDrive\Drivers"
$order = @(
    @{ n="LAN";      p="$drv\ASUS\DRV_LAN_Intel_I226_UWD_TP_W10_64_V11443_20240710R.zip" },
    @{ n="Chipset";  p="$drv\ASUS\DRV_Chipset_Intel_RPL_TP_W11_64_V101205328842_20260701R.zip" },
    @{ n="ME";       p="$drv\ASUS\DRV_MEI_Intel_Cons_RPL_TP_W11_64_V2603940_20260701R.zip" },
    @{ n="Audio";    p="$drv\ASUS\DRV_Audio_RTK_UWD_DTSXU_TP_W11_64_V6092441_20211027R.zip" },
    @{ n="SerialIO"; p="$drv\ASUS\DRV_SerialIO_Intel_RPL_TP_W11_64_V30100241730_20240806R.zip" },
    @{ n="GNA";      p="$drv\ASUS\DRV_GNA_Intel_RPL_TP_W11_64_V3501578_20240806R.zip" },
    @{ n="DTT";      p="$drv\ASUS\DRV_DTT_Intel_RPL_TP_W11_64_V101140542038_20240319R.zip" },
    @{ n="RST";      p="$drv\ASUS\DRV_RST_Intel_ARL_TP_W11_64_V20211016_20241204R.zip" }
)
foreach ($d in $order) {
    if (Test-Path $d.p) {
        Log "Extracting $($d.n): $($d.p)"
        $dest = "$env:TEMP\drv_$($d.n)"
        Expand-Archive -Path $d.p -DestinationPath $dest -Force
        # find setup.exe / .inf and run silently
        $setup = Get-ChildItem $dest -Recurse -Include *.exe,*.inf -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "setup|install" } | Select-Object -First 1
        if ($setup) { Log "  Running $($setup.FullName)"; Start-Process $setup.FullName -ArgumentList "/S" -Wait -NoNewWindow }
        else { Log "  No setup found — manual install needed for $($d.n)" }
    } else { Log "SKIP $($d.n): not found" }
}

# NVIDIA 610.88 (RTX 5090) — clean install
$nv = "$drv\NVIDIA\610.88-desktop-win10-win11-64bit-international-dch-whql.exe"
if (Test-Path $nv) {
    Log "Installing NVIDIA 610.88 (clean)..."
    Start-Process $nv -ArgumentList "-s -noreboot" -Wait -NoNewWindow
} else { Log "SKIP NVIDIA: not found" }

# ── 2. TOOLS ─────────────────────────────────────────────────────────────
Step 2 "Tools"
$tools = @(
    @{ n="Firefox"; p="$BackupDrive\QuickBackup\Firefox.exe" },
    @{ n="HWiNFO";  p="$BackupDrive\QuickBackup\HWiNFO 8.48.5990 (x64).exe" }
)
foreach ($t in $tools) {
    if (Test-Path $t.p) { Log "Installing $($t.n)..."; Start-Process $t.p -ArgumentList "/S" -Wait -NoNewWindow }
    else { Log "SKIP $($t.n): not found" }
}

# ASIO4ALL (low-latency audio for Ableton)
Log "Installing ASIO4ALL via winget..."
winget install --id MichaelTippach.ASIO4ALL --accept-source-agreements --accept-package-agreements --silent

# ── 3. RESTORE ───────────────────────────────────────────────────────────
Step 3 "Restore from $BackupDrive\QuickBackup"
$qb = "$BackupDrive\QuickBackup"
# Firefox profile
if (Test-Path "$qb\firefox") {
    Log "Restoring Firefox profile..."
    $ff = "$env:APPDATA\Mozilla\Firefox\Profiles"
    New-Item -ItemType Directory -Force -Path $ff | Out-Null
    Copy-Item "$qb\firefox\*" $ff -Recurse -Force
} else { Log "SKIP Firefox profile: not found" }
# SSH keys
if (Test-Path "$qb\.ssh") { Log "Restoring SSH..."; Copy-Item "$qb\.ssh" "$env:USERPROFILE\.ssh" -Recurse -Force }
else { Log "SKIP SSH: not found" }
# Saves
if (Test-Path "$qb\saves") { Log "Restoring saves..."; Copy-Item "$qb\saves" "$env:USERPROFILE\Documents" -Recurse -Force }
else { Log "SKIP saves: not found" }
# omp configs (agent config, MCP servers, models)
$ompDir = "$env:USERPROFILE\.omp\agent"
if (Test-Path "$qb\omp-config") {
    Log "Restoring omp configs..."
    New-Item -ItemType Directory -Force -Path $ompDir | Out-Null
    Copy-Item "$qb\omp-config\*" $ompDir -Recurse -Force
} else {
    Log "SKIP omp configs: not found — clone toxicwind/omp-windows and copy config/omp/*"
}

# ── 4. LIBRARIES (point at existing I:/J: data) ──────────────────────────
Step 4 "Libraries"
# Steam library on I:/J:
$steamLibs = @("$OldCDrive\SteamLibrary", "I:\SteamLibrary", "J:\SteamLibrary")
foreach ($sl in $steamLibs) {
    if (Test-Path "$sl\steamapps") { Log "Steam library found: $sl — add in Steam Settings > Storage" }
}
# Ableton on J:
if (Test-Path "J:\Ableton") { Log "Ableton library found: J:\Ableton" }
# WoW on J:
if (Test-Path "J:\World of Warcraft") { Log "WoW found: J:\World of Warcraft" }

# ── 5. AUDIO (Ableton max-settings) ──────────────────────────────────────
Step 5 "Audio"
# High-performance power plan (prevents CPU throttle → crackles)
powercfg /setactive SCHEME_MIN
Log "Power plan set to High Performance"
# Disable audio enhancements
Log "NOTE: disable audio enhancements in Sound settings (latency)"
Log "Ableton: Preferences > Audio > Driver Type: ASIO (ASIO4ALL), 128 buffer"

# ── 6. VERIFY ────────────────────────────────────────────────────────────
Step 6 "Verify"
Log "Done. Log: $log"
Log "Manual steps remaining:"
Log "  - Point Steam/WoW/Ableton at I:/J: libraries"
Log "  - Ableton: ASIO driver + 128 buffer + theme"
Log "  - Activate Windows (MAS)"
Log "  - Verify audio has no crackling"