# Oxygen HUD (macOS)

A lightweight, native Swift menu bar companion and **moveable floating HUD** for Oxygen:

- **Moveable frosted-glass pill (`290 × 42 pt`)** with three controls:
  - **`ON`** — Enables Oxygen MCP access (`oxygen-toggle on`).
  - **`START`** (turns blue **`LIVE`** while a session is active) — Ensures Oxygen is ON and launches `oxygen run` via `~/.config/oxygen/start-session.command` (automatically loading `~/.config/oxygen/env` and `~/.config/oxygen/config.toml` if present).
  - **`OFF`** — Disables Oxygen MCP access and immediately stops any active `oxygen` processes (`SIGTERM`, then `SIGKILL` if needed).
- **Drag anywhere** outside the buttons to reposition across any display; position is saved to `~/.config/oxygen/hud_position.json`.
- **Non-activating & always accessible**: Floats above windows at `.statusBar` level across all Spaces and full-screen apps without stealing focus.
- **Global Carbon hotkey** (default **`⌃⌥D`**, no Accessibility permission required): Edit `~/.config/oxygen/hotkey.json` and choose **Reload Hotkey Config** from the menu bar icon.
- **Live stdio MCP gate (`oxygen-mcp-gate`)**: Sits between an MCP client (such as Antigravity) and `oxygen mcp`, immediately blocking calls while OFF and lazily respawning/replaying `initialize` when switched back ON.
- **CLI & menu bar sync (`oxygen-toggle`)**: Keeps the floating HUD, menu bar icon, and CLI state synchronized via Darwin notifications.

## Install

```sh
sh macos/OxygenHUD/install.sh
```

## CLI Usage

```sh
oxygen hud            # Launch/show the floating HUD
oxygen hud on         # Enable Oxygen MCP
oxygen hud off        # Disable Oxygen MCP and stop active processes
oxygen hud toggle     # Toggle ON/OFF
oxygen hud status     # Print current state (on/off)
```

Or use the standalone helper directly:

```sh
oxygen-toggle [toggle|on|off|status] [--notify] [--json]
```

## MCP Gate Configuration

Point your MCP client at `oxygen-mcp-gate` (instead of calling `oxygen mcp` directly) to get instant live ON/OFF gating:

```json
{
  "mcpServers": {
    "oxygen": {
      "command": "/Users/<you>/.local/bin/oxygen-mcp-gate",
      "args": ["--headless"]
    }
  }
}
```
