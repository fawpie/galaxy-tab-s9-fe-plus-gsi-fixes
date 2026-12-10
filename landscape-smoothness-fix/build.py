#!/usr/bin/env python3
"""Build the reproducible Magisk / KernelSU Next ZIP for SM-X610 Smoothness Fix."""

from __future__ import annotations

import hashlib
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DIST_DIR = ROOT.parent / "dist"
OUTPUT_ZIP = DIST_DIR / "galaxy-tab-s9-fe-plus-gsi-smoothness-v1.0.0.zip"
FIXED_DATE_TIME = (2026, 12, 10, 0, 0, 0)

FILES = [
    ("module.prop", False),
    ("customize.sh", True),
    ("apply.sh", True),
    ("service.sh", True),
    ("action.sh", True),
    ("uninstall.sh", True),
]


def add_lf_file(zf: zipfile.ZipFile, src: Path, arcname: str, executable: bool) -> None:
    raw = src.read_bytes().replace(b"\r\n", b"\n")
    info = zipfile.ZipInfo(arcname, date_time=FIXED_DATE_TIME)
    info.compress_type = zipfile.ZIP_DEFLATED
    mode = 0o100755 if executable else 0o100644
    info.external_attr = (mode & 0xFFFF) << 16
    zf.writestr(info, raw, compress_type=zipfile.ZIP_DEFLATED)


def main() -> int:
    DIST_DIR.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(OUTPUT_ZIP, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for name, exe in FILES:
            add_lf_file(zf, ROOT / name, name, executable=exe)

    with zipfile.ZipFile(OUTPUT_ZIP, "r") as zf:
        bad = zf.testzip()
        if bad is not None:
            raise RuntimeError(f"ZIP integrity check failed at {bad}")
        for name, _ in FILES:
            if b"\r\n" in zf.read(name):
                raise RuntimeError(f"CRLF detected in {name}")

    sha256 = hashlib.sha256(OUTPUT_ZIP.read_bytes()).hexdigest()
    print(f"Built: {OUTPUT_ZIP}")
    print(f"Size : {OUTPUT_ZIP.stat().st_size} bytes")
    print(f"SHA256: {sha256}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
