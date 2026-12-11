#!/system/bin/sh
# SM-X610 GSI All-in-One Toolkit - Unified Control Backend (v1.2.0)
# Called by: webroot/index.html (KernelSU WebUI), game_watcher.sh, action.sh, service.sh, uninstall.sh

MODDIR="${0%/*}"
CONF="$MODDIR/config.conf"
GAME_STATE="$MODDIR/game.state"
DOLBY_STATE="$MODDIR/dolby.state"
DOLBY_PID="$MODDIR/dolby.pid"
WATCHER_PID="$MODDIR/watcher.pid"
OFF_PID="$MODDIR/watcher_off.pid"
PROP_FILE="$MODDIR/module.prop"
TOAST_DST="/data/local/tmp/fawpie_toast.jar"
APPLIST_DST="/data/local/tmp/fawpie_applist.jar"

# Default configuration
UI_LANG="auto"
SMOOTHNESS_PROFILE="max"
DOLBY_ENABLED="1"
DOLBY_PROFILE="0"
TTL_ENABLED="1"
GAME_AUTO_MODE="0"
GAME_AUTO_LIST="com.riotgames.league.wildrift"
GAME_CUSTOM_LIST=""
GAME_PKG="com.riotgames.league.wildrift"
GAME_DOWNSCALE="0.75"
GAME_HZ="60"
GAME_CPU_MIF_BOOST="1"
GAME_TOUCH_FIX="1"
GAME_TOUCH_GLOVE="0"
GAME_STOP_USB_CHARGE="1"
GAME_DOLBY_AUTO="1"
GAME_TOAST="1"

load_conf() {
    [ -f "$CONF" ] && . "$CONF"
}

save_conf_key() {
    key="$1"
    val="$2"
    tmp="$MODDIR/.config.tmp"
    found="0"
    : > "$tmp"
    if [ -f "$CONF" ]; then
        while IFS= read -r line || [ -n "$line" ]; do
            case "$line" in
                "${key}="*)
                    printf '%s=%s\n' "$key" "$val" >> "$tmp"
                    found="1"
                    ;;
                *)
                    printf '%s\n' "$line" >> "$tmp"
                    ;;
            esac
        done < "$CONF"
    fi
    [ "$found" = "0" ] && printf '%s=%s\n' "$key" "$val" >> "$tmp"
    mv "$tmp" "$CONF"
    chmod 0644 "$CONF" 2>/dev/null
}

write_node() {
    [ -w "$1" ] && printf '%s' "$2" > "$1" 2>/dev/null
}

run_tsp() {
    if [ -w /sys/class/sec/tsp/cmd ]; then
        printf '%s\n' "$1" > /sys/class/sec/tsp/cmd 2>/dev/null
        cat /sys/class/sec/tsp/cmd_result >/dev/null 2>&1
    fi
}

detect_lang() {
    load_conf
    if [ -n "$UI_LANG" ] && [ "$UI_LANG" != "auto" ]; then
        echo "$UI_LANG"
        return
    fi
    loc="$(getprop persist.sys.locale 2>/dev/null)"
    [ -z "$loc" ] && loc="$(getprop ro.product.locale 2>/dev/null)"
    case "$loc" in
        tr*|TR*) echo "tr" ;;
        ru*|RU*) echo "ru" ;;
        zh*|ZH*) echo "zh" ;;
        es*|ES*) echo "es" ;;
        pt*|PT*) echo "pt" ;;
        in*|id*|ID*) echo "id" ;;
        de*|DE*) echo "de" ;;
        *) echo "en" ;;
    esac
}

show_toast() {
    load_conf
    [ "$GAME_TOAST" = "1" ] || return
    msg="$1"
    [ -z "$msg" ] && return
    if [ -f "$MODDIR/files/toast_helper.jar" ]; then
        if [ ! -f "$TOAST_DST" ]; then
            cp "$MODDIR/files/toast_helper.jar" "$TOAST_DST" 2>/dev/null
            chmod 0644 "$TOAST_DST" 2>/dev/null
        fi
        # Escape single quotes safely for su 1000
        safe_msg=$(printf '%s' "$msg" | sed "s/'/'\\\\''/g")
        nohup su 1000 -c "CLASSPATH=$TOAST_DST app_process64 /system/bin ToastHelper '$safe_msg'" </dev/null >/dev/null 2>&1 &
    fi
}

