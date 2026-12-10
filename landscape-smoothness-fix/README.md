# Galaxy Tab S9 FE+ GSI 90Hz & Landscape Smoothness Fix (`SM-X610`)

A Magisk / KernelSU Next module that eliminates landscape 90Hz animation stutter (Recents, app switching, app drawer, and system-wide UI transitions) on the **Samsung Galaxy Tab S9 FE+ Wi-Fi (`SM-X610`, Exynos 1380)** running an Android GSI.

No `/system` overlay files are modified, so on **KernelSU Next v3.4+** this module works **with or without** `meta-overlayfs`.

## Root Cause

On stock Samsung One UI, Samsung's proprietary `EPIC` framework boosts the Mali-G68 GPU and Cortex-A78 big cores on every touch/interaction. On AOSP-based GSIs:

1. The `SM-X610` display panel is physically portrait (`1600x2560`, `ROTATION_0`). In landscape (`2560x1600`, `ROT_90`), Exynos HWC falls back to **`CLIENT` (GPU) composition** (`usesClientComposition=true`) to rotate layers.
2. Mali-G68 ships with `highspeed_load=94`, so without `EPIC` touch boosts it stays around `221–455 MHz` during UI swipes, causing `14–21 ms` GPU frame times (exceeding the `11.11 ms` 90Hz budget).
3. Samsung's `energy_aware` CPU governor leaves `policy4` (Cortex-A78 big cores) downclocked while `/dev/cpuctl/top-app/cpu.uclamp.latency_sensitive` and `uclamp.min` are `0`.
4. Without `min_refresh_rate=90.0`, LineageOS drops the panel to `30 Hz` 250–300 ms after touch release, causing mid-animation refresh-rate drops.

## Measured On-Device Benchmark (`SM-X610`, LineageOS 22.2, Landscape Recents)

Controlled test (`KEYCODE_HOME -> KEYCODE_APP_SWITCH -> 8x 220ms horizontal swipes` at `2560x1600`, measured with `dumpsys gfxinfo com.android.launcher3`):

| Configuration | Janky Frames | 50th Percentile | 90th Percentile | 50th GPU | 90th GPU | Idle GPU Clock |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Stock GSI defaults** | **42.73%** | 40 ms | 42 ms | 14 ms | 21 ms | `0 MHz` |
| `650 MHz` floor | 11.22% | 17 ms | 28 ms | 5 ms | 10 ms | `0 MHz` |
| `754 MHz` floor (`eco`) | 7.26% | 17 ms | 26 ms | 5 ms | 9 ms | `0 MHz` |
| `845 MHz` floor + `uclamp 35/15` (`balanced`) | 1.59% | 9 ms | 12 ms | 5 ms | 8 ms | `0 MHz` (`power_state=0`, `36°C`) |
| **`949 MHz` floor + `uclamp 35/15` (`max`, default)** | **0.63%** | **6 ms** | **8 ms** | **3 ms** | **5 ms** | **`0 MHz` (`power_state=0`, `37°C`)** |

Because Mali runtime power management (`pm_poweroff`, `gpu_poweroff_delay=50`) remains enabled, the GPU still powers completely off (`gpu_clock=0`, `power_state=0`) whenever the screen is static/idle.

## Profiles (Switchable via Module Action Button)

Tap the **Action** button on this module in KernelSU Next or Magisk to cycle profiles live without rebooting (the chosen profile persists across reboots):

| Profile | Mali DVFS Floor | CPU Governor | `uclamp` (`top-app` / `foreground`) | Display Hz |
| --- | :---: | :---: | :---: | :---: |
| **`max`** *(default)* | `949 MHz` | `schedutil` | `35` / `15` (`latency_sensitive=1`) | Locked `90 Hz` |
| **`balanced`** | `845 MHz` | `schedutil` | `35` / `15` (`latency_sensitive=1`) | Locked `90 Hz` |
| **`eco`** | `754 MHz` | `schedutil` | `35` / `15` (`latency_sensitive=1`) | Locked `90 Hz` |
| **`stock`** | `-1` (default) | `energy_aware` | `0` / `0` (`latency_sensitive=0`) | Unchanged |

## Installation

1. Download `galaxy-tab-s9-fe-plus-gsi-smoothness-v1.0.0.zip` from [Releases](https://github.com/fawpie/galaxy-tab-s9-fe-plus-gsi-fixes/releases/latest).
2. Flash in **KernelSU Next** or **Magisk** and reboot.
3. Optional: tap the module's **Action** button anytime to switch between `max`, `balanced`, `eco`, and `stock`.

Uninstalling the module automatically runs `uninstall.sh` to restore stock `dvfs_min_lock=-1`, `energy_aware`, and `uclamp=0`.
