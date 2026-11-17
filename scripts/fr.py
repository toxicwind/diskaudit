#!/usr/bin/env python
"""
Autonomous Folder Relocator - Intelligently move large folders to another drive using NTFS junctions.
Designed to optimize disk space with minimal risk.

Updated: HIGH_RISK folders are now recursively scanned. Safe/unknown subfolders within them
are moved and junctioned individually, rather than being skipped entirely.
"""
import os
import sys
import subprocess
import ctypes
import shutil
import traceback
from pathlib import Path
from typing import List, Tuple, Dict


# Fix encoding for Windows console
if sys.stdout.encoding != 'utf-8':
    import io
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
    sys.stderr = io.TextIOWrapper(sys.stderr.buffer, encoding='utf-8', errors='replace')


FILE_ATTRIBUTE_REPARSE_POINT = 0x0400


# ABSOLUTE NO-GO (system-critical, will break Windows)
HARD_EXCLUDES = {
    "windows",
    "windows.old",
    "system volume information",
    "$recycle.bin",
    "$winreagent",
    "recovery",
    "config.msi",
    "boot",
    "bootmgr",
    "efi",
    "pagefile.sys",
    "hiberfil.sys",
    "swapfile.sys",
}


# HIGH-RISK (may break updates, installers, or vendor software)
HIGH_RISK_PREFIXES = {
    "program files",
    "program files (x86)",
    "programdata",
    "windows.old",
}


# SAFE-TO-MOVE (user data, caches, libraries, games)
SAFE_MOVE_PATTERNS = {
    # User data
    "documents", "downloads", "desktop", "music", "pictures", "videos",
    # Media libraries
    "appdata",  # user appdata is safe
    # Game/app storage
    "games", "steam", "epicgames", "roblox", "discord", "skype",
    # Development
    "repos", "projects", "workspace", "development",
    # Media
    "films", "movies", "tv", "shows", "podcasts", "audiobooks",
    # Caches (safe to move)
    "cache", ".cache", "temp", "temporary files",
}


# Per-drive analysis state
SCAN_STATE = {
    "source_drive": None,
    "target_drive": None,
    "candidates": [],
    "moved_count": 0,
}



def is_windows() -> bool:
    """Check if running on Windows."""
    return os.name == "nt"



def check_env() -> None:
    """Verify all required binaries are available."""
    print("🔧 Environment Check", flush=True)
    print("=" * 60, flush=True)
    
    if not is_windows():
        print("❌ This script requires Windows (NTFS junctions).", file=sys.stderr)
        sys.exit(1)
    
    for exe in ("robocopy", "cmd"):
        path = shutil.which(exe)
        if not path:
            print(f"❌ Required binary '{exe}' not found in PATH.", file=sys.stderr)
            sys.exit(1)
        print(f"✓ {exe}: {path}", flush=True)
    
    # Check for Administrator privileges
    try:
        admin = ctypes.windll.shell32.IsUserAnAdmin()
    except Exception:
        admin = False
    
    if not admin:
        print("⚠ WARNING: Not running as Administrator.", flush=True)
        print("  Junctions will be created, but may fail. Run as Admin if issues occur.", flush=True)
    
    print("✓ Environment OK\n", flush=True)



def folder_exists(p: str) -> bool:
    """Check if a folder exists."""
    try:
        return os.path.isdir(p)
    except OSError:
        return False



def is_reparse(p: str) -> bool:
    """Check if a path is already a junction/symlink/reparse point."""
    try:
        gfa = ctypes.windll.kernel32.GetFileAttributesW
    except AttributeError:
        return False
    
    gfa.argtypes = [ctypes.c_wchar_p]
    gfa.restype = ctypes.c_uint32
    attrs = gfa(p)
    
    if attrs == 0xFFFFFFFF:
        return False
    
    return bool(attrs & FILE_ATTRIBUTE_REPARSE_POINT)



def norm_drive_root(s: str) -> str:
    """Normalize drive letter to format 'X:\\'."""
    if not s:
        return None
    
    s = s.rstrip("\\/").upper()
    
    # Single drive letter like "C:"
    if len(s) == 2 and s[1] == ":":
        return s + "\\"
    
    # Ensure trailing backslash
    if not s.endswith("\\"):
        s += "\\"
    
    return s



def get_available_drives() -> List[str]:
    """Get list of available drive letters."""
    drives = []
    for letter in "CDEFGHIJKLMNOPQRSTUVWXYZ":
        drive = f"{letter}:\\"
        if os.path.exists(drive):
            drives.append(letter)
    return drives



