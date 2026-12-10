#!/system/bin/sh
MODDIR="${0%/*}"
CONF="$MODDIR/profile.conf"

cur="max"
[ -f "$CONF" ] && cur=$(tr -d ' \r\n' < "$CONF")

case "$cur" in
    max)      next="balanced" ;;
    balanced) next="eco" ;;
    eco)      next="stock" ;;
    *)        next="max" ;;
esac

sh "$MODDIR/apply.sh" "$next"
