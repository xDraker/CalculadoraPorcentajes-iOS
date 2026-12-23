#!/usr/bin/env python3
import io
import plistlib
import unittest
import zipfile

from package_ipa import APP, PREFIX, validate_structure


class PackageStructureTests(unittest.TestCase):
    def sample(self, platform="iPhoneOS", extra=None, executable=True, version="1.0.0"):
        stream = io.BytesIO()
        with zipfile.ZipFile(stream, "w") as archive:
            archive.writestr(APP + "/Info.plist", plistlib.dumps({
                "CFBundleIdentifier": "com.xdraker.porcentajes",
                "CFBundleSupportedPlatforms": [platform],
                "CFBundleShortVersionString": version,
                "CFBundleExecutable": "Porcentajes",
            }))
            if executable:
                entry = zipfile.ZipInfo(APP + "/Porcentajes")
                entry.create_system = 3
                entry.external_attr = 0o100755 << 16
                archive.writestr(entry, b"test fixture, not Mach-O")
            if extra:
                archive.writestr(extra, "unexpected")
        stream.seek(0)
        return zipfile.ZipFile(stream)

    def test_valid_structure(self):
        with self.sample() as archive:
            self.assertEqual(validate_structure(archive, PREFIX + "1.0.0.ipa")["CFBundleExecutable"], "Porcentajes")

    def test_reject_simulator_signature_unsafe_path_and_missing_binary(self):
        for args in [{"platform": "iPhoneSimulator"},
                     {"extra": APP + "/_CodeSignature/CodeResources"},
                     {"extra": APP + "/embedded.mobileprovision"},
                     {"extra": APP + "/../../../escape"},
                     {"extra": "Other.app/info"}, {"executable": False}]:
            with self.subTest(args=args), self.sample(**args) as archive, self.assertRaises(ValueError):
                validate_structure(archive, PREFIX + "1.0.0.ipa")

    def test_updated_version(self):
        with self.sample(version="1.1.0") as archive:
            self.assertEqual(validate_structure(archive, PREFIX + "1.1.0.ipa")["CFBundleShortVersionString"], "1.1.0")
        with self.sample(version="1.1.0") as archive, self.assertRaises(ValueError):
            validate_structure(archive, PREFIX + "1.0.0.ipa")

    def test_reject_wrong_version(self):
        with self.sample() as archive, self.assertRaises(ValueError):
            validate_structure(archive, PREFIX + "0.9.0.ipa")


if __name__ == "__main__":
    unittest.main()