def run_robocopy(src: str, dst: str, mt: int = 16) -> int:
    """Execute robocopy with optimized settings."""
    args = [
        "robocopy", src, dst,
        "/E",           # Copy subdirectories including empty ones
        "/COPYALL",     # Copy all file info (attributes, timestamps, ACLs)
        "/MOVE",        # Move (delete source after copy)
        "/R:1",         # Retry once on errors
        "/W:1",         # Wait 1 second between retries
        "/NP",          # No progress (less verbose)
        f"/MT:{mt}",    # Multi-threaded
        "/NJH",         # No job header
        "/NJS",         # No job summary
    ]
    
    print(f"    » robocopy {src!r} → {dst!r} (MT:{mt})", flush=True)
    result = subprocess.run(args, capture_output=True, text=True)
    
    # robocopy success codes: 0, 1, 2, 3 are OK (4-15 are warnings/errors)
    if result.returncode >= 8:
        print(f"    ✗ robocopy error {result.returncode}", file=sys.stderr, flush=True)
        if result.stderr:
            print(f"      {result.stderr[:200]}", file=sys.stderr, flush=True)
        return result.returncode
    
    print(f"    ✓ robocopy completed (code {result.returncode})", flush=True)
    return result.returncode



def remove_if_exists(p: str) -> None:
    """Safely remove a directory if it exists."""
    if os.path.exists(p):
        try:
            print(f"    » Removing leftover source: {p}", flush=True)
            shutil.rmtree(p, ignore_errors=True)
            print(f"    ✓ Removed", flush=True)
        except Exception as e:
            print(f"    ⚠ Failed to remove '{p}': {e}", file=sys.stderr)



def create_junction(src: str, dst: str) -> bool:
    """Create a directory junction (NTFS reparse point)."""
    parent = os.path.dirname(src.rstrip("\\/"))
    
    if parent and not os.path.isdir(parent):
        try:
            os.makedirs(parent, exist_ok=True)
        except Exception as e:
            print(f"    ✗ Failed to create parent: {e}", file=sys.stderr)
            return False
    
    cmd = f'mklink /J "{src}" "{dst}"'
    print(f"    » {cmd}", flush=True)

    result = subprocess.run(cmd, shell=True, capture_output=True, text=True)

    
    if result.returncode != 0:
        print(f"    ✗ mklink failed (code {result.returncode}). Ensure Administrator.", file=sys.stderr, flush=True)
        if result.stderr:
            print(f"      {result.stderr[:200]}", file=sys.stderr, flush=True)
        return False
    
    print("    ✓ Junction created", flush=True)
    return True



def dir_size(path: str) -> int:
    """Calculate total size of a directory (excluding reparse points)."""
    total = 0
    
    try:
        for root, dirs, files in os.walk(path):
            # Don't traverse into nested junctions
            if root != path and is_reparse(root):
                dirs[:] = []
                continue
            
            for f in files:
                fp = os.path.join(root, f)
                try:
                    if os.path.islink(fp):
                        continue
                    total += os.path.getsize(fp)
                except OSError:
                    pass
    except OSError:
        return 0
    
    return total



def classify_folder(path: str) -> Tuple[bool, str]:
    """
    Classify a folder as safe-to-move or high-risk.
    Returns (is_safe, classification)
    """
    name = os.path.basename(path).lower()
    
    # Absolute no-gos
    if name in HARD_EXCLUDES:
        return False, "FORBIDDEN"
    
    # Check prefixes for high-risk
    for prefix in HIGH_RISK_PREFIXES:
        if name.startswith(prefix):
            return False, "HIGH_RISK"
    
    # Check if it matches safe patterns
    for pattern in SAFE_MOVE_PATTERNS:
        if pattern in name:
            return True, "SAFE"
    
    # Default: allow but flag as unknown
    return True, "UNKNOWN"



