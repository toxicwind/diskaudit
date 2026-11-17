# debloat.ps1 — privacy + snappy debloat for the sovereign machine
# Real registry/commands cherry-picked from ChrisTitusTech/winutil (config/tweaks.json)
# and Raphire/Win11Debloat. Run as Administrator on the fresh install.
#
# Target: i9-12900K / 96GB / RTX 5090 / Ableton audio workstation.
# Goal: kill telemetry/AI/bloat, make Explorer snappy, no background noise.

$ErrorActionPreference = "SilentlyContinue"
function Log($m) { Write-Host "[debloat] $m" }

# ── 1. WINDOWS AI — REMOVE (Copilot, Recall, AI components) ─────────────
# Nov 2026: Windows ships Copilot + Recall. Remove them all.
Log "Removing Windows AI (Copilot, Recall)..."
# Hide AI settings pages
New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" -Name "SettingsPageVisibility" -Value "hide:aicomponents" -Type String -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\WindowsNotepad" -Name "DisableAIFeatures" -Value 1 -Type DWord -Force
# Remove Copilot + AI app packages
$Appx = (Get-AppxPackage MicrosoftWindows.Client.CoreAI).PackageFullName
$Sid = (Get-LocalUser $Env:UserName).Sid.Value
if ($Appx) { New-Item "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\EndOfLife\$Sid\$Appx" -Force | Out-Null }
Get-AppxPackage -AllUsers "*Copilot*" | Remove-AppxPackage -AllUsers
winget uninstall -e --name "Copilot" --silent --force --accept-source-agreements 2>$null
Get-AppxPackage -AllUsers Microsoft.MicrosoftOfficeHub | Remove-AppxPackage -AllUsers
if ($Appx) { Remove-AppxPackage $Appx }
Set-Service -Name WSAIFabricSvc -StartupType Disabled
Disable-WindowsOptionalFeature -FeatureName Recall -Online -NoRestart

# ── 2. WIDGETS — REMOVE ──────────────────────────────────────────────────
Log "Removing Widgets..."
Get-Process *Widget* | Stop-Process
Get-AppxPackage Microsoft.WidgetsPlatformRuntime -AllUsers | Remove-AppxPackage -AllUsers
Get-AppxPackage MicrosoftWindows.Client.WebExperience -AllUsers | Remove-AppxPackage -AllUsers

# ── 3. MICROSOFT EDGE — REMOVE ───────────────────────────────────────────
Log "Removing Microsoft Edge..."
$EdgeAppDir = "$Env:ProgramFiles (x86)\Microsoft\Edge\Application"
$Path = $null
if (Test-Path -LiteralPath $EdgeAppDir) {
    $InstallerPattern = Join-Path $EdgeAppDir "*\Installer\setup.exe"
    if (Test-Path -Path $InstallerPattern) {
        $Installer = Get-Item -Path $InstallerPattern | Select-Object -First 1
        $Path = $Installer.FullName
    }
}
if ($Path) {
    Start-Process -FilePath $Path -ArgumentList "--uninstall --system-level --force-uninstall" -Wait
} else {
    Get-AppxPackage -AllUsers "*MicrosoftEdge*" | Remove-AppxPackage -AllUsers
}

# ── 4. ONEDRIVE — REMOVE ─────────────────────────────────────────────────
Log "Removing OneDrive..."
$OneDrivePath = $Env:OneDrive
$OneDriveFolderExists = -not [string]::IsNullOrWhiteSpace($OneDrivePath) -and (Test-Path -LiteralPath $OneDrivePath -PathType Container)
if ($OneDriveFolderExists) {
    $OneDriveAcl = Get-Acl -LiteralPath $OneDrivePath
    $OneDriveAcl.SetAccessRuleProtection($true, $false)
    Set-Acl -LiteralPath $OneDrivePath -AclObject $OneDriveAcl
}
$OneDriveSetup = "$Env:SystemRoot\SysWOW64\OneDriveSetup.exe"
if (Test-Path $OneDriveSetup) { Start-Process $OneDriveSetup -ArgumentList "/uninstall" -Wait }
if ($OneDriveFolderExists) { Set-Acl -LiteralPath $OneDrivePath -AclObject $OneDriveAcl }

# ── 5. TELEMETRY — COMPLETE DISABLE ──────────────────────────────────────
Log "Disabling telemetry..."
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Name "MaxTelemetryAllowed" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack" -Name "DiagTrack" -Value 0 -Type DWord -Force
foreach ($svc in @("DiagTrack","dmwappushservice","WMPNetworkSvc","RemoteRegistry")) {
    Set-Service -Name $svc -StartupType Disabled
    Stop-Service -Name $svc -Force
}

