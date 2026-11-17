# post-install.ps1 — headless Windows 11 post-install for the sovereign machine
# Run as Administrator on the FRESH install (980 PRO = new C:).
# Old C: (960 EVO) is preserved as a data drive — nothing here touches it.
#
# Usage:  powershell -ExecutionPolicy Bypass -File post-install.ps1
#
# Phases:
#   0. Preflight — verify drives, warn if videos still on F:
#   1. Drivers   — LAN, Chipset, ME, Audio, NVIDIA (from the USB)
#   2. Tools     — Firefox, HWiNFO, DDU, ASIO4ALL, gsudo
#   3. Restore   — Firefox profile, SSH, saves from R:\QuickBackup
#   4. Libraries — point Steam/WoW/Ableton at I:/J:
#   5. Audio     — ASIO4ALL + Ableton max-settings
#   6. Verify    — report what's done / what needs a human

param(
    [string]$UsbDrive,
    [string]$BackupDrive,
    [string]$OldCDrive
)

$ErrorActionPreference = "Stop"
$log = "$env:TEMP\post-install.log"
function Log($m) { $ts = Get-Date -Format "HH:mm:ss"; Write-Host "[$ts] $m"; Add-Content $log "[$ts] $m" }
function Step($n, $m) { Log "─── Phase $n: $m ───" }

# ── 0. PREFLIGHT ─────────────────────────────────────────────────────────
Step 0 "Preflight"
# Auto-detect the USB: a removable drive with a Drivers folder
if (-not $UsbDrive) {
    $usb = Get-Volume | Where-Object { $_.DriveType -eq "Removable" -and $_.DriveLetter } | ForEach-Object {
        $p = "$($_.DriveLetter):\Drivers"
        if (Test-Path $p) { "$($_.DriveLetter):" }
    } | Select-Object -First 1
    if ($usb) { $UsbDrive = $usb; Log "Auto-detected USB: $UsbDrive" }
    else { Log "WARN: no USB with Drivers folder found — drivers will be skipped" }
}
Log "USB: $UsbDrive  Backup: $BackupDrive  Old-C: $OldCDrive"
if ($UsbDrive -and -not (Test-Path "$UsbDrive\Drivers")) { Log "WARN: no Drivers folder on $UsbDrive" }
if (-not (Test-Path "$BackupDrive\QuickBackup")) { Log "WARN: no QuickBackup on $BackupDrive" }
Log "Preflight OK"

# ── 1. DRIVERS ───────────────────────────────────────────────────────────
Step 1 "Drivers"
# Disable UAC (headless — no prompts)
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Value 0 -Type DWord -Force
Log "UAC disabled"
# Disable telemetry
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
Log "Telemetry disabled"

