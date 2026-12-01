#!/usr/bin/env bash
# PreToolUse / UserPromptSubmit / SubagentStart: block everything while the lock exists.
DIR="$(cd "$(dirname "$0")/.." && pwd)"
cat >/dev/null
if [ -e "$DIR/USAGE_LOCK" ] && [ ! -e "$DIR/usage-guard.lifted" ]; then
  echo "Usage reached 93%. All activity is stopped until you create .claude/usage-guard.lifted" >&2
  exit 2
fi
exit 0