# ── 6. ACTIVITY HISTORY — DISABLE ────────────────────────────────────────
Log "Disabling Activity History..."
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "EnableActivityFeed" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "PublishUserActivities" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "UploadUserActivities" -Value 0 -Type DWord -Force

# ── 7. CONSUMER FEATURES + DELIVERY OPTIMIZATION ─────────────────────────
Log "Disabling consumer features + delivery optimization..."
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableWindowsConsumerFeatures" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableSoftLanding" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableWindowsSpotlightFeatures" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" -Name "DODownloadMode" -Value 0 -Type DWord -Force

# ── 8. SECURITY HARDENING (WPBT, device metadata) ────────────────────────
Log "Disabling WPBT + device companion apps..."
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager" -Name "DisableWpbtExecution" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Device Metadata" -Name "PreventDeviceMetadataFromNetwork" -Value 1 -Type DWord -Force

# ── 9. HIBERNATION — DISABLE (desktop, frees disk) ───────────────────────
Log "Disabling hibernation..."
powercfg /hibernate off

# ── 10. BACKGROUND APPS — DISABLE ────────────────────────────────────────
Log "Disabling background apps..."
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications" -Name "GlobalUserDisabled" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" -Name "BackgroundAppGlobalToggle" -Value 0 -Type DWord -Force

# ── 11. VISUAL EFFECTS — BEST PERFORMANCE (snappy) ───────────────────────
Log "Setting visual effects to best performance..."
Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "DragFullWindows" -Value 0 -Type String -Force
Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "MenuShowDelay" -Value 0 -Type String -Force
Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "UserPreferencesMask" -Value ([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)) -Type Binary -Force
Set-ItemProperty -Path "HKCU:\Control Panel\Desktop\WindowMetrics" -Name "MinAnimate" -Value 0 -Type String -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" -Name "VisualFXSetting" -Value 2 -Type DWord -Force

# ── 12. EXPLORER AUTO-DISCOVERY — DISABLE (snappy folder browsing) ───────
Log "Disabling Explorer folder auto-discovery..."
$bags = "HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags"
$bagMRU = "HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\BagMRU"
if (Test-Path $bags) { Remove-Item $bags -Recurse -Force }
if (Test-Path $bagMRU) { Remove-Item $bagMRU -Recurse -Force }

# ── 13. CLASSIC RIGHT-CLICK MENU ─────────────────────────────────────────
Log "Restoring classic right-click menu..."
New-Item -Path "HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}" -Name InprocServer32 -Value "" -Force | Out-Null

# ── 14. EXPLORER HOME + GALLERY — REMOVE (This PC default) ───────────────
Log "Removing Explorer Home + Gallery..."
Set-ItemProperty -Path "HKCU:\Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}" -Name "System.IsPinnedToNameSpaceTree" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}" -Name "System.IsPinnedToNameSpaceTree" -Value 0 -Type DWord -Force

# ── 15. MPO — DISABLE (RTX 5090 GPU compatibility) ───────────────────────
Log "Disabling Multiplane Overlay (GPU compat)..."
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\Dwm" -Name "OverlayTestMode" -Value 5 -Type DWord -Force

# ── 16. NOTIFICATIONS — DISABLE ──────────────────────────────────────────
Log "Disabling notifications..."
Set-ItemProperty -Path "HKCU:\Software\Policies\Microsoft\Windows\Explorer" -Name "DisableNotificationCenter" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications" -Name "ToastEnabled" -Value 0 -Type DWord -Force

# ── 17. RESERVED STORAGE — DISABLE (frees 7-10 GB) ───────────────────────
Log "Disabling reserved storage..."
DISM /Online /Set-ReservedStorageState /State:Disabled

# ── 18. NETWORK — IPv4 preferred + Teredo off ────────────────────────────
Log "Setting IPv4 preferred + Teredo off..."
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters" -Name "DisabledComponents" -Value 32 -Type DWord -Force
netsh interface teredo set state disabled

# ── 19. CUSTOMIZE PREFERENCES ────────────────────────────────────────────
Log "Setting preferences (dark mode, extensions, hidden files, verbose)..."
Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "AppsUseLightTheme" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "SystemUsesLightTheme" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "HideFileExt" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "Hidden" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings" -Name "TaskbarEndTask" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl" -Name "DisplayParameters" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "VerboseStatus" -Value 1 -Type DWord -Force

# ── 20. CLEANUP ──────────────────────────────────────────────────────────
Log "Running cleanup..."
cleanmgr.exe /d C: /VERYLOWDISK
Dism.exe /online /Cleanup-Image /StartComponentCleanup /ResetBase
Remove-Item -Path "$Env:Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "$Env:SystemRoot\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue

# Restart Explorer to apply shell changes
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue

Log "Debloat complete."