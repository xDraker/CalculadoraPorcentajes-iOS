#!/usr/bin/env python3
"""Verify an actual unsigned iphoneos app bundle."""
import plistlib
import re
import subprocess
import sys
from pathlib import Path

app = Path(sys.argv[1])
with (app / "Info.plist").open("rb") as f:
    info = plistlib.load(f)

spec = (Path(__file__).resolve().parents[1] / "project.yml").read_text()
def setting(key):
    match = re.search(rf'^\s+{key}:\s+"([^"]+)"\s*$', spec, re.MULTILINE)
    if not match:
        sys.exit(f"Configuración de versión ausente: {key}")
    return match.group(1)

expected = {
    "CFBundleIdentifier": "com.xdraker.porcentajes",
    "CFBundleDisplayName": "Porcentajes",
    "CFBundleShortVersionString": setting("MARKETING_VERSION"),
    "CFBundleVersion": setting("CURRENT_PROJECT_VERSION"),
    "MinimumOSVersion": "17.0",
}
for key, value in expected.items():
    if info.get(key) != value:
        sys.exit(f"{key}: esperado {value!r}; obtenido {info.get(key)!r}")
if sorted(info.get("UIDeviceFamily", [])) != [1, 2]:
    sys.exit("La app no declara compatibilidad con iPhone y iPad.")
if "iPhoneOS" not in info.get("CFBundleSupportedPlatforms", []):
    sys.exit("El paquete no fue compilado con iphoneos.")
if info.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {}).get("CFBundleIconName") != "AppIcon":
    sys.exit("El paquete no tiene el icono principal AppIcon compilado.")
exe = app / info["CFBundleExecutable"]
archs = subprocess.check_output(["xcrun", "lipo", "-archs", str(exe)], text=True).split()
if archs != ["arm64"]:
    sys.exit(f"Arquitectura inesperada: {archs}")
print("Identidad, versión, iOS mínimo, familias, plataforma y ARM64 verificados.")
