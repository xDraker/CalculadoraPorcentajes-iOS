#!/usr/bin/env python3
"""Obtain one available iPhone or iPad UDID from the selected Xcode's simulator runtimes."""
import json
import subprocess
import sys

family = sys.argv[1] if len(sys.argv) > 1 else "iPhone"
if family not in {"iPhone", "iPad"}:
    sys.exit("Familia de simulador inválida")
preferred = {"iPhone": "iPhone 17", "iPad": "iPad (A16)"}[family]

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
        if device.get("isAvailable") and device["name"].startswith(family):
            candidates.append((version, device["name"] == preferred, device["name"], device["udid"]))
if not candidates:
    sys.exit(f"No hay simuladores {family} disponibles para iOS 17 o superior.")
print(max(candidates)[3])