toast_game_msg() {
    state="$1"
    hz="$2"
    lang=$(detect_lang)
    if [ "$state" = "on" ]; then
        case "$lang" in
            tr) echo "Oyun Modu Aktif (${hz} Hz)" ;;
            ru) echo "Игровой режим включён (${hz} Гц)" ;;
            zh) echo "游戏模式已开启 (${hz} Hz)" ;;
            es) echo "Modo Juego Activado (${hz} Hz)" ;;
            pt) echo "Modo Jogo Ativado (${hz} Hz)" ;;
            id) echo "Mode Game Aktif (${hz} Hz)" ;;
            de) echo "Spielmodus Aktiv (${hz} Hz)" ;;
            *)  echo "Game Mode Active (${hz} Hz)" ;;
        esac
    else
        case "$lang" in
            tr) echo "Oyun Modu Kapandı (90 Hz)" ;;
            ru) echo "Игровой режим выключен (90 Гц)" ;;
            zh) echo "游戏模式已关闭 (90 Hz)" ;;
            es) echo "Modo Juego Desactivado (90 Hz)" ;;
            pt) echo "Modo Jogo Desativado (90 Hz)" ;;
            id) echo "Mode Game Nonaktif (90 Hz)" ;;
            de) echo "Spielmodus Aus (90 Hz)" ;;
            *)  echo "Game Mode Off (90 Hz)" ;;
        esac
    fi
}

set_refresh_rate() {
    hz="$1"
    if [ "$hz" = "60" ]; then
        settings put system min_refresh_rate 60.0 >/dev/null 2>&1
        settings put system peak_refresh_rate 60.0 >/dev/null 2>&1
        service call SurfaceFlinger 1035 i32 1 >/dev/null 2>&1
        service call SurfaceFlinger 1035 i32 -1 >/dev/null 2>&1
    else
        settings put system peak_refresh_rate 90.0 >/dev/null 2>&1
        settings put system min_refresh_rate 90.0 >/dev/null 2>&1
        service call SurfaceFlinger 1035 i32 0 >/dev/null 2>&1
        service call SurfaceFlinger 1035 i32 -1 >/dev/null 2>&1
    fi
}

dolby_profile_name() {
    case "$1" in
        0) echo "Dynamic" ;;
        1) echo "Movie" ;;
        2) echo "Music" ;;
        3) echo "Voice" ;;
        4) echo "Game" ;;
        *) echo "Dynamic" ;;
    esac
}

update_desc() {
    load_conf
    gs="off"
    [ -f "$GAME_STATE" ] && gs=$(tr -d ' \r\n' < "$GAME_STATE")
    if [ "$DOLBY_ENABLED" = "1" ]; then
        dtxt="Dolby:$(dolby_profile_name "$DOLBY_PROFILE")"
    else
        dtxt="Dolby:Off"
    fi
    amtxt="Manual"
    [ "$GAME_AUTO_MODE" = "1" ] && amtxt="Auto"
    if [ "$gs" = "on" ]; then
        new_desc="[GAME MODE ON: ${GAME_HZ}Hz | ${GAME_DOWNSCALE}x | ${dtxt}] Open WebUI to customize or tap Action to disable."
    else
        new_desc="[Normal 90Hz | Smooth:${SMOOTHNESS_PROFILE} | ${dtxt} | Game:${amtxt}] Open WebUI for full control."
    fi
    [ -f "$PROP_FILE" ] || return
    tmp="$MODDIR/.module.prop.tmp"
    : > "$tmp"
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            description=*) printf 'description=%s\n' "$new_desc" >> "$tmp" ;;
            *) printf '%s\n' "$line" >> "$tmp" ;;
        esac
    done < "$PROP_FILE"
    mv "$tmp" "$PROP_FILE"
}

