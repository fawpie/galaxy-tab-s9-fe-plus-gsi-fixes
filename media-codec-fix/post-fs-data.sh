#!/system/bin/sh
MODDIR="${0%/*}"
XML="$MODDIR/files/media_codecs_c2.xml"
TARGET="/vendor/etc/media_codecs_c2.xml"

# Bind-mount ONLY media_codecs_c2.xml with exact vendor_configs_file SELinux label
# Avoids overlaying /vendor/etc via meta-overlayfs (which mislabels /vendor/etc as vendor_file)
if [ -f "$XML" ] && [ -f "$TARGET" ]; then
  chown 0:0 "$XML" 2>/dev/null
  chmod 0644 "$XML" 2>/dev/null
  chcon u:object_r:vendor_configs_file:s0 "$XML" 2>/dev/null
  mount -o bind "$XML" "$TARGET" 2>/dev/null
  mount -o remount,ro,bind "$TARGET" 2>/dev/null
fi
