# Samsung Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`) — All-in-One GSI Toolkit & Fixes

Device-tested fixes, kernel/HAL workarounds, and an **All-in-One KernelSU / Magisk Toolkit with an 8-language WebUI** for running Android 15 / 16+ GSIs (LineageOS, crDroid, Evolution X, etc.) on the **Samsung Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, `gts9fepwifi`, Exynos 1380 `s5e8835`, Mali-G68 MP5)**.

> **Recommended:** Install the single **[SM-X610 GSI All-in-One Toolkit (`v1.2.0`)](https://github.com/fawpie/galaxy-tab-s9-fe-plus-gsi-fixes/releases/latest)** — it combines **all** runtime fixes, bootloop fixes, Dolby Atmos, 90 Hz smoothness, and Game Mode into **one module** with an interactive WebUI control panel. You no longer need to flash 5–6 separate modules.

---

## ⭐ All-in-One GSI Toolkit (`v1.2.0`) — Everything Included

Download **`galaxy-tab-s9-fe-plus-gsi-toolkit-v1.2.0.zip`** from **[Releases](https://github.com/fawpie/galaxy-tab-s9-fe-plus-gsi-fixes/releases/latest)** (source in [all-in-one-toolkit/](all-in-one-toolkit/)).

### 1. Always-On Core GSI Fixes (Automatic Every Boot)
| Fix | Problem Solved on `SM-X610` GSI | How It Works |
| --- | --- | --- |
| **Bootloop & 20s Black Screen Fix** | 20-second black screen after Samsung logo, missing boot animation, and `SurfaceFlinger` `SIGABRT` crashes | Moves `ro.sf.lcd_density` → `qemu.sf.lcd_density` in `post-fs-data` so TrebleDroid's `/system/etc/init/vndk.rc:69` never kills `SurfaceFlinger` mid-init (preserves exact `340 dpi` and shows boot animation immediately). |
| **Wi-Fi Boot Watchdog Panic Fix** | Random reboot/bootloop at ~38s (`CPU hard LOCKUP` in `wifi@1.0-service` during BT + Wi-Fi bring-up race) | Holds `vendor.wifi_hal_legacy` paused until `sys.boot_completed=1` (+3s settle) in `service.sh`, then starts Wi-Fi cleanly. |
| **TikTok / HEVC / H.264 Video Freeze Fix** | Video freezes and loops a few frames while audio keeps playing (Exynos C2 SBWC bug) | Sets `vendor.debug.c2.sbwc.enable=false` while keeping full Exynos MFC hardware video decoding. |
| **Dolby Audio Codecs** | Missing `AC-3`, `E-AC-3`, `Dolby Atmos (JOC)`, and `AC-4` surround sound in movies & streams | Single-file read-only bind-mount of patched `media_codecs_c2.xml` with exact `u:object_r:vendor_configs_file:s0` SELinux context. |
| **Adaptive Auto-Brightness** | Missing or broken automatic screen brightness slider on GSIs | Product RRO overlay (`FawpieAdaptiveBrightness.apk`) with a device-tested lux-to-backlight curve (`0 lux → 1`). |
| **Battery Drain & RAM Balance** | High idle drain & logs spam from Samsung `vaultkeeperd` crash loop + `hal_thermal` SELinux denials | Stops zombie `vaultkeeper` daemon, grants missing `hal_thermal_default` SEPolicy read rule, and sets `vm.swappiness=60`. |

### 2. Native Samsung Dolby Atmos (`DAX3` + AKG Hardware Offload)
* Unlocks the tablet's **real Samsung vendor Dolby Atmos DSP (`libswdap.so` / `DAX3_S_3.12.0.0_r1`)** natively on GSIs — no port apps or audio distortion.
* Switch profiles live from WebUI: **Dynamic**, **Movie**, **Music**, **Voice**, and **Game**.
* Optional **Auto Dolby Game Sound**: switches automatically to **Game** profile while playing and restores your usual profile when you exit.

### 3. Game Mode (Auto Mode + Manual Mode + Visual App Picker)
Built to keep heavy 3D games (Wild Rift, Mobile Legends, PUBG, Genshin, etc.) smooth and cool on Exynos 1380:
* **⚡ Event-Driven Auto Mode (`0%` CPU, zero polling):** Listens to Android's `wm_set_resumed_activity` event stream in kernel sleep (`00:00:00` CPU time). Launches Game Mode the instant you open a selected game and exits cleanly after a 3-second grace period when you leave.
* **✋ Manual Mode:** Zero background processes — toggle on/off anytime from WebUI or 1-tap **Action** button in KernelSU Next.
* **📱 Visual App Picker (No typing package names!):** Browse all installed games and user apps by their real app name with instant search and **Games / All User Apps** tabs, available in both Auto Mode and Manual Mode.
* **Localized Toast Notifications:** Shows a clean floating notification (*"Game Mode Active (60 Hz)"* / *"Game Mode Off (90 Hz)"*) in your chosen language when toggling.
* **🎮 Per-Game Resolution Scaling (16:10 aspect-preserving):** `Off (2560×1600)`, `0.85×`, `0.80×`, **`0.75× (1920×1200, -44% GPU load — Recommended)`**, `0.70× (-51%)`, `0.65× (-58%)`. Uses official Android 15 `cmd game` downscale — zero ban risk.
* **Screen Refresh Rate Lock:** Switch between **60 Hz** (eliminates 60 FPS frame-pacing stutter) and **90 Hz**; automatically restores **90 Hz** on exit.
* **Himax `HX83122A` Edge Touch & Corner Deadzone Fix:** Disables Samsung's hardware edge palm-rejection deadzone (`dead_zone_enable,0`, `set_grip_data`, `set_game_mode,1`) so your thumb joystick never drops near the bottom corners. Includes an optional **Extra Touch Sensitivity (Screen Protector)** toggle for thick tempered glass.
* **Optional USB Charging Pause (`batt_slate_mode`):** Stops USB charging while keeping **USB Ethernet tethering & ADB 100% active** — prevents charging heat and stops draining your phone's battery while tethered! (Toggleable in WebUI if you want to charge while gaming.)
* **CPU / Mali-G68 / Memory Bus Boost + 1-Tap AOT Speed Compiler:** Tightens `schedutil` response, Exynos `emstune` gaming boost, and MIF floor during gameplay; includes a 1-tap `cmd package compile -m speed` optimizer right below your Target Game selector.

### 4. Daily 90 Hz Landscape Smoothness & Extras
* **Smoothness Profiles:** **Max (`949 MHz`)**, **Balanced (`845 MHz`)**, **Eco (`754 MHz`)**, or **Stock** — eliminates landscape Recents & app drawer stutter (`42.7% → 0.63%` jank).
* **Hotspot Tethering Bypass (`TTL 65`):** Optional toggle if your carrier throttles hotspot data shared from your phone to the tablet.

### 5. Built-In 8-Language WebUI (Beginner-Friendly)
* Auto-detects your tablet's system language + manual language switcher: **English, Türkçe, Русский, 中文, Español, Português, Bahasa Indonesia, Deutsch**.
* Every setting includes a plain, everyday explanation underneath so anyone can configure it without needing technical knowledge.
* Live telemetry bar showing **Refresh Rate, GPU Floor, CPU/Battery Temps, and Battery / USB Charge status**.

---

## 🚀 Quick Installation

1. **KernelSU Next v3.4+ users:** First install **[meta-overlayfs](https://github.com/KernelSU-Modules-Repo/meta-overlayfs)** and reboot once so `/system/product/overlay` (Adaptive Brightness) can mount. *(Magisk users can skip this step.)*
2. If you previously installed any of the older individual modules (`auto-brightness-fix`, `landscape-smoothness-fix`, `media-codec-fix`, `hop_limit`), **remove them** to avoid duplicates.
3. Download **`galaxy-tab-s9-fe-plus-gsi-toolkit-v1.2.0.zip`** from **[Releases](https://github.com/fawpie/galaxy-tab-s9-fe-plus-gsi-fixes/releases/latest)**.
4. Flash in **KernelSU Next** or **Magisk Manager** and **Reboot**.
5. Open **KernelSU Next → Modules → SM-X610 GSI All-in-One Toolkit → WebUI** to customize everything! *(Magisk users can use KsuWebUI Standalone or tap Action for 1-tap Game Mode toggle.)*

---

## 📦 Standalone / Legacy Fixes & Android 16 Patcher

If you are flashing an **Android 16+ GSI** (which needs an offline image patch before first boot) or prefer standalone modules:

| Package | Purpose | Status | Link |
| --- | --- | --- | --- |
| **SM-X610 GSI All-in-One Toolkit** | Complete unified module + 8-language WebUI (everything above) | **Recommended** | [all-in-one-toolkit/](all-in-one-toolkit/) |
| **Android 16+ SEPolicy `genfscon` Fix** | Fixes immediate reboot-to-TWRP on Android 16+ GSIs (`plat_sepolicy.cil` vs `vendor_sepolicy.cil` `/bus/usb/devices` conflict) | Required for Android 16+ GSIs | [sepolicy-a16-fix/](sepolicy-a16-fix/) |
| **Media, Codec & Stability Fix** | Standalone SBWC + Dolby codecs + `vaultkeeper` + thermal fix | Included in All-in-One Toolkit | [media-codec-fix/](media-codec-fix/) |
| **90Hz & Landscape Smoothness Fix** | Standalone landscape animation smoothness module | Included in All-in-One Toolkit | [landscape-smoothness-fix/](landscape-smoothness-fix/) |
| **Adaptive Brightness Fix** | Standalone Adaptive Brightness RRO overlay | Included in All-in-One Toolkit | [auto-brightness-fix/](auto-brightness-fix/) |

Verify all downloads against `SHA256SUMS.txt` attached to **[Releases](https://github.com/fawpie/galaxy-tab-s9-fe-plus-gsi-fixes/releases/latest)**.

---

## 🧪 Tested Setups

| Component | Android 15 Setup (Daily Driver) | Android 16 Setup |
| --- | --- | --- |
| **Device** | Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, `gts9fepwifi`) | Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, `gts9fepwifi`) |
| **SoC / GPU** | Exynos 1380 (`s5e8835`) / Mali-G68 MP5 | Exynos 1380 (`s5e8835`) / Mali-G68 MP5 |
| **Vendor / Firmware** | `X610XXU7CYE1` (Android 13 vendor, `VNDK 33`) | `X610XXU7CYE1` (Android 13 vendor, `VNDK 33`) |
| **GSI** | LineageOS 22.2 (`GAPPS-EROFS`, 2026-01-05) | Evolution X 11.11 (`arm64-ab-GAPPS`, EXT4 + SEPolicy fix) |
| **Kernel / Root** | [Cherry Kernel](https://github.com/fawpie/cherry-kernel-sm-x610) (`5.15.153`) + KernelSU Next `v3.4.2` | [Cherry Kernel](https://github.com/fawpie/cherry-kernel-sm-x610) (`5.15.153`) + KernelSU Next `v3.4.2` |

---

## ⚙️ Recommended Post-Boot Treble Settings (`SM-X610`)

The `SM-X610` display is physically portrait (`1600×2560`, `90Hz / 60Hz / 30Hz`). After first boot:

1. **Lock 90Hz:** `Settings → Phh Treble Settings → Misc features → Force FPS` → **`1600x2560@90`**
2. **Fix landscape frame drops:** `Settings → Phh Treble Settings → Misc features → Disable HW overlays` → **Enabled**
3. **Wi-Fi on 5.15 kernel (Evolution X / some A16 GSIs):** `Settings → Phh Treble Settings → Misc features → Universal legacy-kernel BPF fallback` → **Disabled**
4. *(Optional)* Disable **Allow window-level blurs** in **Developer options** if notification shade pull-down feels heavy.

---

## 📝 Flashing Notes (`SM-X610`)

* Always use **`arm64` + `ab` (`b`)** GSI images (never `a-only` or `vndklite`).
* Standard bootloader `fastboot` does not exist on Samsung; flash GSIs via **`fastbootd`** (`adb reboot fastboot` from TWRP) or directly in TWRP.
* When moving from Stock One UI (encrypted `/data`), back up your data first and run **`Wipe → Format Data → yes`** in TWRP before the first GSI boot.
* **Do not force Vulkan RenderEngine (`skiavkthreaded` / `ro.hwui.use_vulkan=1`) on Android 16 GSIs:** Verified to bootloop on the `SM-X610` Mali-G68 (`r38p1`) Android 13 vendor blobs.

---

## ✅ Previously Unresolved Boot Issues — Now Solved!

Both chronic `SM-X610` GSI boot bugs previously listed here have been root-caused and fixed in **All-in-One Toolkit (`v1.2.0`)**:

1. **20-Second Black Screen & Missing Boot Animation (`SurfaceFlinger` `SIGABRT`):**
   * *Root cause:* `/system/etc/init/vndk.rc:69` triggers `on property:ro.sf.lcd_density=* → restart surfaceflinger` at `~12.2s` while `SurfaceFlinger` is initializing display 0, leaving Samsung's `vendor.hwcomposer-2-4` stuck in `mcd_drm_panel_disable` for ~20s.
   * *Fix (`post-fs-data.sh`):* Copies `ro.sf.lcd_density` (`340`) to `qemu.sf.lcd_density` and deletes `ro.sf.lcd_density` via `resetprop` at `~10.1s` so `vndk.rc:69` never fires. Result: instant boot animation at ~12s, zero `SurfaceFlinger` crashes, exact `340 dpi` preserved.
2. **Random Watchdog Reboot / Bootloop at ~38s (`DPON` Hard Lockup):**
   * *Root cause:* `/proc/reset_reason_extra_info` showed `PANIC: Watchdog detected hard LOCKUP [TASK STUCK task=wifi@1.0-servic]` caused by SCSC Maxwell Wi-Fi + Bluetooth HAL initializing concurrently during early boot.
   * *Fix (`service.sh`):* Keeps `vendor.wifi_hal_legacy` paused until `sys.boot_completed=1` (+3s settle), then brings Wi-Fi up cleanly. Result: fast ~25–28s clean boots with zero kernel panics.