# --- Auto-detect all installed games via Android 15 GameManagerService ---
list_installed_games() {
    load_conf
    {
        dumpsys game 2>/dev/null | sed -n \
            -e 's/.*No intervention found for package \([a-zA-Z0-9._-]*\).*/\1/p' \
            -e 's/.*Name:\([a-zA-Z0-9._-]*\).*/\1/p'
        printf '%s\n' "$GAME_PKG"
        printf '%s\n' "$GAME_AUTO_LIST" | tr ',' '\n'
        printf '%s\n' "$GAME_CUSTOM_LIST" | tr ',' '\n'
    } | grep -E '^[a-zA-Z0-9_]+\.[a-zA-Z0-9._-]+$' | sort -u
}

# --- List all user-installed apps with real labels (App Picker) ---
list_user_apps_json() {
    if [ -f "$MODDIR/files/app_list.jar" ]; then
        if [ ! -f "$APPLIST_DST" ]; then
            cp "$MODDIR/files/app_list.jar" "$APPLIST_DST" 2>/dev/null
            chmod 0644 "$APPLIST_DST" 2>/dev/null
        fi
        out=$(CLASSPATH="$APPLIST_DST" app_process64 /system/bin AppListHelper 2>/dev/null)
        case "$out" in
            \[*\])
                printf '%s\n' "$out"
                return
                ;;
        esac
    fi
    # Fallback via pm list packages -3
    res="["
    first="1"
    for p in $(pm list packages -3 2>/dev/null | sed 's/^package://' | sort); do
        [ -z "$p" ] && continue
        if [ "$first" = "1" ]; then
            first="0"
        else
            res="${res},"
        fi
        res="${res}{\"pkg\":\"${p}\",\"label\":\"${p}\",\"game\":0}"
    done
    printf '%s]\n' "$res"
}

# Sync pre-applied GameManager downscale for Auto Mode games (Android reads downscale on app launch)
sync_auto_downscales() {
    load_conf
    all_games=$(list_installed_games)
    for p in $all_games; do
        if [ "$GAME_AUTO_MODE" = "1" ]; then
            case ",$GAME_AUTO_LIST," in
                *",$p,"*)
                    if [ "$GAME_DOWNSCALE" = "disable" ] || [ "$GAME_DOWNSCALE" = "1.00" ] || [ "$GAME_DOWNSCALE" = "1" ]; then
                        cmd game reset "$p" >/dev/null 2>&1
                    else
                        cmd game set --downscale "$GAME_DOWNSCALE" "$p" >/dev/null 2>&1
                    fi
                    ;;
                *)
                    cmd game reset "$p" >/dev/null 2>&1
                    ;;
            esac
        else
            gs="off"
            [ -f "$GAME_STATE" ] && gs=$(tr -d ' \r\n' < "$GAME_STATE")
            if [ "$gs" != "on" ]; then
                cmd game reset "$p" >/dev/null 2>&1
            fi
        fi
    done
}

# --- Event-Driven Game Watcher ---
is_watcher_running() {
    if [ -f "$WATCHER_PID" ]; then
        p=$(tr -d ' \r\n' < "$WATCHER_PID")
        if [ -n "$p" ] && [ -d "/proc/$p" ]; then
            if tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | grep -q "game_watcher.sh"; then
                return 0
            fi
        fi
    fi
    return 1
}

stop_watcher() {
    if [ -f "$OFF_PID" ]; then
        kill "$(cat "$OFF_PID" 2>/dev/null)" 2>/dev/null
        rm -f "$OFF_PID"
    fi
    if [ -f "$WATCHER_PID" ]; then
        wp=$(tr -d ' \r\n' < "$WATCHER_PID")
        if [ -n "$wp" ]; then
            # Also stop child logcat process of this watcher (toybox ps needs -A)
            for c in $(ps -A -o pid,ppid 2>/dev/null | awk -v pp="$wp" '$2==pp{print $1}'); do
                kill "$c" 2>/dev/null
            done
            kill "$wp" 2>/dev/null
        fi
        rm -f "$WATCHER_PID"
    fi
    # Sweep any orphaned event logcat from watcher
    for lp in $(ps -A -o pid,args 2>/dev/null | awk '/logcat -b events -T 1 -v raw -s wm_set_resumed_activity/{print $1}'); do
        kill "$lp" 2>/dev/null
    done
}

