#!/system/bin/sh
ui_print "*********************************************"
ui_print "  SM-X610 GSI All-in-One Toolkit (v1.2.0)"
ui_print "  Galaxy Tab S9 FE+ Wi-Fi by fawpie"
ui_print "*********************************************"
ui_print "- Setting permissions..."
set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/toolkit.sh" 0 0 0755
set_perm "$MODPATH/game_watcher.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

# Preserve existing config.conf on upgrade if present
OLD_CONF="/data/adb/modules/fawpie_smx610_toolkit/config.conf"
if [ -f "$OLD_CONF" ]; then
    ui_print "- Preserving existing config.conf"
    cp "$OLD_CONF" "$MODPATH/config.conf"
fi

printf 'off\n' > "$MODPATH/game.state"
ui_print "- Installed! Open WebUI in KernelSU Next for full control,"
ui_print "  or tap Action for 1-tap Game Mode ON/OFF."
