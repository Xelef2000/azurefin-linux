#!/usr/bin/env python3
"""Read clock/RTC evidence before and after a reboot, power-off, or suspend.

Run as root to include the Qualcomm UEFI offset. This never sets a clock,
changes NTP configuration, writes EFI variables, or initiates sleep/reboot.
"""

import datetime
import json
from pathlib import Path
import struct
import subprocess
import time


def read(path, binary=False):
    try:
        return path.read_bytes() if binary else path.read_text().strip()
    except OSError as error:
        return {"error": str(error)}


def command(*args):
    try:
        result = subprocess.run(args, capture_output=True, text=True, timeout=15)
        return {"status": result.returncode, "stdout": result.stdout,
                "stderr": result.stderr}
    except (OSError, subprocess.TimeoutExpired) as error:
        return {"error": str(error)}


state = {
    "utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "boot_id": read(Path("/proc/sys/kernel/random/boot_id")),
    "kernel": command("uname", "-r"),
    "rtc": {},
    "samples": [],
}
for rtc in sorted(Path("/sys/class/rtc").glob("rtc*")):
    state["rtc"][rtc.name] = {
        name: read(rtc / name) for name in ("name", "hctosys", "since_epoch")
    }
    state["rtc"][rtc.name]["device"] = str((rtc / "device").resolve())

efi_path = Path("/sys/firmware/efi/efivars/"
                "RTCInfo-882f8c2b-9646-435f-8de5-f208ff80c1bd")
efi = read(efi_path, binary=True)
if isinstance(efi, bytes):
    state["RTCInfo"] = {"hex": efi.hex(), "length": len(efi)}
    if len(efi) == 16:
        attributes, gps_offset = struct.unpack_from("<II", efi)
        state["RTCInfo"].update(attributes=attributes, offset_gps=gps_offset)
else:
    state["RTCInfo"] = efi

for sample in range(3):
    state["samples"].append({
        "realtime": time.time(),
        "monotonic": time.monotonic(),
        "boottime": time.clock_gettime(time.CLOCK_BOOTTIME),
        "rtc_epoch": {rtc.name: read(rtc / "since_epoch")
                      for rtc in sorted(Path("/sys/class/rtc").glob("rtc*"))},
    })
    if sample < 2:
        time.sleep(1)

state["tracking"] = command("chronyc", "tracking")
state["sources"] = command("chronyc", "-n", "sources", "-v")
state["kernel_log"] = command("journalctl", "-b", "-k", "--no-pager", "-o", "short-monotonic",
                              "--grep=rtc|timekeeping|clocksource|PM: suspend")
print(json.dumps(state, indent=2))
