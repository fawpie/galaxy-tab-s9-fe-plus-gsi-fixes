#!/system/bin/sh
# SM-X610 GSI All-in-One Toolkit - Late Boot (service.sh)
# 1. Wi-Fi Boot Panic Guard: Holds vendor.wifi_hal_legacy stopped until sys.boot_completed=1
#    so SCSC Maxwell Wi-Fi bring-up never races with Bluetooth & triggers CPU hard lockup.
# 2. Core System Fixes: Stop Samsung vaultkeeper zombie daemon, tune vm.swappiness=60.
# 3. Toolkit Runtime Apply: Smoothness, TTL=65, Dolby Atmos daemon, Auto Game Mode watcher.

MODDIR="${0%/*}"
LOG="/data/adb/fawpie_smx610_toolkit_boot.log"

# --- 1. Wi-Fi Boot Panic Guard (poll every 0.2s, max 60s) ---
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ "$i" -lt 300 ]; do
    if [ "$(getprop init.svc.vendor.wifi_hal_legacy)" = "running" ]; then
        stop vendor.wifi_hal_legacy 2>/dev/null
    fi
    sleep 0.2
    i=$((i + 1))
done

# Give Bluetooth & Audio HAL 3s to settle after boot_completed before starting Wi-Fi HAL
sleep 3
start vendor.wifi_hal_legacy 2>/dev/null
sleep 1
wifi_saved="$(settings get global wifi_on 2>/dev/null)"
if [ "$wifi_saved" = "1" ] || [ "$wifi_saved" = "2" ]; then
    svc wifi enable >/dev/null 2>&1
fi

# --- 2. Core System Fixes ---
stop vaultkeeper 2>/dev/null
echo 60 > /proc/sys/vm/swappiness 2>/dev/null

# --- 3. Apply Toolkit Runtime Settings ---
if [ -f "$MODDIR/toolkit.sh" ]; then
    sh "$MODDIR/toolkit.sh" boot_apply >/dev/null 2>&1
fi

{
    echo "toolkit service.sh ok (wait_ticks=$i wifi_saved=$wifi_saved)"
    echo "vaultkeeper=$(getprop init.svc.vaultkeeper 2>/dev/null) swappiness=$(cat /proc/sys/vm/swappiness 2>/dev/null)"
} >> "$LOG" 2>/dev/null
