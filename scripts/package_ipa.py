#!/usr/bin/env python3
"""Package and verify the device build; never sign it or publish a release."""
import hashlib
import os
import plistlib
import re
import stat
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parents[1]
APP = "Payload/Porcentajes.app"
VERSION = re.compile(r"^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$")
PREFIX = "CalculadoraPorcentajes-iOS-v"


def run_app_checks(app: Path):
    subprocess.run([sys.executable, str(ROOT / "scripts/verify_app.py"), str(app)], check=True)
    with (app / "Info.plist").open("rb") as file:
        info = plistlib.load(file)
    binary = app / info["CFBundleExecutable"]
    build = subprocess.check_output(["xcrun", "vtool", "-show-build", str(binary)], text=True)
    if not re.search(r"\bplatform\s+IOS\b", build, re.IGNORECASE) or re.search(r"\bIOSSIMULATOR\b", build, re.IGNORECASE):
        raise ValueError("El binario no corresponde al SDK iphoneos")
    if any(path.name in {"_CodeSignature", "embedded.mobileprovision", "embedded.provisionprofile"}
           for path in app.rglob("*")):
        raise ValueError("El paquete contiene una firma o un perfil de aprovisionamiento")
    signature = subprocess.run(["codesign", "-dv", str(app)], capture_output=True)
    if signature.returncode == 0:
        raise ValueError("La app está firmada; la compilación debe utilizar CODE_SIGNING_ALLOWED=NO")
    version = info["CFBundleShortVersionString"]
    if not VERSION.fullmatch(version):
        raise ValueError("Versión no canónica")
    return info


def validate_structure(archive: zipfile.ZipFile, filename: str):
    members = archive.infolist()
    names = set()
    for member in members:
        path = PurePosixPath(member.filename)
        if (
            path.is_absolute() or ".." in path.parts or "\\" in member.filename
            or not member.filename.startswith(APP + "/")
            or member.filename in names or stat.S_ISLNK(member.external_attr >> 16)
            or "_CodeSignature" in path.parts
            or path.name in {"embedded.mobileprovision", "embedded.provisionprofile"}
        ):
            raise ValueError(f"Entrada IPA inesperada: {member.filename}")
        names.add(member.filename)
    if archive.testzip() is not None:
        raise ValueError("CRC del ZIP inválido")
    info_path = APP + "/Info.plist"
    if info_path not in names:
        raise ValueError("El IPA no contiene Info.plist")
    info = plistlib.loads(archive.read(info_path))
    if info.get("CFBundleIdentifier") != "com.xdraker.porcentajes":
        raise ValueError("Bundle ID inesperado")
    if info.get("CFBundleSupportedPlatforms") != ["iPhoneOS"]:
        raise ValueError("El IPA debe contener un binario de dispositivo, no simulador")
    version = info.get("CFBundleShortVersionString", "")
    if not VERSION.fullmatch(version) or filename != PREFIX + version + ".ipa":
        raise ValueError("Versión o nombre del IPA incorrectos")
    executable = info.get("CFBundleExecutable")
    if not executable or "/" in executable or executable in {".", ".."}:
        raise ValueError("Nombre de ejecutable inválido")
    executable_path = APP + "/" + executable
    if executable_path not in names or not (archive.getinfo(executable_path).external_attr >> 16) & 0o111:
        raise ValueError("Ejecutable ausente o sin permisos de ejecución en el IPA")
    return info


def verify_ipa(path: Path):
    with zipfile.ZipFile(path) as archive:
        info = validate_structure(archive, path.name)
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            archive.extractall(root)
            # Restore Unix executable bits from the validated ZIP; tools inspect the extracted binary.
            for member in archive.infolist():
                target = root / member.filename
                if not member.is_dir():
                    target.chmod((member.external_attr >> 16) & 0o777)
            run_app_checks(root / APP)
    print(f"IPA verificado: {path.name}, dispositivo ARM64, {info['CFBundleIdentifier']}, sin firma.")


def package(app: Path, output: Path):
    if app.name != "Porcentajes.app" or not app.is_dir():
        raise ValueError("Se requiere el producto Porcentajes.app de Release-iphoneos")
    info = run_app_checks(app)
    output.mkdir(parents=True, exist_ok=True)
    path = output / (PREFIX + info["CFBundleShortVersionString"] + ".ipa")
    temp = output / (path.name + ".tmp")
    try:
        with zipfile.ZipFile(temp, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
            for file in sorted(app.rglob("*")):
                if file.is_symlink():
                    raise ValueError(f"No se permiten enlaces simbólicos: {file}")
                if file.is_file():
                    archive.write(file, APP + "/" + file.relative_to(app).as_posix())
        # Validate using the canonical filename before publishing the artifact locally.
        with zipfile.ZipFile(temp) as archive:
            validate_structure(archive, path.name)
        os.replace(temp, path)
        try:
            verify_ipa(path)
        except Exception:
            path.unlink(missing_ok=True)
            raise
        checksum = hashlib.sha256(path.read_bytes()).hexdigest()
        path.with_suffix(".ipa.sha256").write_text(f"{checksum}  {path.name}\n", encoding="ascii")
        print(f"SHA-256 {checksum}")
    finally:
        temp.unlink(missing_ok=True)


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "--verify":
        verify_ipa(Path(sys.argv[2]))
    elif len(sys.argv) == 3:
        package(Path(sys.argv[1]), Path(sys.argv[2]))
    else:
        sys.exit("Uso: package_ipa.py Porcentajes.app DIRECTORIO | --verify ARCHIVO.ipa")


if __name__ == "__main__":
    main()
