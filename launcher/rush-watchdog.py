#!/usr/bin/env python3

import os
import signal
import subprocess
import sys
import time

TIMEOUT = 1200
GRACE = 15

if len(sys.argv) < 2:
    sys.exit(2)

child = None

def stop_group():
    if child is None:
        return

    try:
        os.killpg(child.pid, signal.SIGTERM)
    except ProcessLookupError:
        return

    deadline = time.monotonic() + GRACE

    while time.monotonic() < deadline:
        child.poll()
        try:
            os.killpg(child.pid, 0)
        except ProcessLookupError:
            return
        time.sleep(0.25)

    try:
        os.killpg(child.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass

    child.wait()

def interrupted(sig, frame):
    print("Rush Hour interrupted", flush=True)
    stop_group()
    sys.exit(128 + sig)

signal.signal(signal.SIGTERM, interrupted)
signal.signal(signal.SIGINT, interrupted)

try:
    child = subprocess.Popen(
        sys.argv[1:],
        start_new_session=True
    )

    rc = child.wait(timeout=TIMEOUT)
    sys.exit(rc if rc >= 0 else 128 - rc)

except subprocess.TimeoutExpired:
    print("Rush Hour watchdog: timeout", flush=True)
    stop_group()
    sys.exit(124)

except OSError as error:
    print(f"Rush Hour launch failed: {error}", flush=True)
    sys.exit(1)
