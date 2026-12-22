#!/usr/bin/env python3
"""Check default and appearance variants without any third-party library."""
import json
import struct
from pathlib import Path

root = Path(__file__).resolve().parents[1] / "Resources/Assets.xcassets/AppIcon.appiconset"
metadata = json.loads((root / "Contents.json").read_text())
expected = {"AppIcon.png": 2, "AppIconDark.png": 6, "AppIconTinted.png": 2}
assert set(expected) == {image["filename"] for image in metadata["images"]}
for filename, color_type in expected.items():
    data = (root / filename).read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n" and data[12:16] == b"IHDR", filename
    width, height, depth, mode = struct.unpack(">IIBB", data[16:26])
    assert (width, height, depth, mode) == (1024, 1024, 8, color_type), filename
    if filename == "AppIcon.png":
        assert b"tRNS" not in data, "Default icon must not contain transparency"
print("Iconos 1024 × 1024: principal RGB opaco, oscuro RGBA y tintado RGB.")
