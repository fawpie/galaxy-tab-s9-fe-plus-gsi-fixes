#!/system/bin/sh
# Event-driven (zero-polling) Auto Game Mode watcher for SM-X610 GSI Toolkit
# Blocks in kernel read() on `logcat -b events -s wm_set_resumed_activity` -> 0.0% CPU while idle or gaming.

MODDIR="${0%/*}"
CONF="$MODDIR/config.conf"
GAME_STATE="$MODDIR/game.state"
OFF_PID="$MODDIR/watcher_off.pid"
ACTIVE_PKG_FILE="$MODDIR/game_active.pkg"

cancel_pending_off() {
    if [ -f "$OFF_PID" ]; then
        p=$(cat "$OFF_PID" 2>/dev/null)
        [ -n "$p" ] && kill "$p" 2>/dev/null
        rm -f "$OFF_PID"
    fi
}

is_selected_game() {
    pkg="$1"
    [ -z "$pkg" ] && return 1
    list=""
    [ -f "$CONF" ] && list=$(grep '^GAME_AUTO_LIST=' "$CONF" 2>/dev/null | head -n 1 | cut -d= -f2-)
    case ",$list," in
        *",$pkg,"*) return 0 ;;
        *) return 1 ;;
    esac
}

# Ignore transient system overlays (permission dialogs, volume, IME, SystemUI)
is_ignored_pkg() {
    case "$1" in
        com.android.systemui|com.google.android.permissioncontroller|com.android.permissioncontroller|android|"")
            return 0 ;;
        *)
            return 1 ;;
    esac
}

# Stream ONLY new wm_set_resumed_activity events (-T 1)
logcat -b events -T 1 -v raw -s wm_set_resumed_activity 2>/dev/null | while IFS= read -r line; do
    case "$line" in
        \[*,*/*) ;;
        *) continue ;;
    esac
    pkg="${line#*,}"
    pkg="${pkg%%/*}"
    is_ignored_pkg "$pkg" && continue

    if is_selected_game "$pkg"; then
        cancel_pending_off
        cur="off"
        [ -f "$GAME_STATE" ] && cur=$(tr -d ' \r\n' < "$GAME_STATE")
        if [ "$cur" != "on" ]; then
            printf '%s\n' "$pkg" > "$ACTIVE_PKG_FILE"
            sh "$MODDIR/toolkit.sh" game on "$pkg" >/dev/null 2>&1
        fi
    else
        cur="off"
        [ -f "$GAME_STATE" ] && cur=$(tr -d ' \r\n' < "$GAME_STATE")
        if [ "$cur" = "on" ]; then
            cancel_pending_off
            # 3-second grace period so accidental swipe or notification tap won't kill Game Mode
            (
                sleep 3
                gs="off"
                [ -f "$GAME_STATE" ] && gs=$(tr -d ' \r\n' < "$GAME_STATE")
                if [ "$gs" = "on" ]; then
                    sh "$MODDIR/toolkit.sh" game off >/dev/null 2>&1
                fi
                rm -f "$OFF_PID" "$ACTIVE_PKG_FILE"
            ) </dev/null >/dev/null 2>&1 &
            echo "$!" > "$OFF_PID"
        fi
    fi
done
