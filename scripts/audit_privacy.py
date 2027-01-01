#!/usr/bin/env python3
"""Static runtime dependency, network, credential and privacy regression checks."""
import pathlib
import plistlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
# Apple system frameworks only. Combine observes saves of the local SwiftData store.
allowed_imports = {"Foundation", "SwiftUI", "SwiftData", "UIKit", "Observation", "AppIntents", "Combine"}
network = re.compile(r"\b(URLSession|URLRequest|NSURLConnection|URLProtocol|NWConnection|NWBrowser|WKWebView|WebKit|CFStream|socket|Alamofire|Firebase|Sentry)\b")
repository_link = 'if let url = URL(string: "https://github.com/xDraker/CalculadoraPorcentajes-iOS") {'
credential = re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----|\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})\b")
issues = []
runtime_count = 0
for directory in ("App", "Core", "Features"):
    for path in (ROOT / directory).rglob("*.swift"):
        runtime_count += 1
        for line in path.read_text().splitlines():
            imported = re.match(r"^\s*import\s+(\w+)", line)
            if imported and imported.group(1) not in allowed_imports:
                issues.append(f"Import no aprobado: {path.relative_to(ROOT)}")
            if network.search(line) or (re.search(r"https?://", line) and line.strip() != repository_link):
                issues.append(f"Posible acceso de red: {path.relative_to(ROOT)}")
            if re.search(r"cloudKitDatabase:", line) and "cloudKitDatabase: .none" not in line:
                issues.append(f"CloudKit distinto de none: {path.relative_to(ROOT)}")

project = (ROOT / "project.yml").read_text()
if re.search(r"^\s*packages\s*:|app-extension|CODE_SIGN_ENTITLEMENTS", project, re.MULTILINE):
    issues.append("Dependencia adicional, extensión o entitlement no previsto en project.yml")
history = (ROOT / "Core/Persistence/HistoryEntry.swift").read_text()
if "cloudKitDatabase: .none" not in history:
    issues.append("La persistencia no desactiva CloudKit explícitamente")

manifest = plistlib.loads((ROOT / "Resources/PrivacyInfo.xcprivacy").read_bytes())
if manifest != {
    "NSPrivacyTracking": False,
    "NSPrivacyTrackingDomains": [],
    "NSPrivacyCollectedDataTypes": [],
    "NSPrivacyAccessedAPITypes": [{
        "NSPrivacyAccessedAPIType": "NSPrivacyAccessedAPICategoryUserDefaults",
        "NSPrivacyAccessedAPITypeReasons": ["CA92.1"],
    }],
}:
    issues.append("Manifiesto de privacidad inesperado")

for item in subprocess.check_output(["git", "ls-files", "-z"], cwd=ROOT).decode().split("\0"):
    if not item or item == "scripts/audit_privacy.py":
        continue
    path = ROOT / item
    if path.suffix.lower() in {".p12", ".p8", ".cer", ".mobileprovision", ".provisionprofile", ".ipa", ".pem", ".key"}:
        issues.append(f"Archivo de credencial o producto versionado: {item}")
    if path.suffix.lower() in {".swift", ".py", ".yml", ".yaml", ".md", ".plist", ".xcprivacy", ".sh", ".json"}:
        if credential.search(path.read_text(errors="replace")):
            issues.append(f"Patrón de credencial detectado (contenido omitido): {item}")
if issues:
    sys.exit("\n".join(issues))
print(f"Auditoría estática: {runtime_count} fuentes Swift, sin APIs de red explícitas ni dependencias runtime externas; CloudKit none y manifiesto CA92.1 verificados.")