def scan_drive(scan_root: str, target_root: str, min_gb: float = 5.0, depth: int = 0) -> List[Tuple[str, float, str]]:
    """
    Scan drive for candidate folders to move.
    For HIGH_RISK folders, recursively scan their contents instead of skipping them.
    
    Returns list of (path, size_gb, classification)
    """
    candidates = []
    indent = "  " * depth
    
    if not os.path.isdir(scan_root):
        if depth == 0:
            print(f"ERROR: Scan root not found: {scan_root}", file=sys.stderr)
        return candidates
    
    try:
        entries = os.listdir(scan_root)
    except PermissionError:
        print(f"ERROR: Permission denied scanning: {scan_root}", file=sys.stderr)
        return candidates
    
    if depth == 0:
        print(f"[SCAN] Scanning {scan_root}...\n", flush=True)
    
    for name in sorted(entries):
        path = os.path.join(scan_root, name)
        
        if not os.path.isdir(path):
            continue
        
        # Skip junctions/reparse points
        if is_reparse(path):
            print(f"{indent}[SKIP] {name:40} [junction/symlink, skipping]", flush=True)
            continue
        
        # Classify
        is_safe, classification = classify_folder(path)
        
        # Calculate size
        print(f"{indent}[SIZE] {name:40} [calculating...]", end="\r", flush=True)
        size_bytes = dir_size(path)
        size_gb = size_bytes / (1024.0 ** 3)
        
        # Clear progress line
        print(" " * 100, end="\r", flush=True)
        
        if size_gb < min_gb:
            print(f"{indent}[SKIP] {name:40} {size_gb:8.2f} GiB [too small, skip]", flush=True)
            continue
        
        # Check for HARD_EXCLUDES
        if classification == "FORBIDDEN":
            print(f"{indent}[BLOCK] {name:40} {size_gb:8.2f} GiB [SYSTEM - blocked]", flush=True)
            continue
        
        # Handle HIGH_RISK: recurse deeper instead of skipping
        if classification == "HIGH_RISK":
            print(f"{indent}[HIGH!] {name:40} {size_gb:8.2f} GiB [HIGH-RISK apps/OS - scanning deeper]", flush=True)
            
            # Recursively scan inside this high-risk folder
            sub_candidates = scan_drive(path, target_root, min_gb, depth + 1)
            candidates.extend(sub_candidates)
        else:
            # SAFE or UNKNOWN: add as candidate
            print(f"{indent}[CANDIDATE] {name:40} {size_gb:8.2f} GiB [{classification}]", flush=True)
            candidates.append((path, size_gb, classification))
    
    return candidates



def ask_yes_no(prompt: str) -> bool:
    """Interactive yes/no prompt."""
    try:
        response = input(f"{prompt} [y/N]: ").strip().lower()
        return response in ("y", "yes")
    except EOFError:
        return False



def move_single_folder(src: str, dst: str, dry_run: bool = False, mt: int = 16) -> Dict[str, int]:
    """
    Move a single folder with junction replacement.
    Returns stats dict.
    """
    stats = {"moved": 0, "simulated": 0, "failed": 0, "skipped": 0}
    
    print(f"\n{'─' * 70}", flush=True)
    print(f"📦 Processing: {os.path.basename(src)}", flush=True)
    print(f"   Source: {src}", flush=True)
    print(f"   Target: {dst}", flush=True)
    
    # Pre-checks
    if not folder_exists(src):
        print(f"   ✗ Source doesn't exist, skipping.", flush=True)
        stats["skipped"] += 1
        return stats
    
    if is_reparse(src):
        print(f"   ✗ Source is already a junction/symlink, skipping.", flush=True)
        stats["skipped"] += 1
        return stats
    
    # Check if script is inside source
    script_path = os.path.abspath(__file__).lower()
    src_path = (src if src.endswith(os.sep) else src + os.sep).lower()
    if script_path.startswith(src_path):
        print(f"   ✗ Script is inside source directory, skipping.", flush=True)
        stats["skipped"] += 1
        return stats
    
    # DRY RUN
    if dry_run:
        print(f"   [DRY-RUN] Would move & create junction", flush=True)
        stats["simulated"] += 1
        return stats
    
    # Confirm before actual move
    size_gb = dir_size(src) / (1024.0 ** 3)
    print(f"   Size: {size_gb:.2f} GiB", flush=True)
    
    if not ask_yes_no("   ✓ Proceed with MOVE + JUNCTION?"):
        print(f"   ⊘ Skipped by user", flush=True)
        stats["skipped"] += 1
        return stats
    
    # Ensure destination parent exists
    try:
        os.makedirs(dst, exist_ok=True)
        print(f"   ✓ Destination ready", flush=True)
    except Exception as e:
        print(f"   ✗ Failed to create destination: {e}", file=sys.stderr)
        stats["failed"] += 1
        return stats
    
    # Execute robocopy
    rc = run_robocopy(src, dst, mt)
    if rc >= 8:
        print(f"   ✗ robocopy failed, aborting.", file=sys.stderr, flush=True)
        stats["failed"] += 1
        return stats
    
    # Verify destination
    if not os.path.isdir(dst):
        print(f"   ✗ Destination missing after copy, aborting.", file=sys.stderr)
        stats["failed"] += 1
        return stats
    
    # Remove source (should be empty after /MOVE)
    remove_if_exists(src)
    
    # Create junction
    if not create_junction(src, dst):
        print(f"   ⚠ Junction creation failed, but data was moved.", file=sys.stderr)
        stats["failed"] += 1
        return stats
    
    stats["moved"] += 1
    return stats



