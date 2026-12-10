#!/system/bin/sh
MODDIR="${0%/*}"
LOG="/data/adb/fawpie_smx610_media_gsi_fix.log"

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ "$i" -lt 60 ]; do
  sleep 1
  i=$((i + 1))
done
sleep 3

{
  echo "=== fawpie_smx610_media_gsi_fix $(date) ==="

  # 1. Verify SBWC is disabled; fallback resetprop + C2 HAL restart if needed
  SBWC="$(getprop vendor.debug.c2.sbwc.enable)"
  if [ "$SBWC" != "false" ]; then
    resetprop vendor.debug.c2.sbwc.enable false 2>/dev/null || setprop vendor.debug.c2.sbwc.enable false
    stop android-hardware-media-c2-hal-1-2 2>/dev/null
    sleep 1
    start android-hardware-media-c2-hal-1-2 2>/dev/null
    echo "sbwc_fallback_applied -> $(getprop vendor.debug.c2.sbwc.enable)"
  else
    echo "sbwc_ok=false"
  fi

  # 2. Verify media_codecs_c2.xml bind mount
  if grep -q 'media_codecs_dolby_audio.xml' /vendor/etc/media_codecs_c2.xml 2>/dev/null; then
    echo "dolby_xml_ok=1 ($(ls -Z /vendor/etc/media_codecs_c2.xml 2>/dev/null))"
  else
    echo "dolby_xml_ok=0"
  fi

  # 3. Stop vaultkeeperd infinite 1s TEEgris crash loop on unlocked bootloader GSI
  stop vaultkeeper 2>/dev/null
  echo "vaultkeeper_state=$(getprop init.svc.vaultkeeper)"

  # 4. Balance vm.swappiness (stock vendor sets 130 -> thrashing 2GB zram on 8GB RAM)
  if [ -w /proc/sys/vm/swappiness ]; then
    echo 60 > /proc/sys/vm/swappiness
    echo "swappiness=$(cat /proc/sys/vm/swappiness)"
  fi
} > "$LOG" 2>&1
