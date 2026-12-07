#!/usr/bin/env python3
"""Summarize this device's short app-launch smoke tests, not a benchmark."""
import json
import re
import statistics
from pathlib import Path

base = Path(__file__).resolve().parent.parent / "build/zygisk-ab-20261116"
result = {"scope": "Three process-cold launches per app, PID checked after 3s; not a controlled performance/battery/hiding benchmark", "phases": {}}
for phase in ("next", "builtin", "next-restored"):
    folder = base / phase
    if not (folder / "state-after.txt").exists():
        continue
    state = (folder / "state-after.txt").read_text()
    item = {"provider": json.loads(state.splitlines()[0]), "apps": {}}
    for app in ("settings", "deepseek"):
        trials = []
        for n in (1, 2, 3):
            text = (folder / f"{app}-{n}.txt").read_text()
            timing = re.search(r"^TotalTime: (\d+)$", text, re.M)
            trials.append({"status_ok": "Status: ok" in text,
                           "total_time_ms": int(timing[1]) if timing else None,
                           "pid_present_after_3s": bool(re.search(r"^\d+(?: \d+)*$", text, re.M))})
        times = [t["total_time_ms"] for t in trials if t["total_time_ms"] is not None]
        item["apps"][app] = {"trials": trials, "median_ms": statistics.median(times) if times else None}
    live = folder / "logcat-live.txt"
    item["live_log_captured"] = live.exists()
    if live.exists():
        log = live.read_text(errors="replace")
        item["fatal_or_companion_error_lines"] = len(re.findall(r"Fatal signal \d|Abort message:|FATAL EXCEPTION:|failed to connectCompanion", log))
    hooks = folder / "settings-hooks.txt"
    item["settings_hook_seen"] = hooks.exists() and "Settings hooks registered" in hooks.read_text()
    result["phases"][phase] = item
print(json.dumps(result, indent=2, ensure_ascii=False))