start_watcher() {
    if ! is_watcher_running; then
        nohup sh "$MODDIR/game_watcher.sh" </dev/null >/dev/null 2>&1 &
        echo "$!" > "$WATCHER_PID"
    fi
}

apply_auto_mode() {
    en="$1"
    if [ "$en" = "1" ] || [ "$en" = "on" ]; then
        save_conf_key "GAME_AUTO_MODE" "1"
        GAME_AUTO_MODE="1"
        sync_auto_downscales
        start_watcher
    else
        save_conf_key "GAME_AUTO_MODE" "0"
        GAME_AUTO_MODE="0"
        stop_watcher
        sync_auto_downscales
    fi
    update_desc
    echo "Auto Game Mode: $GAME_AUTO_MODE"
}

# --- Smoothness ---
apply_smoothness() {
    prof="$1"
    case "$prof" in
        max|balanced|eco|stock) ;;
        *) prof="max" ;;
    esac
    save_conf_key "SMOOTHNESS_PROFILE" "$prof"
    SMOOTHNESS_PROFILE="$prof"

    MALI_MIN="/sys/devices/platform/10300000.mali/dvfs_min_lock"
    POL0_GOV="/sys/devices/system/cpu/cpufreq/policy0/scaling_governor"
    POL4_GOV="/sys/devices/system/cpu/cpufreq/policy4/scaling_governor"
    TOP_LAT="/dev/cpuctl/top-app/cpu.uclamp.latency_sensitive"
    TOP_MIN="/dev/cpuctl/top-app/cpu.uclamp.min"
    FG_LAT="/dev/cpuctl/foreground/cpu.uclamp.latency_sensitive"
    FG_MIN="/dev/cpuctl/foreground/cpu.uclamp.min"

    if [ "$prof" = "stock" ]; then
        write_node "$MALI_MIN" "-1"
        write_node "$POL0_GOV" "energy_aware"
        write_node "$POL4_GOV" "energy_aware"
        write_node "$TOP_LAT" "0"
        write_node "$TOP_MIN" "0"
        write_node "$FG_LAT" "0"
        write_node "$FG_MIN" "0"
    else
        case "$prof" in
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
    fi

    gs="off"
    [ -f "$GAME_STATE" ] && gs=$(tr -d ' \r\n' < "$GAME_STATE")
    if [ "$gs" != "on" ]; then
        set_refresh_rate "90"
    fi
    update_desc
    echo "Smoothness applied: $prof"
}

