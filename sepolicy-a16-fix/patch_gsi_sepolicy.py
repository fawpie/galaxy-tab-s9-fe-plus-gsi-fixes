#!/usr/bin/env python3
"""
In-place SELinux CIL genfscon conflict patcher for raw EXT4 Android GSI images.

On devices with an Android 13 (VNDK 33) Samsung vendor such as the Galaxy Tab
S9 FE+ Wi-Fi (SM-X610), Android 16+ GSIs can fail to compile SELinux policy at
boot because `plat_sepolicy.cil` defines `(genfscon sysfs "/bus/usb/devices" ...)`
with a different label than `vendor_sepolicy.cil`.

This tool replaces the conflicting `genfscon` line(s) in a raw EXT4 `.img` file
with an equal-length CIL comment (`;` followed by spaces), preserving the exact
file size, inodes, extents, and `shared_blocks` layout.
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path
from typing import Iterable

DEFAULT_SM_X610_RULE = b'(genfscon sysfs "/bus/usb/devices" (u object_r sysfs_usb ((s0) (s0))))'
EXT4_MAGIC_OFFSET = 1080
EXT4_MAGIC = b"\x53\xef"
EROFS_MAGIC_OFFSET = 1024
EROFS_MAGIC = b"\xe2\xe1\xf5\xe0"
SPARSE_MAGIC = b"\x3a\xff\x26\xed"

CHUNK_SIZE = 16 * 1024 * 1024
GENFSCON_RE = re.compile(rb'^\(genfscon\s+([^\s]+)\s+"([^"]+)"\s+(.+)\)\s*$', re.MULTILINE)


def inspect_image_format(path: Path) -> str:
    """Return 'ext4', 'erofs', 'sparse', or 'unknown' from image header bytes."""
    with path.open("rb") as f:
        header = f.read(2048)
    if len(header) >= 4 and header[0:4] == SPARSE_MAGIC:
        return "sparse"
    if len(header) >= EXT4_MAGIC_OFFSET + 2 and header[EXT4_MAGIC_OFFSET : EXT4_MAGIC_OFFSET + 2] == EXT4_MAGIC:
        return "ext4"
    if len(header) >= EROFS_MAGIC_OFFSET + 4 and header[EROFS_MAGIC_OFFSET : EROFS_MAGIC_OFFSET + 4] == EROFS_MAGIC:
        return "erofs"
    return "unknown"


def find_exact_occurrences(path: Path, needle: bytes) -> list[int]:
    """Return all byte offsets where `needle` appears as a full line."""
    hits: list[int] = []
    overlap = len(needle) + 2
    with path.open("rb") as f:
        pos = 0
        prev = b""
        while True:
            data = f.read(CHUNK_SIZE)
            if not data:
                break
            buf = prev + data
            base = pos - len(prev)
            idx = 0
            while True:
                found = buf.find(needle, idx)
                if found == -1:
                    break
                abs_off = base + found
                end_pos = found + len(needle)
                if end_pos < len(buf):
                    prev_ok = found == 0 or buf[found - 1 : found] in (b"\n", b"\x00")
                    next_ok = buf[end_pos : end_pos + 1] == b"\n"
                    if prev_ok and next_ok and abs_off not in hits:
                        hits.append(abs_off)
                idx = found + 1
            prev = buf[-overlap:] if len(buf) >= overlap else buf
            pos += len(data)
    return hits


def parse_vendor_genfscon(vendor_cil: Path) -> dict[tuple[bytes, bytes], bytes]:
    """Extract `(fs, path) -> full_line` mappings from vendor_sepolicy.cil."""
    raw = vendor_cil.read_bytes()
    result: dict[tuple[bytes, bytes], bytes] = {}
    for match in GENFSCON_RE.finditer(raw):
        fs_name, path_val = match.group(1), match.group(2)
        result[(fs_name, path_val)] = match.group(0).rstrip(b"\r\n")
    return result


def find_vendor_conflicts(path: Path, vendor_map: dict[tuple[bytes, bytes], bytes]) -> list[tuple[int, bytes]]:
    """Scan raw EXT4 image for `genfscon` lines that conflict with vendor_map."""
    conflicts: list[tuple[int, bytes]] = []
    seen_offsets: set[int] = set()
    overlap = 512
    line_re = re.compile(rb'\(genfscon\s+([^\s]+)\s+"([^"]+)"\s+[^\r\n]+\)')

    with path.open("rb") as f:
        pos = 0
        prev = b""
        while True:
            data = f.read(CHUNK_SIZE)
            if not data:
                break
            buf = prev + data
            base = pos - len(prev)
            for match in line_re.finditer(buf):
                abs_off = base + match.start()
                if abs_off in seen_offsets:
                    continue
                key = (match.group(1), match.group(2))
                if key not in vendor_map:
                    continue
                line = match.group(0)
                end_idx = match.end()
                if end_idx >= len(buf) or buf[end_idx : end_idx + 1] != b"\n":
                    continue
                if line != vendor_map[key]:
                    seen_offsets.add(abs_off)
                    conflicts.append((abs_off, line))
            prev = buf[-overlap:] if len(buf) >= overlap else buf
            pos += len(data)
    return conflicts


def patch_offsets(path: Path, targets: Iterable[tuple[int, bytes]], dry_run: bool) -> int:
    """Replace each `(offset, line_bytes)` in-place with `;` + spaces."""
    target_list = list(targets)
    if not target_list:
        return 0

    mode = "rb" if dry_run else "r+b"
    patched = 0
    with path.open(mode) as f:
        for offset, line in target_list:
            f.seek(offset)
            current = f.read(len(line) + 1)
            if len(current) != len(line) + 1 or current[: len(line)] != line or current[len(line) :] != b"\n":
                raise RuntimeError(f"Verification mismatch at offset {offset}: {current!r}")
            replacement = b";" + b" " * (len(line) - 1)
            if dry_run:
                print(f"[DRY-RUN] Would patch offset {offset} ({len(line)} bytes): {line.decode('utf-8', 'replace')}")
            else:
                f.seek(offset)
                f.write(replacement)
                f.flush()
                f.seek(offset)
                verify = f.read(len(line) + 1)
                if verify != replacement + b"\n":
                    raise RuntimeError(f"Post-write verification failed at offset {offset}")
                print(f"[PATCHED] Offset {offset} ({len(line)} bytes): {line.decode('utf-8', 'replace')}")
            patched += 1
        if not dry_run:
            os.fsync(f.fileno())
    return patched


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Patch conflicting SELinux genfscon rules in a raw EXT4 Android GSI image."
    )
    parser.add_argument("image", type=Path, help="Path to raw EXT4 system.img")
    parser.add_argument(
        "--rule",
        action="append",
        default=[],
        help="Exact CIL genfscon line to comment out (repeatable). Defaults to the SM-X610 /bus/usb/devices rule.",
    )
    parser.add_argument(
        "--vendor-cil",
        type=Path,
        default=None,
        help="Optional vendor_sepolicy.cil path to detect all conflicting genfscon rules dynamically.",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Report matches without modifying the image file.",
    )
    args = parser.parse_args(argv)

    img_path: Path = args.image
    if not img_path.is_file():
        print(f"Error: file not found: {img_path}", file=sys.stderr)
        return 1

    fmt = inspect_image_format(img_path)
    if fmt == "erofs":
        print(
            "Error: EROFS image detected. EROFS is read-only compressed and cannot be patched in-place; "
            "use an EXT4 GSI build or rebuild the image.",
            file=sys.stderr,
        )
        return 2
    if fmt == "sparse":
        print(
            "Error: Android sparse image detected. Convert it to raw EXT4 first with `simg2img`.",
            file=sys.stderr,
        )
        return 2
    if fmt != "ext4":
        print("Error: unrecognized image format (expected raw EXT4).", file=sys.stderr)
        return 2

    size_before = img_path.stat().st_size
    targets: list[tuple[int, bytes]] = []

    if args.vendor_cil is not None:
        if not args.vendor_cil.is_file():
            print(f"Error: vendor CIL file not found: {args.vendor_cil}", file=sys.stderr)
            return 1
        vendor_map = parse_vendor_genfscon(args.vendor_cil)
        targets.extend(find_vendor_conflicts(img_path, vendor_map))
    else:
        rules = [r.encode("utf-8") for r in args.rule] if args.rule else [DEFAULT_SM_X610_RULE]
        for rule in rules:
            for off in find_exact_occurrences(img_path, rule):
                targets.append((off, rule))

    if not targets:
        print("No matching conflicting genfscon rules found (already patched or not present).")
        return 0

    count = patch_offsets(img_path, targets, dry_run=args.dry_run)
    size_after = img_path.stat().st_size
    if size_before != size_after:
        print(f"Error: image size changed ({size_before} -> {size_after})!", file=sys.stderr)
        return 1

    action = "matched" if args.dry_run else "patched"
    print(f"Done: {count} rule(s) {action}; image size preserved ({size_after} bytes).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
