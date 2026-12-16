"""Verify the actual signed APK before exposing it as a download artifact."""

import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import zipfile


def verify_certificate(output, expected):
    # Current build-tools label signers by scheme ("V3.0 Signer:"), while
    # older tools use numbered or SDK-range labels. Compare every certificate,
    # not public-key hashes or only the first matching signer.
    digests = {
        value.lower() for value in re.findall(
            r"^.*\bSigner\b.*\bcertificate SHA-256 digest:\s*([0-9a-f]{64})\s*$",
            output, re.MULTILINE | re.IGNORECASE,
        )
    }
    if digests != {expected.lower()}:
        raise ValueError("APK is not signed with the expected release certificate")


def main():
    root = Path(__file__).resolve().parent.parent
    version, build = re.search(
        r"^version: (\d+\.\d+\.\d+)\+(\d+)$",
        (root / "pubspec.yaml").read_text(),
        re.MULTILINE,
    ).groups()
    apk = root / "build/app/outputs/flutter-apk/app-release.apk"
    tools = Path(os.environ["ANDROID_HOME"]) / "build-tools"
    available = [p for p in tools.iterdir() if (p / "apksigner").is_file()]
    build_tools = max(available, key=lambda p: tuple(map(int, re.findall(r"\d+", p.name))))
    signed = subprocess.check_output(
        [str(build_tools / "apksigner"), "verify", "--verbose", "--print-certs", str(apk)],
        text=True,
    )
    signing = json.loads(os.environ["CAPTODO_ANDROID_SIGNING_JSON"])
    certificate = subprocess.check_output(
        ["keytool", "-exportcert", "-keystore", str(root / "android/signing/captodo-release.jks"),
         "-alias", signing["alias"], "-storepass:env", "CAPTODO_KEYSTORE_PASSWORD"],
        env={**os.environ, "CAPTODO_KEYSTORE_PASSWORD": signing["password"]},
    )
    expected = hashlib.sha256(certificate).hexdigest()
    verify_certificate(signed, expected)
    badging = subprocess.check_output([str(build_tools / "aapt"), "dump", "badging", str(apk)], text=True)
    metadata = dict(re.findall(r"(\w+)='([^']*)'", badging.splitlines()[0]))
    if metadata.get("name") != "com.pmofakher.captodo" or metadata.get("versionName") != version or metadata.get("versionCode") != build:
        raise ValueError("APK package/version does not match pubspec.yaml")
    with zipfile.ZipFile(apk) as archive:
        if archive.testzip() is not None:
            raise ValueError("APK ZIP integrity failure")
        for abi in ("arm64-v8a", "armeabi-v7a", "x86_64"):
            if f"lib/{abi}/libapp.so" not in archive.namelist():
                raise ValueError(f"Missing universal APK architecture: {abi}")
    output = root / "build/android-package"
    output.mkdir(parents=True, exist_ok=True)
    target = output / f"CAP-ToDo-{version}-Android.apk"
    shutil.copy2(apk, target)
    (output / "SHA256SUMS.txt").write_text(hashlib.sha256(target.read_bytes()).hexdigest() + "  " + target.name + "\n")
    (output / "ANDROID-SIGNING.txt").write_text(signed)
    shutil.copy2(root / "docs/ANDROID_BUILD.md", output / "READ-ME.md")
    print(f"Verified {target.name}: release signature, version {version}+{build}, package and all three ABIs.")


if __name__ == "__main__":
    main()
