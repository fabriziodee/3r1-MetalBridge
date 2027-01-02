#!/usr/bin/env python3

from pathlib import Path
from datetime import datetime
import json
import re
import sys

run = Path(sys.argv[1]).resolve()
rc = int(sys.argv[2])

logs = sorted(
    run.glob("*_benchmark.log"),
    key=lambda p: p.stat().st_mtime
)

report = {
    "schema": 1,
    "engine": "MetalBridge ARM64",
    "version": "0.7.0",
    "scenario": "rush-hour",
    "route_seconds": 150,
    "output": "1920x1080",
    "render_scale": 0.666667,
    "framegen": "off",
    "exit_code": rc,
    "valid": False,
    "comparable": False,
    "fps": None,
    "status": "failed"
}

def save():
    target = run / "result.json"
    temporary = run / "result.json.tmp"
    temporary.write_text(
        json.dumps(report, indent=2, allow_nan=False) + "\n"
    )
    temporary.replace(target)
    print(f"Result saved: {target}")

try:
    if not logs:
        raise ValueError("Benchmark log missing")

    log = logs[-1]
    report["log"] = log.name

    raw = log.read_text(errors="replace")
    raw = re.sub(r"\x1b\[[0-?]*[ -/]*[@-~]", "", raw)
    lines = raw.splitlines()

    def marker(name):
        for line in lines:
            if f"rush: measuring {name} frame=" in line:
                t = datetime.fromisoformat(
                    line.split()[0].replace("Z", "+00:00")
                )
                f = int(re.search(r"frame=(\d+)", line).group(1))
                return t, f
        raise ValueError(f"Missing marker: {name}")

    a, f1 = marker("begin")
    b, f2 = marker("end")

    duration = (b-a).total_seconds()
    frames = f2-f1

    if duration <= 0 or frames <= 0:
        raise ValueError("Invalid measurement window")

    fps = frames/duration

    polls = [
        int(x) for x in re.findall(
            r"real_input_polls=(\d+)", raw
        )
    ]

    events = [
        line for line in lines
        if re.match(r"\d{4}-\d{2}-\d{2}T", line)
    ]

    complete = any(
        re.search(r"victory_loader::rush:\s+rush: complete frame=\d+", line)
        for line in events
    )

    failed = any(
        re.search(r"victory_loader::rush:\s+rush: failed\b", line)
        for line in events
    )

    disturbances = [
        line for line in events
        if "Rush hour: route disturbance" in line
    ]

    valid = complete and not failed and rc == 0

    comparable = (
        valid
        and bool(polls)
        and max(polls) == 0
        and not disturbances
    )

    report["route_disturbances"] = len(disturbances)
    report["scenario_completed"] = complete
    report["scenario_failed"] = failed

    report.update({
        "valid": valid,
        "comparable": comparable,
        "status": (
            "failed" if not valid else
            "complete" if comparable else
            "disturbed" if polls else "unverified"
        ),
        "fps": round(fps, 4),
        "frames": frames,
        "wall_seconds": round(duration, 4),
        "frame_time_ms": round(1000/fps, 4),
        "real_input_polls": max(polls) if polls else None,
        "target_30_percent": round(fps/30*100, 2),
        "improvement_needed_percent": round(
            max(0, 30/fps-1)*100, 2
        )
    })

    print(f"Native FPS: {fps:.2f}")
    print(f"Frame time: {1000/fps:.2f} ms")
    print(f"Valid: {valid}")
    print(f"Comparable: {comparable}")

except Exception as error:
    report["error"] = str(error)
    print(f"Benchmark validation failed: {error}")

save()
sys.exit(0 if report["valid"] else 1)
