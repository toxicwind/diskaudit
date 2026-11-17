#!/usr/bin/env python
"""
Autonomous Folder Relocator - Test Runner
Simple CLI version without interactive prompts
"""
import os
import sys
import subprocess

def run_test():
    """Run move.py with command-line arguments for testing."""
    
    print("=" * 70)
    print("[TEST] Autonomous Folder Relocator - DRY-RUN TEST")
    print("=" * 70 + "\n")
    
    # Test parameters
    source = "C:\\"
    target = "E:\\"
    min_gb = 20.0  # High threshold to avoid scanning too much
    
    print(f"[CONFIG] Source: {source}")
    print(f"[CONFIG] Target: {target}")
    print(f"[CONFIG] Min size: {min_gb} GiB (high threshold for fast testing)")
    print("[CONFIG] Mode: DRY-RUN\n")
    
    # Run the main move.py in test mode
    print("[EXECUTE] Starting scan...\n")
    
    # Create a test wrapper that imports and runs move.py directly
    test_code = '''
import sys
sys.path.insert(0, r"C:\\\\Users\\\\Snacky")

from move import (
    check_env, scan_drive, move_single_folder,
    norm_drive_root
)

# Initialize
check_env()

# Scan
source_drive = "C:\\\\"
target_drive = "E:\\\\"
min_size_gb = 20.0

print(f"\\\\n[SCAN] Analyzing {source_drive}...")
candidates = scan_drive(source_drive, target_drive, min_size_gb)

print(f"\\\\n[RESULT] Found {len(candidates)} folders >= {min_size_gb} GiB")

if candidates:
    print("\\\\n[CANDIDATES]")
    for i, (path, size_gb, classification) in enumerate(candidates, 1):
        name = path.split("\\\\\\\\")[-1]
        print(f"  [{i}] {name:40} {size_gb:8.2f} GiB [{classification}]")
    
    print("\\\\n[DRY-RUN] Would move the above folders")
    print("[DRY-RUN] Run with --real to actually move")
else:
    print("\\\\n[OK] No folders match criteria")
    
print("\\\\n[DONE] Test complete")
'''
    
    # Execute test code
    result = subprocess.run(
        [sys.executable, "-c", test_code],
        capture_output=False,
        text=True
    )
    
    return result.returncode

if __name__ == "__main__":
    exit_code = run_test()
    sys.exit(exit_code)
