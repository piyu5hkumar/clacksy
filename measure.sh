#!/bin/bash
set -euo pipefail

pkill -x Clacksy || true
sleep 1
open /Applications/Clacksy.app
sleep 2
PID=$(pgrep -x Clacksy | head -n 1) || { echo "Clacksy did not start."; exit 1; }

alive() {
    kill -0 "$PID" 2>/dev/null && return
    echo "Clacksy stopped running $1. Crash reports, if any:"
    ls -t ~/Library/Logs/DiagnosticReports | grep -i clacksy | head -n 3 || echo "none"
    exit 1
}

sample() {
    top -l 16 -s 2 -pid "$PID" -stats cpu,mem | awk -v name="$1" '
        previous ~ /^%CPU/ {
            if (++seen > 1) {
                cpu += $1; if ($1 > peak) peak = $1; count++
                value = $2 + 0
                if ($2 ~ /K/) value /= 1024
                if ($2 ~ /G/) value *= 1024
                if (value > memory) memory = value
            }
        }
        { previous = $0 }
        END { if (!count) { print name ": no samples"; exit 1 }
              printf "%-7s CPU average %.2f%%, peak %.1f%%, memory %.1f MB\n", name, cpu / count, peak, memory }'
}

echo "Close the Clacksy window, then take your hands off the keyboard."
echo "Measuring idle starts in 45 seconds and takes 30 seconds."
sleep 45
alive "before the idle test"
idle=$(sample Idle)

echo
echo "Now type continuously in a text editor for 40 seconds."
sleep 5
alive "before the typing test"
typing=$(sample Typing)
alive "during the typing test"

echo
echo "Done. You can stop typing."
echo "$idle"
echo "$typing"
echo "App size: $(du -sh /Applications/Clacksy.app | cut -f1)"
