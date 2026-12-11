# SM-X610 GSI All-in-One Toolkit (`v1.2.0`)

Unified KernelSU Next / Magisk module with a native 8-language WebUI for the **Samsung Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, Exynos 1380)**.

## Architecture & Files

| File | Role |
| --- | --- |
| `post-fs-data.sh` | Early boot: fixes `vndk.rc:69` black-screen/SurfaceFlinger crash (`resetprop` `qemu.sf.lcd_density`) and RO bind-mounts `files/media_codecs_c2.xml` with `vendor_configs_file` SELinux label. |
| `service.sh` | Late boot: prevents SCSC Maxwell `wifi@1.0-service` CPU lockup during boot, stops `vaultkeeper`, sets `vm.swappiness=60`, and calls `toolkit.sh boot_apply`. |
| `toolkit.sh` | Unified backend for WebUI, `game_watcher.sh`, `action.sh`, `service.sh`, and `uninstall.sh`. |
| `game_watcher.sh` | Event-driven (`logcat -b events -T 1 -v raw -s wm_set_resumed_activity`) Auto Game Mode listener — blocks in kernel `read()` (`0%` CPU idle), includes 3-second exit grace timer. |
| `webroot/index.html` | Offline zero-dependency KernelSU WebUI with 8 languages (`auto/en/tr/ru/zh/es/pt/id/de`), plain-language setting descriptions, live telemetry, and visual App Picker modal. |
| `files/dolby_daemon.jar` | Tiny Java helper (`src/DolbyDaemon.java`) that attaches Samsung's native `libswdap.so` (`DAX3_S_3.12.0.0_r1`) audio effect to output mix `0` and switches AKG profiles `0..4`. |
| `files/toast_helper.jar` | Tiny Java helper (`src/ToastHelper.java`) run under `uid 1000` to show localized floating Android Toasts on Game Mode ON/OFF. |
| `files/app_list.jar` | Tiny Java helper (`src/AppListHelper.java`) that queries Android's `PackageManager` for human-readable app labels and game flags for the visual App Picker. |
| `files/media_codecs_c2.xml` | Patched vendor Codec2 XML enabling Samsung Dolby `AC-3`/`E-AC-3`/`Atmos`/`AC-4` decoders. |
| `system/product/overlay/FawpieAdaptiveBrightness.apk` | Product RRO overlay restoring Adaptive Auto-Brightness on GSI. |
| `system.prop` | Disables buggy Exynos C2 SBWC (`vendor.debug.c2.sbwc.enable=false`) to stop TikTok/HEVC video freezing while keeping HW decode. |
| `sepolicy.rule` | Fixes `hal_thermal_default` SELinux denial on `system_prop`. |
| `action.sh` | 1-tap Game Mode ON/OFF from KernelSU Next / Magisk module card. |
| `uninstall.sh` | Cleanly stops watcher/Dolby, restores stock clocks/touch/90Hz, and removes temp JARs. |

## CLI Usage (Optional, Root Shell)

```sh
TK=/data/adb/modules/fawpie_smx610_toolkit/toolkit.sh

sh "$TK" status              # JSON telemetry & config
sh "$TK" list_apps           # JSON installed user apps & games
sh "$TK" game on|off|toggle  # Manual Game Mode control
sh "$TK" auto_mode 1|0       # Enable/disable event-driven Auto Game Mode
sh "$TK" dolby on|off        # Enable/disable native Samsung Dolby Atmos
sh "$TK" dolby profile 0..4  # 0=Dynamic 1=Movie 2=Music 3=Voice 4=Game
sh "$TK" smoothness max|balanced|eco|stock
sh "$TK" ttl on|off          # Hotspot TTL=65 bypass
sh "$TK" aot <package>       # Compile app with AOT speed
```
