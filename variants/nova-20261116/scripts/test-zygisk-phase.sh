#!/bin/bash
# Host-side, read-mostly smoke test. Force-stops only the two test apps;
# does not clear data, modify app profiles, or send chat messages.
set -euo pipefail
PHASE=${1:?phase name required}
case "$PHASE" in next|builtin|next-restored) ;; *) exit 2 ;; esac
BASE=$(cd "$(dirname "$0")/.." && pwd)
DEST="$BASE/build/zygisk-ab-20261116/$PHASE"
ADB=/Users/wpy/platform-tools/adb
mkdir -p "$DEST"
"$ADB" logcat -b all -v threadtime -T 1 > "$DEST/logcat-live.txt" 2>&1 &
LOGGER=$!
trap 'kill "$LOGGER" 2>/dev/null || true' EXIT
"$ADB" shell "su -c '/data/adb/ksud zygisk info; /data/adb/ksud zygisk status; /data/adb/ksud zygisk modules; /data/adb/ksud zygisk processes builtin; /data/adb/ksud zygisk processes zygisksu; cat /proc/sys/kernel/random/boot_id; pidof zygote64; ps -A -o PID,RSS,NAME'" > "$DEST/state-before.txt"
"$ADB" shell dumpsys power > "$DEST/power.txt"
"$ADB" shell log -t HoujiZygiskAB "BEGIN_$PHASE"
for app in settings deepseek; do
    if [ "$app" = settings ]; then
        package=com.android.settings
        launch=(-a android.settings.TETHER_SETTINGS)
    else
        package=com.deepseek.chat
        launch=(-n com.deepseek.chat/.MainActivity)
    fi
    for trial in 1 2 3; do
        "$ADB" shell am force-stop "$package"
        "$ADB" shell am start -W "${launch[@]}" > "$DEST/$app-$trial.txt" 2>&1
        sleep 3
        "$ADB" shell pidof "$package" >> "$DEST/$app-$trial.txt" || true
    done
done
"$ADB" shell log -t HoujiZygiskAB "END_$PHASE"
"$ADB" logcat -b all -d -v threadtime -t 25000 > "$DEST/logcat.txt"
"$ADB" logcat -b crash -d > "$DEST/crash-buffer.txt"
"$ADB" shell "su -c '/data/adb/ksud zygisk info; /data/adb/ksud zygisk status; /data/adb/ksud zygisk modules; ps -A -o PID,RSS,NAME'" > "$DEST/state-after.txt"
"$ADB" shell "su -c 'grep HoujiNcm /data/adb/lspd/log/modules_*.log | tail -12'" > "$DEST/settings-hooks.txt"
kill "$LOGGER" 2>/dev/null || true
wait "$LOGGER" 2>/dev/null || true
trap - EXIT
for log in "$DEST"/settings-[123].txt "$DEST"/deepseek-[123].txt; do
    echo "$(basename "$log")"
    cat "$log"
done
