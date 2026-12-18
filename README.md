<div align="center">

<img alt="Oxygen" src="assets/oxygen-logo.svg" width="96">

# Oxygen

**Lightweight native Rust desktop control agent with a moveable ON / START / OFF floating HUD, global hotkey, and live MCP gate.**

<p>
  <a href="#features">Features</a> ·
  <a href="#install">Install</a> ·
  <a href="#moveable-hud--hotkey-macos">Floating HUD &amp; Hotkey</a> ·
  <a href="#mcp-integration">MCP</a> ·
  <a href="#safety">Safety</a> ·
  <a href="#attribution">Attribution</a>
</p>

<p>
  <a href="LICENSE"><img alt="License: Apache-2.0" src="https://img.shields.io/badge/license-Apache--2.0-0EA5E9?style=flat-square"></a>
  <img alt="Rust 1.89+" src="https://img.shields.io/badge/rust-native%20binary-111214?style=flat-square">
  <img alt="Platforms" src="https://img.shields.io/badge/platform-macOS%20|%20Linux%20|%20Windows-555555?style=flat-square">
  <a href="skills/oxygen/SKILL.md"><img alt="MCP stdio server" src="https://img.shields.io/badge/MCP-stdio%20server-111214?style=flat-square"></a>
</p>

</div>

Oxygen compiles to a single native Rust binary with no Electron or Chromium shell. It connects desktop screen capture, pointer/keyboard control, local safety gating, and any AI model (`Gemini Live`, `DeepSeek`, `Ollama`, or any OpenAI-compatible API) — plus a first-class **macOS moveable floating HUD** with instant **ON / START / OFF** controls, a global hotkey, and a live stdio MCP kill-switch gate.

## Features

- **Moveable floating HUD (macOS):** A compact `290 × 42 pt` frosted-glass pill you can drag anywhere across displays (position persisted across logins), with **ON**, **START** (turns blue **LIVE** while a session is active), and **OFF** buttons.
- **Global on/off hotkey:** Press **`⌃⌥D`** (`Control + Option + D`, customizable in `~/.config/oxygen/hotkey.json`) anywhere on macOS to enable/disable Oxygen MCP access and immediately terminate active `oxygen` processes.
- **Live MCP gate (`oxygen-mcp-gate`):** Blocks tool calls immediately when OFF (even inside already-open sessions) without hanging the host, and lazily respawns `oxygen mcp` when toggled back ON.
- **Any model:** Run free and offline with local `Ollama` + Whisper, pay-as-you-go with `DeepSeek` or OpenAI-compatible endpoints, or real-time voice + screen with `Gemini Live`.
- **Cross-platform core:** macOS 14+ `ScreenCaptureKit` (with Quartz fallback), Linux X11 (and feature-gated Wayland), and Windows.

## Install

### Core Rust binary

```sh
# Build from source (Rust 1.89+)
cargo install --locked --git https://github.com/coldrazer/oxygen

# Or run from a local clone
cargo build --release --locked
install -m 755 target/release/oxygen ~/.local/bin/oxygen
```

### Moveable HUD + global hotkey + MCP gate (macOS)

```sh
sh macos/OxygenHUD/install.sh
```

This builds and signs `~/Applications/OxygenHUD.app`, installs `oxygen-toggle` and `oxygen-mcp-gate` into `~/.local/bin/`, creates `~/.config/oxygen/start-session.command`, and loads the `com.oxygen.hud` LaunchAgent so the HUD and hotkey start automatically at login.

See [macos/OxygenHUD/README.md](macos/OxygenHUD/README.md) for full details and hotkey customization.

## Quick start

```sh
# Check host permissions, audio tools, and model config
oxygen doctor --json

# Open/show the floating HUD or control ON/OFF state from the CLI
oxygen hud
oxygen hud on
oxygen hud off
oxygen hud toggle
oxygen hud status

# Start an interactive voice + screen session
oxygen run

# Typed session (no microphone)
oxygen run --text-only --prompt "Describe the active window."

# Custom model routing (see oxygen.example.toml)
oxygen run --config oxygen.example.toml
```

Store API keys locally outside git:

```sh
mkdir -p ~/.config/oxygen && chmod 700 ~/.config/oxygen
printf 'GEMINI_API_KEY=...\nDEEPSEEK_API_KEY=...\n' > ~/.config/oxygen/env
chmod 600 ~/.config/oxygen/env
```

## Moveable HUD & hotkey (macOS)

- **Drag anywhere** outside the buttons to reposition; saved to `~/.config/oxygen/hud_position.json`.
- **Non-activating:** Click buttons immediately without pulling focus from your active app.
- **`ON`:** Enables Oxygen MCP access (`~/.config/oxygen/mcp.state` → `on`, updates Antigravity config via `agy mcp enable oxygen`).
- **`START` / `LIVE`:** Turns Oxygen ON and launches `oxygen run` in Terminal.
- **`OFF`:** Disables Oxygen MCP access and immediately stops active `oxygen` processes.
- **Global hotkey:** Default **`⌃⌥D`**. Edit `~/.config/oxygen/hotkey.json` and click the menu bar power icon → **Reload Hotkey Config**.
- **Right-click the HUD** (or click the menu bar icon) to hide/show the pill or reset its position.

## MCP integration

Use `oxygen-mcp-gate` for live ON/OFF gating inside Antigravity or any stdio MCP host:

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

Or print the direct binary config with `oxygen mcp --print-config`.

| MCP tool | Purpose |
| --- | --- |
| `desktop_observe` | Capture a HUD-excluded PNG screenshot and display geometry. |
| `desktop_act` | Execute a pointer/key/wait action or semantic update (destructive actions pause at local `Confirm`). |
| `overlay_annotate` | Draw click-through highlights (`circle`, `box`, `arrow`, `label`) or clear with `shapes: []`. |
| `session_status` | Read session state and revision counters. |
| `session_resume` | Resume a paused or stopped session explicitly. |
| `session_stop` | Halt automation and release held inputs immediately. |

## Safety

- **Physical takeover:** Moving your mouse past the deadband or pressing any key pauses automation immediately.
- **Instant stop:** Press `Escape` twice, click `Stop`, press `⌃⌥D`, or click **`OFF`** on the floating HUD.
- **Local `Confirm` gate:** Destructive actions require clicking local `Confirm` on the desktop overlay; MCP calls cannot bypass it.
- **HUD exclusion:** Screen captures exclude the Oxygen overlay automatically.

## Docs

- [macOS setup & ScreenCaptureKit](docs/macos.md)
- [macOS OxygenHUD companion](macos/OxygenHUD/README.md)
- [Linux Wayland & X11 guide](docs/wayland.md)
- [Agent setup skill](skills/oxygen/SKILL.md)

## Attribution

Oxygen is licensed under the [Apache License 2.0](LICENSE). It is a derivative work based on [DeskDive](https://github.com/lymvista/DeskDive) v0.3.0 (Copyright © 2026 DeskDive contributors, licensed under MIT OR Apache-2.0). See [NOTICE](NOTICE) and [THIRD_PARTY_LICENSES/](THIRD_PARTY_LICENSES/) for full attribution and license notices.