def main_autonomous() -> None:
    """
    Autonomous folder relocation.
    Scans C: drive, finds large folders, and intelligently moves them to E:
    For HIGH_RISK folders, recursively scans subfolders instead of skipping them.
    """
    print("\n" + "=" * 70, flush=True)
    print("[*] AUTONOMOUS FOLDER RELOCATOR (C: -> E:)", flush=True)
    print("[*] HIGH_RISK folders will be scanned recursively", flush=True)
    print("=" * 70 + "\n", flush=True)
    
    check_env()
    
    # Configurable defaults
    source_drive = "C:\\"
    target_drive = "E:\\"
    min_size_gb = 5.0
    mt_threads = 16
    
    # Verify drives exist
    if not os.path.isdir(source_drive):
        print(f"ERROR: Source drive not available: {source_drive}", file=sys.stderr)
        sys.exit(1)
    
    if not os.path.isdir(target_drive):
        print(f"ERROR: Target drive not available: {target_drive}", file=sys.stderr)
        sys.exit(1)
    
    print(f"[*] Source: {source_drive}")
    print(f"[*] Target: {target_drive}")
    print(f"[*] Minimum size: {min_size_gb} GiB\n", flush=True)
    
    # Ask mode
    print("Available modes:")
    print("  [1] DRY-RUN  (simulate only)")
    print("  [2] GUIDED   (ask for each folder)")
    print("  [3] AUTO     (move all safe folders, skip high-risk at top level)")
    print("  [0] EXIT")
    
    try:
        choice = input("\nSelect mode [0-3]: ").strip()
    except EOFError:
        choice = "0"
    
    dry_run = choice in ("1",)
    auto_mode = choice == "3"
    guided_mode = choice in ("2", "3")
    
    if choice not in ("1", "2", "3"):
        print("Exiting.", flush=True)
        return
    
    # Scan (now recursively handles HIGH_RISK)
    candidates = scan_drive(source_drive, target_drive, min_size_gb)
    
    if not candidates:
        print("SUCCESS: No folders to move.", flush=True)
        return
    
    print(f"\n[TARGET] Found {len(candidates)} candidate(s)\n", flush=True)
    
    # Summary
    total_stats = {"moved": 0, "simulated": 0, "failed": 0, "skipped": 0}
    
    for idx, (src, size_gb, classification) in enumerate(candidates, 1):
        name = os.path.basename(src)
        
        # Build destination
        rel_path = os.path.relpath(src, source_drive)
        dst = os.path.join(target_drive, rel_path)
        
        # Move with appropriate mode
        if guided_mode and not auto_mode:
            # Guided: ask for each
            if not ask_yes_no(f"[{idx}] Move '{name}' ({size_gb:.2f} GiB)?"):
                total_stats["skipped"] += 1
                continue
        
        stats = move_single_folder(src, dst, dry_run=dry_run, mt=mt_threads)
        
        for key in total_stats:
            total_stats[key] += stats[key]
    
    # Final summary
    print(f"\n{'=' * 70}", flush=True)
    print("[SUMMARY]", flush=True)
    print(f"{'=' * 70}", flush=True)
    print(f"[OK] Moved (+ junction): {total_stats['moved']}", flush=True)
    print(f"[SIM] Simulated (dry-run): {total_stats['simulated']}", flush=True)
    print(f"[FAIL] Failed: {total_stats['failed']}", flush=True)
    print(f"[SKIP] Skipped: {total_stats['skipped']}", flush=True)
    print(f"{'=' * 70}\n", flush=True)
    
    if total_stats['moved'] > 0:
        print("SUCCESS: Relocation complete!", flush=True)
    elif total_stats['simulated'] > 0:
        print("SUCCESS: Dry-run complete. Re-run to actually move.", flush=True)
    else:
        print("INFO: No folders were moved.", flush=True)



if __name__ == "__main__":
    try:
        main_autonomous()
    except KeyboardInterrupt:
        print("\n\n⊗ Interrupted by user.", file=sys.stderr)
        sys.exit(1)
    except Exception:
        print("\n\n❌ Unhandled exception:", file=sys.stderr)
        traceback.print_exc()
        try:
            input("Press Enter to exit...")
        except EOFError:
            pass
        sys.exit(1)
