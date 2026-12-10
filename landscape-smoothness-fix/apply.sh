#!/system/bin/sh
# Applies a smoothness profile for Samsung Galaxy Tab S9 FE+ Wi-Fi (SM-X610).
# Profiles: max (949 MHz), balanced (845 MHz), eco (754 MHz), stock (restore defaults).

MODDIR="${0%/*}"
CONF="$MODDIR/profile.conf"
MALI_MIN="/sys/devices/platform/10300000.mali/dvfs_min_lock"
POL0_GOV="/sys/devices/system/cpu/cpufreq/policy0/scaling_governor"
POL4_GOV="/sys/devices/system/cpu/cpufreq/policy4/scaling_governor"
TOP_LAT="/dev/cpuctl/top-app/cpu.uclamp.latency_sensitive"
TOP_MIN="/dev/cpuctl/top-app/cpu.uclamp.min"
FG_LAT="/dev/cpuctl/foreground/cpu.uclamp.latency_sensitive"
FG_MIN="/dev/cpuctl/foreground/cpu.uclamp.min"

write_node() {
    [ -w "$1" ] && printf '%s' "$2" > "$1" 2>/dev/null
}

profile="$1"
if [ -z "$profile" ] && [ -f "$CONF" ]; then
    profile=$(tr -d ' \r\n' < "$CONF")
fi
case "$profile" in
    max|balanced|eco|stock) ;;
    *) profile="max" ;;
esac

if [ "$profile" = "stock" ]; then
    write_node "$MALI_MIN" "-1"
    write_node "$POL0_GOV" "energy_aware"
    write_node "$POL4_GOV" "energy_aware"
    write_node "$TOP_LAT" "0"
    write_node "$TOP_MIN" "0"
    write_node "$FG_LAT" "0"
    write_node "$FG_MIN" "0"
    printf '%s\n' "stock" > "$CONF"
    echo "Profile applied: stock (Mali DVFS default, energy_aware, uclamp 0)"
    exit 0
fi

case "$profile" in
    max)      gpu_floor="949000" ;;
    balanced) gpu_floor="845000" ;;
    eco)      gpu_floor="754000" ;;
esac

write_node "$MALI_MIN" "$gpu_floor"
write_node "$POL0_GOV" "schedutil"
write_node "$POL4_GOV" "schedutil"
write_node "$TOP_LAT" "1"
write_node "$TOP_MIN" "35"
write_node "$FG_LAT" "1"
write_node "$FG_MIN" "15"

# Lock steady 90Hz so animations do not drop to 30Hz/60Hz mid-swipe
settings put system min_refresh_rate 90.0 >/dev/null 2>&1
settings put system peak_refresh_rate 90.0 >/dev/null 2>&1

printf '%s\n' "$profile" > "$CONF"
echo "Profile applied: $profile (Mali floor ${gpu_floor} kHz, schedutil, uclamp 35/15, 90Hz)"
