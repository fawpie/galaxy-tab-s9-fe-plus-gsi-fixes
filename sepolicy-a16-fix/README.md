# Android 16+ GSI SELinux `genfscon` Bootloop Fix (`SM-X610`)

Fixes the boot-time SELinux policy compilation failure when running an **Android 16+ GSI** on top of the Samsung Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, `gts9fepwifi`) Android 13 (`VNDK 33`) vendor.

## Root Cause

During second-stage `init`, Android compiles the combined SELinux CIL policy from `/system` and `/vendor` using `secilc`. On Evolution X 11.11 (Android 16 QPR2) paired with Samsung `X610XXU7CYE1` (`vendor` Android 13 / `33.0`), `secilc` aborted with:

```text
Found conflicting genfscon rules
  at /vendor/etc/selinux/vendor_sepolicy.cil:1051
  at /system/etc/selinux/plat_sepolicy.cil:304
Failed to compile cildb: -1
```

* **Vendor (`vendor_sepolicy.cil:1051`):** `(genfscon sysfs "/bus/usb/devices" (u object_r sysfs_ss_writable ((s0) (s0))))`
* **GSI (`plat_sepolicy.cil:304`):** `(genfscon sysfs "/bus/usb/devices" (u object_r sysfs_usb ((s0) (s0))))`

Because SELinux policy compilation fails before Android userspace starts, `init` reboots immediately back into TWRP.

## Fix Mechanism (In-Place CIL Comment)

Both the TWRP ZIP and the PC patcher replace the conflicting `genfscon` line in `plat_sepolicy.cil` with an equal-length CIL comment (`;` followed by spaces). This keeps the exact byte length, file size, EXT4 inodes, extents, and `shared_blocks` intact.

> **EXT4 only:** EROFS system images are read-only compressed and cannot be patched in-place. Both tools detect EROFS and exit safely without modifying anything.

---

## Option A: Flash in TWRP (No PC Needed)

1. Download `SM-X610-A16-GSI-SEPolicy-Fix-TWRP-v1.0.0.zip` from [Releases](https://github.com/fawpie/galaxy-tab-s9-fe-plus-gsi-fixes/releases/latest).
2. Flash your **raw EXT4** Android 16+ GSI to `system` (via `fastbootd` or TWRP).
3. In TWRP, go to **Install** and flash `SM-X610-A16-GSI-SEPolicy-Fix-TWRP-v1.0.0.zip`.
   * The installer runs the GSI's own `secilc` against your mounted `vendor`, finds any conflicting `plat_sepolicy.cil` `genfscon` lines, patches them in-place through `/dev/block/by-name/super`, and re-runs `secilc` to verify `RC=0` (automatically rolling back if verification fails).
4. Reboot to System.

---

## Option B: Patch the `.img` on PC Before Flashing

Requires Python 3 (standard library only, no third-party packages).

```bash
# Preview matches without modifying the image
python patch_gsi_sepolicy.py --dry-run path/to/system.img

# Patch the default SM-X610 /bus/usb/devices rule
python patch_gsi_sepolicy.py path/to/system.img

# Optional: dynamically detect all genfscon conflicts against an extracted vendor_sepolicy.cil
python patch_gsi_sepolicy.py --vendor-cil path/to/vendor_sepolicy.cil path/to/system.img
```

If your GSI download is `.img.xz`, decompress it first. If it is an Android sparse image, convert it with `simg2img` before running the script.

---

## Validation

* **Verified on-device (`SM-X610`, `X610XXU7CYE1`):** Patching the 70-byte `(genfscon sysfs "/bus/usb/devices" (u object_r sysfs_usb ((s0) (s0))))` line in `EvoX-11.11-GSI_treble_arm64-ab-GAPPS-20260920.img` resolved the `secilc` error (`SECILC_RC=0`, `1.3M` compiled policy) and booted Evolution X 11.11 (Android 16 QPR2) cleanly on Cherry Kernel (`5.15.153`).
* **Packaged TWRP ZIP (`SM-X610-A16-GSI-SEPolicy-Fix-TWRP-v1.0.0.zip`):** Implements the same verified patch and `secilc` verification logic with automatic 8 KiB super-block rollback; verified locally for POSIX `sh -n` syntax and LF line endings, and awaits an on-device TWRP flash run on an unpatched EXT4 A16 GSI.
* **PC patcher (`patch_gsi_sepolicy.py`):** Verified with automated tests covering `--dry-run`, in-place EXT4 patching, idempotent re-runs, `--vendor-cil` conflict detection, and safe EROFS/Sparse rejection.
