#!/usr/bin/env python3
"""Live monitor: updates status.json with video-move progress + drive space.
Uses fast `dir` for sizes. Tracks dump→I: and loose→R:."""
import subprocess, os, json, time

BASE = os.path.dirname(os.path.abspath(__file__))
os.chdir(BASE)

def _dir_summary(path):
    r = subprocess.run(["cmd","/c","dir",path,"/s","/a"], capture_output=True, text=True, timeout=25)
    count, total = 0, 0
    for line in r.stdout.splitlines():
        if "File(s)" in line and "bytes" in line:
            parts = line.split()
            for i, p in enumerate(parts):
                if p == "File(s)":
                    try:
                        count = int(parts[i-1].replace(",", ""))
                        total = int(parts[i+1].replace(",", ""))
                    except (ValueError, IndexError):
                        pass
    return count, total

def gb_fast(path):
    try:
        _, total = _dir_summary(path)
        return total / 1e9
    except Exception:
        return 0.0

def count_fast(path):
    try:
        count, _ = _dir_summary(path)
        return count
    except Exception:
        return 0

def free_gb(drive):
    ps = ("$d=Get-PSDrive %s; Write-Output ([math]::Round($d.Free/1GB,0))" % drive[0])
    try:
        r = subprocess.run(["powershell","-NoProfile","-Command",ps],
                           capture_output=True, text=True, timeout=15)
        return int(float(r.stdout.strip()))
    except Exception:
        return 0

# Move targets: (label, src, dst, total_gb)
MOVES = [
    ("camera dump → I:", r"F:\pics and videos\camera dump august 2022",
     r"I:\Videos\camera dump august 2022", 278.9),
    ("loose files → R:", r"F:\pics and videos", r"R:\Videos\loose", 54.7),
]

prev = {}
speed_hist = {}
while True:
    try:
        entries = []
        total_mb = 0.0
        total_files = 0
        total_remaining = 0.0
        for label, src, dst, total in MOVES:
            d = gb_fast(dst)
            f = count_fast(dst)
            speed = 0.0
            now = time.time()
            if label in prev:
                pt, pd = prev[label]
                dt = now - pt
                if dt > 0:
                    inst = max(0.0, (d - pd) * 1024 / dt)
                    hist = speed_hist.setdefault(label, [])
                    hist.append(inst)
                    if len(hist) > 3: hist.pop(0)
                    speed = sum(hist) / len(hist)
            prev[label] = (now, d)
            remaining = max(0.0, total - d)
            eta_min = (remaining * 1024 / speed / 60) if speed > 0 else None
            entries.append({
                "name": label, "files": f, "mb": round(d*1024,1),
                "total_gb": total, "speed_mbs": round(speed,1),
                "eta_min": round(eta_min,1) if eta_min is not None else None,
                "pct": round(min(100, d/total*100),1) if total else 0,
            })
            total_mb += d*1024
            total_files += f
            total_remaining += remaining
        overall_speed = sum(e["speed_mbs"] for e in entries)
        overall_eta = (total_remaining * 1024 / overall_speed / 60) if overall_speed > 0 else None
        drives = {d: free_gb(d) for d in ["E:", "I:", "J:", "R:", "G:", "F:"]}
        status = {
            "ts": time.strftime("%Y-%m-%dT%H:%M:%S"),
            "mode": "VIDEO MOVE",
            "tool": "rclone (skips existing)",
            "entries": entries,
            "overall_speed_mbs": round(overall_speed,1),
            "overall_eta_min": round(overall_eta,1) if overall_eta is not None else None,
            "total_gb": 333.6,
            "moved_gb": round(total_mb/1024,1),
            "drives_free": drives,
            "tail": "clearing F: for Windows install → dump to I:, loose to R:",
        }
        with open("status.json","w",encoding="utf-8") as f:
            json.dump(status, f, indent=2)
    except Exception:
        pass
    time.sleep(3)