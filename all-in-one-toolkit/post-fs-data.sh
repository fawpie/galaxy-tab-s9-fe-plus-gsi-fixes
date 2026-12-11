#!/system/bin/sh
# SM-X610 GSI All-in-One Toolkit - Early Boot (post-fs-data)
# 1. Bootloop & 20s Black Screen Fix: Move ro.sf.lcd_density -> qemu.sf.lcd_density
#    so /system/etc/init/vndk.rc:69 never SIGKILLs surfaceflinger at ~12.2s.
# 2. Dolby Codec XML Fix: Single-file RO bind-mount onto /vendor/etc/media_codecs_c2.xml
#    with exact vendor_configs_file SELinux label (safe with or without meta-overlayfs).

MODDIR="${0%/*}"
RESETPROP="/data/adb/ksu/bin/resetprop"
[ -x "$RESETPROP" ] || RESETPROP="resetprop"
LOG="/data/adb/fawpie_smx610_toolkit_boot.log"

# --- 1. Prevent vndk.rc:69 SurfaceFlinger kill ---
dpi="$($RESETPROP ro.sf.lcd_density 2>/dev/null)"
[ -z "$dpi" ] && dpi="340"
"$RESETPROP" -n qemu.sf.lcd_density "$dpi"
"$RESETPROP" -n -d ro.sf.lcd_density

# --- 2. Bind-mount media_codecs_c2.xml (Dolby AC-3/E-AC-3/Atmos/AC-4 decoders) ---
XML="$MODDIR/files/media_codecs_c2.xml"
TARGET="/vendor/etc/media_codecs_c2.xml"
xml_ok="0"
if [ -f "$XML" ] && [ -f "$TARGET" ]; then
    chown 0:0 "$XML" 2>/dev/null
    chmod 0644 "$XML" 2>/dev/null
    chcon u:object_r:vendor_configs_file:s0 "$XML" 2>/dev/null
    if mount -o bind "$XML" "$TARGET" 2>/dev/null; then
        mount -o remount,ro,bind "$TARGET" 2>/dev/null
        xml_ok="1"
    fi
fi

{
    echo "toolkit post-fs-data ok"
    echo "dpi=$dpi qemu=$($RESETPROP qemu.sf.lcd_density 2>/dev/null) ro=$($RESETPROP ro.sf.lcd_density 2>/dev/null)"
    echo "media_codecs_bind=$xml_ok"
} > "$LOG" 2>/dev/null
