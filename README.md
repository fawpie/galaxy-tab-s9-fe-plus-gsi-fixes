# Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`) GSI Fixes

A collection of device-tested fixes, patches, and Treble configuration notes for running Android 15 / 16+ GSIs on the **Samsung Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, `gts9fepwifi`)**.

## Included Fixes

| Fix | Purpose | Format | Link |
| --- | --- | --- | --- |
| **90Hz & Landscape Smoothness Fix** | Fixes landscape Recents / drawer / UI animation stutter (`42.7% -> 0.63%` jank, `40 ms -> 6 ms`) via Mali-G68 DVFS floor, `schedutil`, `uclamp`, and 90Hz lock | Magisk / KernelSU module (with Action profile toggle) | [landscape-smoothness-fix/](landscape-smoothness-fix/) |
| **Android 16+ SEPolicy `genfscon` Fix** | Fixes immediate reboot-to-TWRP caused by `plat_sepolicy.cil` vs `vendor_sepolicy.cil` `/bus/usb/devices` conflict | TWRP ZIP & Python PC patcher (EXT4) | [sepolicy-a16-fix/](sepolicy-a16-fix/) |
| **Adaptive Brightness Fix** | Enables Android Adaptive brightness with a device-tested lux-to-backlight curve (`0 lux -> 1`) | Magisk / KernelSU module | [auto-brightness-fix/](auto-brightness-fix/) |

Download prebuilt packages from [Releases](https://github.com/fawpie/galaxy-tab-s9-fe-plus-gsi-fixes/releases/latest) and verify checksums against `SHA256SUMS.txt`.

---

## Tested Setups

| Component | Android 15 Setup | Android 16 Setup |
| --- | --- | --- |
| **Tablet** | Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, `gts9fepwifi`) | Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, `gts9fepwifi`) |
| **Vendor / Firmware** | `X610XXU7CYE1` (Android 13 vendor, `VNDK 33`) | `X610XXU7CYE1` (Android 13 vendor, `VNDK 33`) |
| **GSI** | LineageOS 22.2 (`GAPPS-EROFS`, 2026-01-05) | Evolution X 11.11 (`arm64-ab-GAPPS`, 2026-09-20, EXT4 + SEPolicy fix) |
| **Kernel / Root** | Cherry Kernel / Magisk 31.1 | [Cherry Kernel](https://github.com/fawpie/cherry-kernel-sm-x610) (`5.15.153`, KernelSU Next 3.4.2) |

---

## Recommended Post-Boot Treble Settings (`SM-X610`)

The `SM-X610` panel is physically portrait (`1600x2560`, `90Hz / 60Hz / 30Hz`). On TrebleDroid-based GSIs (such as Evolution X 11.11), apply these settings after first boot for smooth landscape animations and working Wi-Fi:

1. **Lock 90Hz:** `Settings -> Phh Treble Settings -> Misc features -> Force FPS` -> **`1600x2560@90`**
2. **Fix landscape frame drops:** `Settings -> Phh Treble Settings -> Misc features -> Disable HW overlays` -> **Enabled**
3. **Wi-Fi / internet on 5.15 kernel (Evolution X):** `Settings -> Phh Treble Settings -> Misc features -> Universal legacy-kernel BPF fallback` -> **Disabled**
4. *(Optional)* If you still notice minor stutter when pulling down the shade in landscape, toggle off **Allow window-level blurs** in **Developer options**.

---

## Flashing Notes (`SM-X610`)

* Always use **`arm64` + `ab` (`b`)** GSI images (never `a-only` or `vndklite`).
* Standard bootloader `fastboot` does not work on Samsung; flash GSIs via **`fastbootd`** (`adb reboot fastboot` from TWRP) or TWRP.
* When migrating from One UI (encrypted `/data`), back up personal files first and run **`Wipe -> Format Data -> yes`** in TWRP before the first GSI boot.
* **KernelSU Next v3.4+ users:** Install a mounting metamodule such as [meta-overlayfs](https://github.com/KernelSU-Modules-Repo/meta-overlayfs) and reboot once **before** installing `auto-brightness-fix`, otherwise `/system/product/overlay` modules will not be mounted.
