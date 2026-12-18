---
name: oxygen
description: Install Oxygen, check desktop and model readiness, manage the moveable ON/START/OFF HUD, and wire Oxygen MCP tools into Antigravity, Claude Code, Codex, Cursor, or OpenCode without changing existing provider settings.
---

# Oxygen Setup and MCP Integration

Install the `oxygen` runtime and optional macOS `OxygenHUD` companion, verify host readiness with `oxygen doctor --json`, and configure a non-destructive stdio MCP entry.

## 1. Install

- **Build from source with Cargo**:
  ```sh
  cargo install --locked --git https://github.com/coldrazer/oxygen
  ```
- **macOS moveable HUD + global hotkey (`⌃⌥D`) + live MCP gate**:
  ```sh
  sh macos/OxygenHUD/install.sh
  ```

After installation, ensure `~/.local/bin` (or `%LOCALAPPDATA%\Oxygen\bin` on Windows) is in `PATH`.

## 2. Check readiness

```sh
oxygen doctor --json
```

Store API keys in `~/.config/oxygen/env` with `chmod 600` rather than committing credentials or putting them in shell history.

## 3. Connect Oxygen as an MCP server (non-destructive)

Print the direct MCP config:

```sh
oxygen mcp --print-config
```

On macOS with `OxygenHUD` installed, point your MCP client at `~/.local/bin/oxygen-mcp-gate` with `["--headless"]` for instant live ON/OFF gating via the floating HUD or `⌃⌥D`:

- **Antigravity (`~/.gemini/config/mcp_config.json`) / Claude Code (`.mcp.json`) / Cursor (`.cursor/mcp.json`)**:
  `"mcpServers": { "oxygen": { "command": "/abs/path/to/oxygen-mcp-gate", "args": ["--headless"] } }`
- **OpenCode**: paste the printed `"oxygen"` entry under `"mcp": { "servers": ... }`
- **Codex (`~/.codex/config.toml`)**: `[mcp_servers.oxygen]` with `command = "<printed_binary_path>"` and `args = ["mcp"]`

Keep existing providers, models, credentials, and global environment variables untouched.

## 4. Common workflows

- Open/show the floating HUD: `oxygen hud`
- Toggle ON/OFF from CLI: `oxygen hud on`, `oxygen hud off`, `oxygen hud toggle`, `oxygen hud status`
- Interactive voice + screen session: `oxygen run`
- Typed session without audio: `oxygen run --text-only`
- Custom model routes: `oxygen run --config oxygen.example.toml`
- Capture and model benchmarks: `oxygen bench --output runs/bench --json`
