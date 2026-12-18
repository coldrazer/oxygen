#!/bin/sh
set -eu

if [ "$(uname -s)" != "Darwin" ]; then
  echo "OxygenHUD is macOS-only." >&2
  exit 1
fi

SCRIPT_DIR=$(CDPATH='' cd "$(dirname "$0")" && pwd)
BIN_DIR="${OXYGEN_INSTALL_DIR:-$HOME/.local/bin}"
APP_DIR="$HOME/Applications/OxygenHUD.app"
CONFIG_DIR="${OXYGEN_CONFIG_DIR:-$HOME/.config/oxygen}"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
PLIST_PATH="$LAUNCH_AGENTS_DIR/com.oxygen.hud.plist"
OXYGEN_BIN="${OXYGEN_BIN:-$BIN_DIR/oxygen}"
UID_NUM=$(id -u)

mkdir -p "$BIN_DIR" "$HOME/Applications" "$CONFIG_DIR" "$LAUNCH_AGENTS_DIR"
chmod 700 "$CONFIG_DIR"

# Install CLI toggle, voice mode switcher, and live MCP stdio gate
install -m 755 "$SCRIPT_DIR/oxygen-mcp-gate" "$BIN_DIR/oxygen-mcp-gate"
install -m 755 "$SCRIPT_DIR/oxygen-toggle" "$BIN_DIR/oxygen-toggle"
install -m 755 "$SCRIPT_DIR/oxygen-voice-mode" "$BIN_DIR/oxygen-voice-mode"

# Initialize default config files without overwriting user choices
if [ ! -f "$CONFIG_DIR/mcp.state" ]; then
  printf 'on\n' > "$CONFIG_DIR/mcp.state"
fi
if [ ! -f "$CONFIG_DIR/hotkey.json" ]; then
  printf '{\n  "key": "d",\n  "modifiers": [\n    "control",\n    "option"\n  ]\n}\n' > "$CONFIG_DIR/hotkey.json"
fi
if [ ! -f "$CONFIG_DIR/hud_prefs.json" ]; then
  printf '{"visible":true,"wakeWordEnabled":false}\n' > "$CONFIG_DIR/hud_prefs.json"
fi

# Generate interactive session launcher
sed "s|__OXYGEN_BIN__|$OXYGEN_BIN|g" "$SCRIPT_DIR/start-session.command.template" > "$CONFIG_DIR/start-session.command"
chmod 755 "$CONFIG_DIR/start-session.command"

# Build & ad-hoc sign OxygenHUD.app
STAGE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/oxygen-hud.XXXXXXXX")
trap 'rm -rf "$STAGE_DIR"' 0
mkdir -p "$STAGE_DIR/OxygenHUD.app/Contents/MacOS"
cp "$SCRIPT_DIR/Info.plist" "$STAGE_DIR/OxygenHUD.app/Contents/Info.plist"
swiftc -O -framework Cocoa -framework Carbon -framework AVFoundation -framework Speech -framework UserNotifications \
  "$SCRIPT_DIR/OxygenHUD.swift" \
  -o "$STAGE_DIR/OxygenHUD.app/Contents/MacOS/OxygenHUD"
codesign --force --deep --sign - "$STAGE_DIR/OxygenHUD.app"

rm -rf "$APP_DIR"
cp -R "$STAGE_DIR/OxygenHUD.app" "$APP_DIR"

# Install & load LaunchAgent
HUD_BIN="$APP_DIR/Contents/MacOS/OxygenHUD"
sed "s|__OXYGEN_HUD_BIN__|$HUD_BIN|g" "$SCRIPT_DIR/com.oxygen.hud.plist.template" > "$PLIST_PATH"
launchctl bootout "gui/$UID_NUM/com.oxygen.hud" 2>/dev/null || true
sleep 0.5
launchctl bootstrap "gui/$UID_NUM" "$PLIST_PATH"

echo "Installed OxygenHUD.app at $APP_DIR"
echo "Installed helpers: $BIN_DIR/oxygen-toggle, $BIN_DIR/oxygen-mcp-gate, $BIN_DIR/oxygen-voice-mode"
echo "Global hotkey: Control+Option+D (edit $CONFIG_DIR/hotkey.json to customize)"
