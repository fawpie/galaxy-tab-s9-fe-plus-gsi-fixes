#!/system/bin/sh
MODDIR="${0%/*}"
[ -f "$MODDIR/toolkit.sh" ] && sh "$MODDIR/toolkit.sh" cleanup >/dev/null 2>&1
