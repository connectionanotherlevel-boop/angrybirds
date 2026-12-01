#!/usr/bin/env bash
# Installs the 93% usage guard for ALL Claude Code sessions on this computer (~/.claude).
# Lift:  touch ~/.claude/usage-guard.lifted      Re-arm: rm ~/.claude/usage-guard.lifted ~/.claude/USAGE_LOCK
set -euo pipefail
command -v jq >/dev/null || { echo "jq required"; exit 1; }
H="$HOME/.claude"; S="$H/settings.json"; mkdir -p "$H/hooks"; [ -f "$S" ] || echo '{}' > "$S"
if jq -e '.statusLine' "$S" >/dev/null; then echo "You already have a statusLine in $S; merge usage-statusline.sh into it manually."; exit 1; fi
cat > "$H/hooks/usage-statusline.sh" <<'EOS'
#!/usr/bin/env bash
THRESHOLD=93; D="$HOME/.claude"; in="$(cat)"
five=$(echo "$in" | jq -r '.rate_limits.five_hour.used_percentage // 0' 2>/dev/null)
seven=$(echo "$in" | jq -r '.rate_limits.seven_day.used_percentage // 0' 2>/dev/null)
max=$(awk -v a="${five:-0}" -v b="${seven:-0}" 'BEGIN{print (a>b)?a:b}')
if [ ! -e "$D/usage-guard.lifted" ] && awk -v m="$max" -v t="$THRESHOLD" 'BEGIN{exit !(m>=t)}'; then
  echo "usage ${max}% at $(date -u +%FT%TZ)" > "$D/USAGE_LOCK"
fi
[ -e "$D/USAGE_LOCK" ] && echo "⛔ USAGE LOCK (${max}%)" || echo "usage ${max}%"
EOS
cat > "$H/hooks/usage-block.sh" <<'EOS'
#!/usr/bin/env bash
D="$HOME/.claude"; cat >/dev/null
if [ -e "$D/USAGE_LOCK" ] && [ ! -e "$D/usage-guard.lifted" ]; then
  echo "Usage reached 93%. Everything is stopped until you run: touch ~/.claude/usage-guard.lifted" >&2; exit 2
fi
EOS
chmod +x "$H"/hooks/*.sh
B="$H/hooks/usage-block.sh"
jq --arg b "$B" --arg s "$H/hooks/usage-statusline.sh" '
 .statusLine={type:"command",command:$s,refreshInterval:30}
 | .hooks.PreToolUse+=[{matcher:"*",hooks:[{type:"command",command:$b,onFailure:"block"}]}]
 | .hooks.UserPromptSubmit+=[{hooks:[{type:"command",command:$b}]}]
 | .hooks.SubagentStart+=[{hooks:[{type:"command",command:$b}]}]' "$S" > "$S.new" && mv "$S.new" "$S"
echo "Installed. Restart open Claude sessions."
