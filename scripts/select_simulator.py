#!/usr/bin/env python3
"""Obtain one available iPhone UDID from the selected Xcode's simulator runtimes."""
import json
import subprocess
import sys

data = json.loads(subprocess.check_output(
    ["xcrun", "simctl", "list", "devices", "available", "-j"], text=True
))
candidates = []
for runtime, devices in data["devices"].items():
    if ".iOS-" not in runtime:
        continue
    version = tuple(map(int, runtime.split(".iOS-")[1].split("-")))
    if version[0] < 17:
        continue
    for device in devices:
        if device.get("isAvailable") and device["name"].startswith("iPhone"):
            candidates.append((version, device["name"] == "iPhone 17", device["name"], device["udid"]))
if not candidates:
    sys.exit("No hay simuladores iPhone disponibles para iOS 17 o superior.")
print(max(candidates)[3])