# --- TTL / Hop Limit ---
apply_ttl() {
    mode="$1"
    if [ "$mode" = "on" ] || [ "$mode" = "1" ]; then
        save_conf_key "TTL_ENABLED" "1"
        val="65"
    else
        save_conf_key "TTL_ENABLED" "0"
        val="64"
    fi
    write_node /proc/sys/net/ipv4/ip_default_ttl "$val"
    for node in /proc/sys/net/ipv6/conf/*/hop_limit; do
        write_node "$node" "$val"
    done
    echo "TTL/HopLimit set to $val"
}

# --- Dolby Atmos DAX3 Daemon ---
is_dolby_running() {
    if [ -f "$DOLBY_PID" ]; then
        p=$(tr -d ' \r\n' < "$DOLBY_PID")
        if [ -n "$p" ] && [ -d "/proc/$p" ]; then
            if tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | grep -q "DolbyDaemon"; then
                return 0
            fi
        fi
    fi
    return 1
}

apply_dolby_runtime() {
    en="$1"
    pr="$2"
    [ -z "$pr" ] && pr="0"
    printf 'enabled=%s\nprofile=%s\n' "$en" "$pr" > "$DOLBY_STATE"
    if [ "$en" = "1" ]; then
        if ! is_dolby_running; then
            nohup env CLASSPATH="$MODDIR/files/dolby_daemon.jar" app_process64 /system/bin DolbyDaemon "$DOLBY_STATE" </dev/null >/dev/null 2>&1 &
            echo "$!" > "$DOLBY_PID"
        fi
    else
        if is_dolby_running; then
            sleep 1
            if is_dolby_running; then
                kill "$(cat "$DOLBY_PID" 2>/dev/null)" 2>/dev/null
            fi
        fi
        rm -f "$DOLBY_PID"
    fi
}

apply_dolby() {
    load_conf
    sub="$1"
    arg="$2"
    case "$sub" in
        on|1)
            save_conf_key "DOLBY_ENABLED" "1"
            DOLBY_ENABLED="1"
            apply_dolby_runtime "1" "$DOLBY_PROFILE"
            ;;
        off|0)
            save_conf_key "DOLBY_ENABLED" "0"
            DOLBY_ENABLED="0"
            apply_dolby_runtime "0" "$DOLBY_PROFILE"
            ;;
        profile)
            case "$arg" in
                0|1|2|3|4) ;;
                *) arg="0" ;;
            esac
            save_conf_key "DOLBY_PROFILE" "$arg"
            DOLBY_PROFILE="$arg"
            if [ "$DOLBY_ENABLED" = "1" ]; then
                apply_dolby_runtime "1" "$DOLBY_PROFILE"
            fi
            ;;
    esac
    update_desc
    echo "Dolby state: enabled=$DOLBY_ENABLED profile=$DOLBY_PROFILE"
}

# --- Game Mode ---
apply_game() {
    load_conf
    action="$1"
    override_pkg="$2"
    target_pkg="$GAME_PKG"
    [ -n "$override_pkg" ] && target_pkg="$override_pkg"

    cur="off"
    [ -f "$GAME_STATE" ] && cur=$(tr -d ' \r\n' < "$GAME_STATE")
    if [ "$action" = "toggle" ]; then
        if [ "$cur" = "on" ]; then
            action="off"
        else
            action="on"
        fi
    fi

    if [ "$action" = "on" ] || [ "$action" = "1" ]; then
        # 1. Downscale for manual mode (in auto mode it's already pre-applied)
        if [ -n "$target_pkg" ] && [ "$GAME_AUTO_MODE" != "1" ]; then
            if [ "$GAME_DOWNSCALE" = "disable" ] || [ "$GAME_DOWNSCALE" = "1.00" ] || [ "$GAME_DOWNSCALE" = "1" ]; then
                cmd game reset "$target_pkg" >/dev/null 2>&1
            else
                cmd game set --downscale "$GAME_DOWNSCALE" "$target_pkg" >/dev/null 2>&1
            fi
        fi

        # 2. Refresh rate
        set_refresh_rate "$GAME_HZ"

        # 3. CPU + GPU + MIF boost
        if [ "$GAME_CPU_MIF_BOOST" = "1" ]; then
            write_node /sys/devices/system/cpu/cpufreq/policy0/scaling_governor "schedutil"
            write_node /sys/devices/system/cpu/cpufreq/policy4/scaling_governor "schedutil"
            write_node /sys/devices/system/cpu/cpufreq/policy0/schedutil/rate_limit_us "1000"
            write_node /sys/devices/system/cpu/cpufreq/policy4/schedutil/rate_limit_us "1000"
            write_node /dev/cpuctl/top-app/cpu.uclamp.latency_sensitive "1"
            write_node /dev/cpuctl/top-app/cpu.uclamp.min "50"
            write_node /dev/cpuctl/foreground/cpu.uclamp.latency_sensitive "1"
            write_node /dev/cpuctl/foreground/cpu.uclamp.min "20"
            write_node /sys/kernel/ems/emstune/req_mode "2"
            write_node /sys/kernel/ems/emstune/req_level "0"
            write_node /sys/kernel/ems/emstune/sched_boost "1"
            write_node /sys/devices/platform/10300000.mali/dvfs_min_lock "949000"
            write_node /sys/class/devfreq/17000010.devfreq_mif/min_freq "1541000"
        fi

        # 4. Himax HX83122A touchscreen tweaks
        if [ "$GAME_TOUCH_FIX" = "1" ]; then
            run_tsp "dead_zone_enable,0"
            run_tsp "set_grip_data,1,0,0,0,0"
            run_tsp "set_grip_data,2,0"
            run_tsp "set_game_mode,1"
        else
            run_tsp "set_game_mode,0"
            run_tsp "dead_zone_enable,1"
        fi
        if [ "$GAME_TOUCH_GLOVE" = "1" ]; then
            run_tsp "glove_mode,1"
        fi

        # 5. USB charging cutoff (batt_slate_mode)
        if [ "$GAME_STOP_USB_CHARGE" = "1" ]; then
            write_node /sys/class/power_supply/battery/batt_slate_mode "1"
        else
            write_node /sys/class/power_supply/battery/batt_slate_mode "0"
        fi

        # 6. Auto Dolby Game profile (4)
        if [ "$GAME_DOLBY_AUTO" = "1" ] && [ "$DOLBY_ENABLED" = "1" ]; then
            apply_dolby_runtime "1" "4"
        fi

        printf 'on\n' > "$GAME_STATE"
        update_desc
        if [ "$cur" != "on" ]; then
            show_toast "$(toast_game_msg on "$GAME_HZ")"
        fi
        echo "GAME MODE: ON ($target_pkg, ${GAME_HZ}Hz, ${GAME_DOWNSCALE}x)"
    else
        # 1. Restore USB charging first
        write_node /sys/class/power_supply/battery/batt_slate_mode "0"

        # 2. Restore Himax touchscreen defaults
        run_tsp "glove_mode,0"
        run_tsp "set_game_mode,0"
        run_tsp "dead_zone_enable,1"

        # 3. In manual mode revert downscale; in auto mode keep pre-applied for next launch
        if [ "$GAME_AUTO_MODE" != "1" ] && [ -n "$GAME_PKG" ]; then
            cmd game reset "$GAME_PKG" >/dev/null 2>&1
        fi

        # 4. Restore CPU/EMS/MIF
        write_node /sys/devices/system/cpu/cpufreq/policy0/schedutil/rate_limit_us "10000"
        write_node /sys/devices/system/cpu/cpufreq/policy4/schedutil/rate_limit_us "10000"
        write_node /sys/kernel/ems/emstune/sched_boost "0"
        write_node /sys/kernel/ems/emstune/req_mode "0"
        write_node /sys/kernel/ems/emstune/req_level "0"
        write_node /sys/class/devfreq/17000010.devfreq_mif/min_freq "421000"

        # 5. Restore Smoothness & 90Hz
        printf 'off\n' > "$GAME_STATE"
        apply_smoothness "$SMOOTHNESS_PROFILE" >/dev/null 2>&1

        # 6. Restore saved Dolby Atmos profile
        if [ "$DOLBY_ENABLED" = "1" ]; then
            apply_dolby_runtime "1" "$DOLBY_PROFILE"
        fi

        update_desc
        if [ "$cur" = "on" ]; then
            show_toast "$(toast_game_msg off 90)"
        fi
        echo "GAME MODE: OFF (Normal 90Hz)"
    fi
}

# --- JSON Status for KernelSU WebUI ---
print_status_json() {
    load_conf
    gs="off"
    [ -f "$GAME_STATE" ] && gs=$(tr -d ' \r\n' < "$GAME_STATE")

    t_ap=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
    [ -n "$t_ap" ] && t_ap=$((t_ap / 1000)) || t_ap=0
    t_bat=$(cat /sys/class/thermal/thermal_zone7/temp 2>/dev/null)
    [ -n "$t_bat" ] && t_bat=$((t_bat / 1000)) || t_bat=0

    gpu_min=$(awk '{print $1}' /sys/devices/platform/10300000.mali/dvfs_min_lock 2>/dev/null)
    [ -z "$gpu_min" ] && gpu_min=0
    gpu_mhz=$((gpu_min / 1000))

    hz=$(dumpsys SurfaceFlinger 2>/dev/null | grep "peak-refresh-rate" | head -n 1 | sed 's/[^0-9.]//g' | cut -d. -f1)
    [ -z "$hz" ] && hz="90"

    batt_cap=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null)
    [ -z "$batt_cap" ] && batt_cap="0"
    batt_st=$(cat /sys/class/power_supply/battery/status 2>/dev/null)
    [ -z "$batt_st" ] && batt_st="Unknown"
    slate=$(cat /sys/class/power_supply/battery/batt_slate_mode 2>/dev/null)
    [ -z "$slate" ] && slate="0"

    ttl_cur=$(cat /proc/sys/net/ipv4/ip_default_ttl 2>/dev/null)
    [ -z "$ttl_cur" ] && ttl_cur="64"

    swappiness=$(cat /proc/sys/vm/swappiness 2>/dev/null)
    [ -z "$swappiness" ] && swappiness="0"

    dolby_run="0"
    is_dolby_running && dolby_run="1"

    watcher_run="0"
    is_watcher_running && watcher_run="1"

    sys_lang=$(detect_lang)

    # Core fix checks
    bootfix_ok="0"
    [ -n "$(getprop qemu.sf.lcd_density)" ] && [ -z "$(getprop ro.sf.lcd_density)" ] && bootfix_ok="1"
    sbwc_ok="0"
    [ "$(getprop vendor.debug.c2.sbwc.enable)" = "false" ] && sbwc_ok="1"
    codecs_ok="0"
    grep -q "media_codecs_dolby_audio.xml" /vendor/etc/media_codecs_c2.xml 2>/dev/null && codecs_ok="1"
    vk_ok="0"
    [ "$(getprop init.svc.vaultkeeper)" != "running" ] && vk_ok="1"
    ab_ok="0"
    [ -f /system/product/overlay/FawpieAdaptiveBrightness.apk ] && ab_ok="1"

    # Dynamic installed games via Android 15 GameManagerService
    games_json=""
    for pkg in $(list_installed_games); do
        if [ -z "$games_json" ]; then
            games_json="\"$pkg\""
        else
            games_json="$games_json,\"$pkg\""
        fi
    done
    [ -z "$games_json" ] && games_json="\"$GAME_PKG\""

    printf '{"ui_lang":"%s","sys_lang":"%s","temp_ap":%s,"temp_bat":%s,"gpu_mhz":%s,"refresh_hz":%s,"batt_cap":%s,"batt_status":"%s","slate_mode":%s,"ttl_cur":%s,"swappiness":%s,"game_state":"%s","watcher_running":%s,"dolby_running":%s,"smoothness":"%s","dolby_enabled":%s,"dolby_profile":%s,"ttl_enabled":%s,"game_auto_mode":%s,"game_auto_list":"%s","game_custom_list":"%s","game_pkg":"%s","game_downscale":"%s","game_hz":"%s","game_cpu_mif":%s,"game_touch_fix":%s,"game_touch_glove":%s,"game_stop_usb":%s,"game_dolby_auto":%s,"game_toast":%s,"core":{"bootfix":%s,"sbwc":%s,"codecs":%s,"vaultkeeper":%s,"autobright":%s},"games":[%s]}\n' \
        "$UI_LANG" "$sys_lang" "$t_ap" "$t_bat" "$gpu_mhz" "$hz" "$batt_cap" "$batt_st" "$slate" "$ttl_cur" "$swappiness" \
        "$gs" "$watcher_run" "$dolby_run" "$SMOOTHNESS_PROFILE" "$DOLBY_ENABLED" "$DOLBY_PROFILE" "$TTL_ENABLED" \
        "$GAME_AUTO_MODE" "$GAME_AUTO_LIST" "$GAME_CUSTOM_LIST" "$GAME_PKG" "$GAME_DOWNSCALE" "$GAME_HZ" "$GAME_CPU_MIF_BOOST" "$GAME_TOUCH_FIX" \
        "$GAME_TOUCH_GLOVE" "$GAME_STOP_USB_CHARGE" "$GAME_DOLBY_AUTO" "$GAME_TOAST" \
        "$bootfix_ok" "$sbwc_ok" "$codecs_ok" "$vk_ok" "$ab_ok" "$games_json"
}

cmd="$1"
shift
case "$cmd" in
    status)
        print_status_json
        ;;
    list_apps)
        list_user_apps_json
        ;;
    boot_apply)
        load_conf
        printf 'off\n' > "$GAME_STATE"
        rm -f "$OFF_PID" "$MODDIR/game_active.pkg"
        if [ -f "$MODDIR/files/toast_helper.jar" ]; then
            cp "$MODDIR/files/toast_helper.jar" "$TOAST_DST" 2>/dev/null
            chmod 0644 "$TOAST_DST" 2>/dev/null
        fi
        if [ -f "$MODDIR/files/app_list.jar" ]; then
            cp "$MODDIR/files/app_list.jar" "$APPLIST_DST" 2>/dev/null
            chmod 0644 "$APPLIST_DST" 2>/dev/null
        fi
        apply_smoothness "$SMOOTHNESS_PROFILE"
        if [ "$TTL_ENABLED" = "1" ]; then
            apply_ttl on
        fi
        if [ "$DOLBY_ENABLED" = "1" ]; then
            apply_dolby_runtime "1" "$DOLBY_PROFILE"
        fi
        if [ "$GAME_AUTO_MODE" = "1" ]; then
            sync_auto_downscales
            start_watcher
        fi
        update_desc
        ;;
    game)
        apply_game "$1" "$2"
        ;;
    auto_mode)
        apply_auto_mode "$1"
        ;;
    smoothness)
        apply_smoothness "$1"
        ;;
    dolby)
        apply_dolby "$1" "$2"
        ;;
    ttl)
        apply_ttl "$1"
        ;;
    set_config)
        key="$1"
        val="$2"
        case "$key" in
            UI_LANG|GAME_PKG|GAME_AUTO_LIST|GAME_CUSTOM_LIST|GAME_DOWNSCALE|GAME_HZ|GAME_CPU_MIF_BOOST|GAME_TOUCH_FIX|GAME_TOUCH_GLOVE|GAME_STOP_USB_CHARGE|GAME_DOLBY_AUTO|GAME_TOAST)
                save_conf_key "$key" "$val"
                load_conf
                if [ "$key" = "GAME_AUTO_LIST" ] || [ "$key" = "GAME_DOWNSCALE" ]; then
                    sync_auto_downscales
                fi
                gs="off"
                [ -f "$GAME_STATE" ] && gs=$(tr -d ' \r\n' < "$GAME_STATE")
                if [ "$gs" = "on" ] && [ "$key" != "UI_LANG" ] && [ "$key" != "GAME_TOAST" ] && [ "$key" != "GAME_CUSTOM_LIST" ]; then
                    apply_game on >/dev/null
                else
                    update_desc
                fi
                echo "OK:$key=$val"
                ;;
            *)
                echo "ERR:unknown_key"
                exit 1
                ;;
        esac
        ;;
    aot)
        pkg="$1"
        [ -z "$pkg" ] && { load_conf; pkg="$GAME_PKG"; }
        out=$(cmd package compile -m speed -f "$pkg" 2>&1)
        echo "$out"
        ;;
    test_toast)
        load_conf
        show_toast "$(toast_game_msg on "$GAME_HZ")"
        echo "TOAST_SENT"
        ;;
    cleanup)
        stop_watcher
        apply_game off >/dev/null 2>&1
        apply_dolby off >/dev/null 2>&1
        apply_ttl off >/dev/null 2>&1
        apply_smoothness stock >/dev/null 2>&1
        rm -f "$TOAST_DST" "$APPLIST_DST"
        ;;
    *)
        echo "Usage: toolkit.sh {status|list_apps|boot_apply|game|auto_mode|smoothness|dolby|ttl|set_config|aot|test_toast|cleanup}"
        exit 1
        ;;
esac
