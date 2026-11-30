#!/bin/bash
# Task Inbox installer for macOS. Safe to run again.
#   ./install.sh            set up the venv, config and the 15-minute schedule
#   ./install.sh --no-schedule   set up everything except the schedule
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
LABEL="com.task-inbox.collector"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

[ "$(uname)" = "Darwin" ] || { echo "Task Inbox runs on macOS only (launchd + the Claude desktop app)."; exit 1; }
[ "$DIR" = "$HOME/task-inbox" ] || echo "Note: the board expects the repo at ~/task-inbox. You are in $DIR. See README, 'Installed somewhere else'."

command -v python3 >/dev/null || { echo "python3 not found. Install it (https://www.python.org or 'brew install python')."; exit 1; }
python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' || { echo "Python 3.9 or newer is needed."; exit 1; }
CLAUDE_BIN="$(command -v claude || true)"
[ -n "$CLAUDE_BIN" ] || { echo "Claude Code not found. Install it: https://docs.claude.com/en/docs/claude-code then run 'claude' once to log in."; exit 1; }

echo "1/4 Python venv"
[ -d "$DIR/.venv" ] || python3 -m venv "$DIR/.venv"
"$DIR/.venv/bin/pip" install --quiet --upgrade pip
"$DIR/.venv/bin/pip" install --quiet -r "$DIR/requirements.txt"

echo "2/4 config.json and .env"
[ -f "$DIR/config.json" ] || { cp "$DIR/config.example.json" "$DIR/config.json"; echo "   created config.json: fill in the 'me' block"; }
[ -f "$DIR/.env" ] || { cp "$DIR/.env.example" "$DIR/.env"; chmod 600 "$DIR/.env"; echo "   created .env: add the tokens for the channels you turn on"; }
mkdir -p "$DIR/data" "$DIR/logs"

if [ "${1:-}" = "--no-schedule" ]; then echo "Skipping the schedule."; exit 0; fi

echo "3/4 launchd schedule (every 15 minutes)"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>$DIR/.venv/bin/python</string>
    <string>$DIR/collector.py</string>
  </array>
  <key>StartInterval</key><integer>900</integer>
  <key>RunAtLoad</key><true/>
  <key>EnvironmentVariables</key>
  <dict>
    <key>PATH</key><string>$(dirname "$CLAUDE_BIN"):$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
    <key>HOME</key><string>$HOME</string>
  </dict>
  <key>StandardOutPath</key><string>$DIR/logs/collector.log</string>
  <key>StandardErrorPath</key><string>$DIR/logs/collector.log</string>
</dict>
</plist>
PL
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo "4/4 done. Scans run every 15 minutes while the Mac is awake. Log: $DIR/logs/collector.log"
echo "Next: try one scan by hand with  $DIR/.venv/bin/python $DIR/collector.py --dry-run"
