#!/usr/bin/env python3
"""Build flashable Magisk / KernelSU ZIP for SM-X610 GSI Media, Codec & Stability Fix."""
import os
import zipfile

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT_ZIP = os.path.join(os.path.dirname(ROOT), "dist", "galaxy-tab-s9-fe-plus-gsi-media-codec-fix-v1.0.0.zip")

INCLUDE = [
    "module.prop",
    "system.prop",
    "sepolicy.rule",
    "post-fs-data.sh",
    "service.sh",
    "files/media_codecs_c2.xml",
    "META-INF/com/google/android/update-binary",
    "META-INF/com/google/android/updater-script",
]

os.makedirs(os.path.dirname(OUT_ZIP), exist_ok=True)
with zipfile.ZipFile(OUT_ZIP, "w", zipfile.ZIP_DEFLATED) as zf:
    for rel in INCLUDE:
        full = os.path.join(ROOT, rel.replace("/", os.sep))
        zi = zipfile.ZipInfo(rel)
        zi.compress_type = zipfile.ZIP_DEFLATED
        zi.external_attr = (0o100755 if rel.endswith(".sh") or rel.endswith("update-binary") else 0o100644) << 16
        with open(full, "rb") as f:
            zf.writestr(zi, f.read())

print("Built:", OUT_ZIP, "bytes:", os.path.getsize(OUT_ZIP))
