# Galaxy Tab S9 FE+ GSI Media, Codec & Stability Fix (`SM-X610`)

A Magisk / KernelSU Next module for the **Samsung Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, Exynos 1380, Android 13 Vendor `X610XXU7CYE1`)** running an Android GSI.

It uses a single-file read-only `bind-mount` (`post-fs-data.sh`) with the exact `u:object_r:vendor_configs_file:s0` SELinux context rather than overlaying `/vendor/etc`, so on **KernelSU Next v3.4+** it works **with or without** `meta-overlayfs` and avoids `meta-overlayfs` mislabeling `/vendor/etc` as `vendor_file`.

---

## What It Fixes

### 1. Exynos C2 SBWC Video Freeze / "Broken Vinyl" Frame Loop (System-Wide)
* **Symptom:** On apps using HEVC / hardware decoding (especially TikTok, short-form feeds, and some H.264/HEVC streams), video frames freeze or repeatedly stutter back and forth across a few frames while audio plays normally. Rotating the screen forces a surface error (`queueBuffer failed: -19`), causing the app to fall back to software decoding (`ByteVC1_dec`) for that single video before breaking again on the next swipe.
* **Root cause:** `/vendor/build.prop` enables Samsung's proprietary **SBWC (Samsung Block-Wise Compression)** (`vendor.debug.c2.sbwc.enable=true`), causing `c2.exynos.*` decoders to output compressed `pixel-format=305` (`0x131`, `HAL_PIXEL_FORMAT_EXYNOS_YCbCr_420_SP_M_SBWC`) buffers that mismatch AOSP GSI's `SurfaceTexture` / GPU rendering pipeline.
* **Fix:** Sets `vendor.debug.c2.sbwc.enable=false` in `system.prop` (with a safety check in `service.sh`). Exynos MFC hardware decoders switch cleanly to standard uncompressed **`4:2:0 NV12`** output while keeping **100% hardware decoding/encoding acceleration** across all apps.

### 2. Missing Dolby Audio Decoders (`AC-3`, `E-AC-3`, `Atmos JOC`, `AC-4`)
* **Symptom:** AOSP GSIs report zero codecs for `audio/ac3`, `audio/eac3`, `audio/eac3-joc`, and `audio/ac4`, breaking audio in streaming/local media apps that expect native Dolby decoders.
* **Root cause:** Samsung's vendor already ships and loads `/vendor/lib64/libcodec2_soft_eac3dec.so` and `libcodec2_soft_ac4dec.so` inside `samsung.software.media.c2@1.0-service` (`default0`), but `/vendor/etc/media_codecs_c2.xml` does not `<Include href="media_codecs_dolby_audio.xml" />` (Samsung's One UI framework loads it separately).
* **Fix:** Bind-mounts `/vendor/etc/media_codecs_c2.xml` (read-only, `u:object_r:vendor_configs_file:s0`) with `<Include href="media_codecs_dolby_audio.xml" />` appended, unlocking native Dolby `AC-3`, `E-AC-3`, `E-AC-3 JOC` (Atmos), and `AC-4` system-wide.

### 3. `vaultkeeperd` 1-Second TrustZone Crash Loop (Background CPU / Wakeup Drain)
* **Symptom:** On unlocked-bootloader GSIs, TEEgris rejects `vaultkeeperd` every second (`VaultKeeper is closed today`), causing `init` to respawn it nonstop (8,500+ SELinux denials/day and 5+ minutes of TrustZone CPU across `tz_worker_thread/1..7`).
* **Fix:** Runs `stop vaultkeeper` cleanly in `service.sh` after boot.

### 4. `hal_thermal_default` SELinux Denial (Every 10 Seconds)
* **Symptom:** `vendor.samsung.hardware.thermal@1.0-service` logs an `avc: denied { read }` against `system_prop` every 10 seconds on its timer callback.
* **Fix:** Grants minimal read access via `sepolicy.rule`:
  ```text
  allow hal_thermal_default system_prop file { read open getattr map }
  ```

### 5. Aggressive Swap Thrashing (`vm.swappiness=130 -> 60`)
* **Symptom:** Stock Samsung vendor sets `vm.swappiness=130` on a 2 GB `zram0`, filling swap to ~97% even on 8 GB physical RAM.
* **Fix:** Sets `vm.swappiness=60` in `service.sh` for balanced RAM/zRAM behavior.

---

## Cold-Boot On-Device Verification (`SM-X610`, LineageOS 22.2 GSI)

Verified after a clean cold reboot (`sys.boot_completed=1`, `vendor.debug.c2.sbwc.enable=false`, `/vendor/etc/media_codecs_c2.xml` labeled `u:object_r:vendor_configs_file:s0`, **0** thermal/vaultkeeper/media SELinux denials):

| Codec | Component | Encode | Decode (Surface) | Decode (Buffer) | Result |
| --- | --- | :---: | :---: | :---: | :---: |
| **H.264 (AVC)** | `c2.exynos.h264.*` `[HW]` | PASS | PASS | PASS (`NV12`) | **PASS** |
| **HEVC (H.265)** | `c2.exynos.hevc.*` `[HW]` | PASS | PASS | PASS (`NV12`) | **PASS** |
| **VP8** | `c2.exynos.vp8.*` `[HW]` | PASS | PASS | PASS (`NV12`) | **PASS** |
| **VP9** | `c2.exynos.vp9.*` `[HW]` | PASS | PASS | PASS (`NV12`) | **PASS** |
| **AV1** | `c2.android.av1-dav1d` `[SW]` | PASS | PASS | PASS | **PASS** |
| **Dolby AC-3** | `c2.dolby.eac3.decoder` | — | — | `configure + start` | **PASS** |
| **Dolby E-AC-3** | `c2.dolby.eac3.decoder` | — | — | `configure + start` | **PASS** |
| **Dolby Atmos (`eac3-joc`)** | `c2.dolby.eac3.decoder` | — | — | `configure + start` | **PASS** |
| **Dolby AC-4** | `c2.dolby.ac4.decoder` | — | — | `configure + start` | **PASS** |
| **AAC / Opus / FLAC** | `c2.android.*` `[SW]` | PASS | — | PASS | **PASS** |

---

## Installation

1. Download `galaxy-tab-s9-fe-plus-gsi-media-codec-fix-v1.0.0.zip` from [Releases](https://github.com/fawpie/galaxy-tab-s9-fe-plus-gsi-fixes/releases/latest).
2. Flash in **KernelSU Next** or **Magisk** and reboot.
3. *(Optional)* Inspect `/data/adb/fawpie_smx610_media_gsi_fix.log` after boot to confirm `sbwc_ok=false`, `dolby_xml_ok=1`, `vaultkeeper_state=stopped`, and `swappiness=60`.

> **Compatibility note:** The bundled `files/media_codecs_c2.xml` is based on stock `SM-X610` Android 13 Vendor (`X610XXU7CYE1`). Do not flash it blindly on a different SoC/vendor without replacing `files/media_codecs_c2.xml` with your device's stock copy + `<Include href="media_codecs_dolby_audio.xml" />`.