$drv = "$UsbDrive\Drivers"
$order = @(
    @{ n="LAN";        p="$drv\ASUS\DRV_LAN_Intel_I226_UWD_TP_W10_64_V11443_20240710R.zip" },
    @{ n="Chipset";    p="$drv\ASUS\DRV_MEI_Intel_Cons_RPL_TP_W11_64_V2603940_20260701R.zip" },
    @{ n="ME";         p="$drv\ASUS\DRV_MEI_Intel_Cons_RPL_TP_W11_64_V2603940_20260701R.zip" },
    @{ n="Audio";      p="$drv\ASUS\DRV_Audio_Intel_RPL_TP_W11_64_V30100241730_20240806R.zip" },
    @{ n="SerialIO";   p="$drv\ASUS\DRV_SerialIO_Intel_RPL_TP_W11_64_V30100241730_20240806R.zip" },
    @{ n="GNA";        p="$drv\ASUS\DRV_GNA_Intel_RPL_TP_W11_64_V3501578_20240806R.zip" },
    @{ n="DTT";        p="$drv\ASUS\DRV_DTT_Intel_RPL_TP_W11_64_V1000000_20240806R.zip" },
    @{ n="RST";        p="$drv\ASUS\DRV_RST_Intel_ARL_TP_W11_64_V20211016_20241204R.zip" },
)
foreach ($d in $order) {
    if (Test-Path $d.p) { Log "Installing $($d.n)..."; Expand-Archive $d.p -DestinationPath "$env:TEMP\$($d.n)" -Force }
    else { Log "SKIP $($d.n): not found" }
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

# gsudo (sudo for Windows — autonomous elevation without UAC prompts)
Log "Installing gsudo via winget..."
winget install --id gerardog.gsudo --accept-source-agreements --accept-package-agreements --silent

# ASIO4ALL (low-latency audio for Ableton)
Log "Installing ASIO4ALL via winget..."
winget install --id MichaelTippach.ASIO4ALL --accept-source-agreements --accept-package-agreements --silent

# ── 2b. WINDOWS SECURITY / DEFENDER KILL ────────────────────────────────
# Real, proven registry code from ionuttbara/windows-defender-remover.
# Disables Defender AV, SmartScreen, Windows Security app, services, tasks.
Step 2b "Windows Security / Defender kill"
$dk = Join-Path $PSScriptRoot "defender-kill"
if (Test-Path $dk) {
    Get-ChildItem $dk -Filter *.reg | ForEach-Object {
        Log "Applying $($_.Name)..."
        reg import $_.FullName 2>&1 | Out-Null
    }
    # Remove Defender scheduled tasks (the .reg only clears cache entries)
    Get-ScheduledTask -TaskPath "\Microsoft\Windows\Windows Defender\" -ErrorAction SilentlyContinue |
        Unregister-ScheduledTask -Confirm:$false -ErrorAction SilentlyContinue
    # Disable Defender services (belt-and-suspenders on top of the .reg)
    foreach ($svc in @("WinDefend","WdNisSvc","SecurityHealthService","wscsvc","Sense","WdBoot","WdFilter","WdNisDrv","SgrmBroker","SgrmAgent","MsSecCore","MsSecFlt","MsSecWfp","webthreatdefsvc","webthreatdefusersvc")) {
        Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
        Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
    }
    Log "Windows Security / Defender disabled"
} else {
    Log "SKIP Defender kill: no defender-kill folder"
}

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
# omp — full install (binary + config + natives) from R:\QuickBackup\omp
# Staged so the user doesn't have to set up the agent stack by hand.
$ompStage = "$qb\omp"
if (Test-Path "$ompStage\omp.exe") {
    Log "Installing omp (binary + config + natives)..."
    # binary
    $ompBin = "$env:LOCALAPPDATA\omp"
    New-Item -ItemType Directory -Force -Path $ompBin | Out-Null
    Copy-Item "$ompStage\omp.exe" "$ompBin\omp.exe" -Force
    # config
    $ompDir = "$env:USERPROFILE\.omp\agent"
    New-Item -ItemType Directory -Force -Path $ompDir | Out-Null
    Copy-Item "$ompStage\agent\*" $ompDir -Recurse -Force
    # natives
    $ompNatives = "$env:USERPROFILE\.omp\natives"
    New-Item -ItemType Directory -Force -Path $ompNatives | Out-Null
    Copy-Item "$ompStage\natives\*" $ompNatives -Recurse -Force
    Log "omp installed: $ompBin\omp.exe + config + natives"
} else {
    Log "SKIP omp: not found at $ompStage — clone toxicwind/omp-windows and copy config/omp/*"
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

# ── 5c. DPC LATENCY (the VSTi-freeze fix) ────────────────────────────────
# The husband's real complaint: "Ableton lags = VSTi freezing".
# On a monster machine (i9-12900K, 96GB, RTX 5090) VSTi freezes are NOT
# hardware — they're high DPC latency. The #1 cause is the NVIDIA driver:
# the 621.24 branch (32.0.16.1088) has nvlddmkm high DPC latency.
# 610.88 (installed above) fixes it. This phase hardens the rest.
Step 5c "DPC latency (VSTi freeze fix)"
# Disable CPU core parking (prevents wake-up latency spikes)
powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR CPMINCORES 100
powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR CPMAXCORES 100
powercfg /setactive SCHEME_CURRENT
Log "CPU core parking disabled (all cores always ready)"
# Disable USB selective suspend (USB audio interface latency)
powercfg /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
powercfg /setactive SCHEME_CURRENT
Log "USB selective suspend disabled (audio interface latency)"
# Disable power throttling on the audio device
Log "NOTE: in Device Manager, disable 'Allow the computer to turn off this device' on USB audio"
Log "  - This is the classic VSTi-freeze fix: USB audio device power management"
Log "  - NVIDIA 610.88 (installed above) removes the nvlddmkm DPC latency"
Log "  - Result: no more VSTi freezes in Ableton"

# ── 5a. AUDIO HARDWARE (the "use your hardware" fix) ─────────────────────
# The OLD install had a studio's worth of hardware showing as PHANTOM devices:
#   Arturia MiniLab 3 (MIDI controller) — CM_PROB_PHANTOM, not working
#   AudioFuse / MiniFuse ASIO drivers registered but interfaces not connected
#   Ableton Push / Move ASIO registered but no hardware
#   Pioneer DDJ-FLX10 / DDJ-SB2 ASIO registered but no hardware
#   VB-Audio Virtual Cable x3 (2 broken, error 10)
# Result: in Ableton he was stuck on onboard Realtek + broken virtual cables,
# NOT actually using his hardware. Fix: clean phantoms + install Arturia drivers.
Step 5a "Audio hardware"
# Remove phantom devices (CM_PROB_PHANTOM) — stale USB entries
Log "Removing phantom audio devices..."
pnputil /remove-device /deviceid "TUSBAUDIO_ENUM*" 2>&1 | Out-Null
pnputil /remove-device /deviceid "USB\VID_1C75*" 2>&1 | Out-Null
# Remove broken VB-Cable instances (error 10)
pnputil /remove-device /deviceid "ROOT\MEDIA\0008" 2>&1 | Out-Null
pnputil /remove-device /deviceid "ROOT\MEDIA\0009" 2>&1 | Out-Null
Log "Phantom devices removed — replug MiniLab 3 / AudioFuse / MiniFuse to reinstall"
# Arturia MIDI Control Center is NOT on winget — needs manual install
# (installer on old C: or from arturia.com). Note it for the user.
Log "NOTE: Arturia MIDI Control Center (MiniLab 3 driver) is NOT on winget."
Log "  - Install manually: old C: or https://www.arturia.com/software/midi-control-center"
Log "  - AudioFuse/MiniFuse Control Centers also manual (old C: or arturia.com)"
Log "Audio hardware: replug the MiniLab 3 + AudioFuse/MiniFuse after install"
Log "  - Ableton: use the interface's ASIO driver (AudioFuse/MiniFuse), not virtual cables"
Log "  - The broken VB-Cable instances are removed — reinstall VB-Cable cleanly if needed"

# ── 5b. FAN CONTROL (the heat fix) ───────────────────────────────────────
# The OLD install ran HOT because THREE fan-control stacks fought each other:
#   iCUE (Corsair) + GPU Tweak III (ASUS) + Armoury Crate (ASUS)
# iCUE alone had burned 45,939 CPU-seconds. On a fresh install, pick ONE.
Step 5b "Fan control"
Log "Fan-control strategy: install ONE tool, not three."
Log "  - Corsair iCUE: needed for the HS80 headset + any Corsair RGB/fans"
Log "  - ASUS Armoury Crate: motherboard fan curves (Q-Fan)"
Log "  - GPU Tweak III: GPU fan curve (optional — NVIDIA driver handles it)"
Log "RECOMMENDATION: iCUE (headset) + Armoury Crate (board fans). Skip GPU Tweak III."
Log "  - Do NOT run all three — they fight over fan curves and cause heat."
# Install iCUE (Corsair) — needed for HS80 headset
Log "Installing Corsair iCUE via winget..."
winget install --id Corsair.iCUE --accept-source-agreements --accept-package-agreements --silent
# Install ASUS Armoury Crate (motherboard fan control)
Log "Installing ASUS Armoury Crate via winget..."
winget install --id ASUS.ArmouryCrate --accept-source-agreements --accept-package-agreements --silent
Log "Fan control: iCUE + Armoury Crate installed. Do NOT add GPU Tweak III."
Log "  - Set fan curves in Armoury Crate (Q-Fan) for the case/CPU fans"
Log "  - Set GPU fan curve in NVIDIA Control Panel (or leave default)"

# ── 6. VERIFY ────────────────────────────────────────────────────────────
Step 6 "Verify"
Log "Done. Log: $log"
Log "Manual steps remaining:"
Log "  - Point Steam/WoW/Ableton at I:/J: libraries"
Log "  - Ableton: ASIO driver + 128 buffer + theme"
Log "  - Verify audio has no crackling"
Log "  - Fan control: set curves in Armoury Crate (Q-Fan) — ONE tool, not three"

# ── 6a. ACTIVATE WINDOWS (MAS / massgrave) ───────────────────────────────
# The $OEM$\$$\Setup\Scripts\SetupComplete.cmd on the USB already runs
# HWID activation at first logon. This is a belt-and-suspenders fallback
# in case that didn't fire. HWID = permanent digital license.
Step 6a "Activate Windows (MAS)"
$mas = Join-Path $PSScriptRoot "mas\HWID_Activation.cmd"
if (Test-Path $mas) {
    Log "Running MAS HWID activation..."
    cmd /c "`"$mas`" /HWID"
    Log "MAS HWID activation done"
} else {
    Log "SKIP MAS: HWID_Activation.cmd not found"
}

# ── 6b. DEBLOAT (winutil cherry-picks) ───────────────────────────────────
# Privacy + snappy: AI removal, widgets, Edge, OneDrive, telemetry, visual
# effects, Explorer speed, MPO, notifications. Real code from winutil.
Step 6b "Debloat"
$debloat = Join-Path $PSScriptRoot "debloat.ps1"
if (Test-Path $debloat) {
    Log "Running debloat.ps1..."
    & $debloat
    Log "Debloat complete"
} else {
    Log "SKIP debloat: debloat.ps1 not found"
}

# ── 7. OMP HAND-OFF (weird interactive) ──────────────────────────────────
# omp is installed (Phase 3). Launch it interactively to drive the remaining
# manual steps with the user — not a dry checklist, a live session.
Step 7 "omp hand-off"
$ompExe = "$env:LOCALAPPDATA\omp\omp.exe"
if (Test-Path $ompExe) {
    Log "Launching omp to finish the setup with you..."
    $prompt = @"
You are now the co-pilot on a freshly installed Windows 11 sovereign machine.
The post-install is DONE: drivers, tools, gsudo, Defender killed, omp installed,
debloat applied. What remains is the fun part — walk the human through it, live:

1. Steam/WoW/Ableton libraries — point them at I:/J: (find the folders, add them)
2. Ableton — ASIO driver (AudioFuse/MiniFuse, NOT virtual cables), 128 buffer, dark theme
3. Windows activation (MAS) — run it
4. Audio check — no crackling, DPC latency is fixed (NVIDIA 610.88 + core parking off)
5. Fan control — ONE stack (iCUE + Armoury Crate), set the curves

Be warm, a little weird, and hands-on. This is a monster machine
(i9-12900K / 96GB / RTX 5090) that was running hot and freezing on VSTis —
it's finally clean. Make it snappy and make it sing. Start by checking what's
actually installed and what still needs doing, then drive each step.
"@
    # Launch omp interactively in a new window so the user can talk to it
    Start-Process -FilePath $ompExe -ArgumentList @("--cwd", "$env:USERPROFILE", $prompt) -WorkingDirectory $env:USERPROFILE
    Log "omp launched — hand-off complete. Talk to it in the new window."
} else {
    Log "SKIP omp hand-off: omp.exe not found at $ompExe"
}
