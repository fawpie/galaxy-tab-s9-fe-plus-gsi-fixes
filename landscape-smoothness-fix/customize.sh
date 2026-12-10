#!/system/bin/sh
SKIPUNZIP=0

ui_print "**************************************************"
ui_print " Galaxy Tab S9 FE+ 90Hz & Landscape Smoothness Fix"
ui_print " by fawpie"
ui_print "**************************************************"

dev="$(getprop ro.product.vendor.device):$(getprop ro.product.device):$(getprop ro.product.model)"
case "$dev" in
    *gts9fepwifi*|*SM-X610*) ;;
    *) ui_print "! Warning: device ($dev) is not SM-X610 / gts9fepwifi." ;;
esac

if [ ! -e /sys/devices/platform/10300000.mali/dvfs_min_lock ]; then
    ui_print "! Warning: Mali DVFS node not found; check Exynos 1380 kernel."
fi

set_perm "$MODPATH/apply.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

[ -f "$MODPATH/profile.conf" ] || printf '%s\n' "max" > "$MODPATH/profile.conf"
ui_print "- Default profile: max (Mali 949 MHz floor, schedutil, uclamp 35/15, 90Hz)"
ui_print "- Use the module Action button to cycle: max -> balanced -> eco -> stock"
