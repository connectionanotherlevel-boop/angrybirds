#!/usr/bin/env bash
# Statusline command: reads usage from the JSON Claude Code sends on stdin.
# At >= THRESHOLD% (5h or 7d window) it creates the lock file.
# To lift: create .claude/usage-guard.lifted (or delete .claude/USAGE_LOCK and create the lifted file).
THRESHOLD=93
DIR="$(cd "$(dirname "$0")/.." && pwd)"
in="$(cat)"
five=$(echo "$in" | jq -r '.rate_limits.five_hour.used_percentage // 0' 2>/dev/null)
seven=$(echo "$in" | jq -r '.rate_limits.seven_day.used_percentage // 0' 2>/dev/null)
max=$(awk -v a="${five:-0}" -v b="${seven:-0}" 'BEGIN{print (a>b)?a:b}')
if [ ! -e "$DIR/usage-guard.lifted" ] && awk -v m="$max" -v t="$THRESHOLD" 'BEGIN{exit !(m>=t)}'; then
  echo "usage ${max}% (5h=${five} 7d=${seven}) at $(date -u +%FT%TZ)" > "$DIR/USAGE_LOCK"
fi
if [ -e "$DIR/USAGE_LOCK" ]; then echo "⛔ USAGE LOCK (${max}%)"; else echo "usage ${max}%"; fi
