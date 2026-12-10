#!/usr/bin/env python3
"""Build the reproducible TWRP flashable ZIP for SM-X610 A16+ SEPolicy fix."""

from __future__ import annotations

import hashlib
import time
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DIST_DIR = ROOT.parents[1] / "dist"
OUTPUT_ZIP = DIST_DIR / "SM-X610-A16-GSI-SEPolicy-Fix-TWRP-v1.0.0.zip"

FIXED_DATE_TIME = (2026, 12, 10, 0, 0, 0)


def normalize_lf(data: bytes) -> bytes:
    return data.replace(b"\r\n", b"\n")


def add_file(zf: zipfile.ZipFile, src: Path, arcname: str, executable: bool = False) -> None:
    raw = normalize_lf(src.read_bytes())
    info = zipfile.ZipInfo(arcname, date_time=FIXED_DATE_TIME)
    info.compress_type = zipfile.ZIP_DEFLATED
    mode = 0o100755 if executable else 0o100644
    info.external_attr = (mode & 0xFFFF) << 16
    zf.writestr(info, raw, compress_type=zipfile.ZIP_DEFLATED)


def main() -> int:
    DIST_DIR.mkdir(parents=True, exist_ok=True)
    update_binary = ROOT / "META-INF" / "com" / "google" / "android" / "update-binary"
    updater_script = ROOT / "META-INF" / "com" / "google" / "android" / "updater-script"

    with zipfile.ZipFile(OUTPUT_ZIP, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        add_file(zf, update_binary, "META-INF/com/google/android/update-binary", executable=True)
        add_file(zf, updater_script, "META-INF/com/google/android/updater-script", executable=False)

    with zipfile.ZipFile(OUTPUT_ZIP, "r") as zf:
        bad = zf.testzip()
        if bad is not None:
            raise RuntimeError(f"ZIP integrity check failed at {bad}")
        ub_data = zf.read("META-INF/com/google/android/update-binary")
        if b"\r\n" in ub_data:
            raise RuntimeError("CRLF detected in update-binary inside ZIP")

    sha256 = hashlib.sha256(OUTPUT_ZIP.read_bytes()).hexdigest()
    print(f"Built: {OUTPUT_ZIP}")
    print(f"Size : {OUTPUT_ZIP.stat().st_size} bytes")
    print(f"SHA256: {sha256}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
