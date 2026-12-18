<div align="center">

<img alt="Oxygen — mouse pointer gliding across a modern dark display with an emerald and cyan motion trail" src="assets/oxygen-banner.png" width="100%">

<br>

<img alt="Oxygen Logo" src="assets/oxygen-logo.svg" width="64">

# Oxygen

**Native Rust desktop control agent with a moveable ON / START / OFF floating HUD, global hotkey kill-switch, and live stdio MCP gate.**

<p>
  <a href="https://coldrazer.github.io/oxygen/">Website</a> ·
  <a href="#features">Features</a> ·
  <a href="#moveable-hud--hotkey-macos">Floating HUD</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#mcp-integration">MCP</a> ·
  <a href="#safety--privacy">Safety</a> ·
  <a href="#attribution">Attribution</a>
</p>

<p>
  <a href="https://coldrazer.github.io/oxygen/"><img alt="GitHub Pages" src="https://img.shields.io/badge/docs-coldrazer.github.io%2Foxygen-0EA5E9?style=flat-square"></a>
  <a href="LICENSE"><img alt="License: Apache-2.0" src="https://img.shields.io/badge/license-Apache--2.0-34D399?style=flat-square"></a>
  <img alt="Rust 1.89+" src="https://img.shields.io/badge/rust-1.89%2B-111214?style=flat-square&logo=rust&logoColor=white">
  <img alt="Platforms" src="https://img.shields.io/badge/platform-macOS%20%7C%20Linux%20%7C%20Windows-334155?style=flat-square">
  <a href="skills/oxygen/SKILL.md"><img alt="MCP stdio server" src="https://img.shields.io/badge/MCP-live%20gated%20stdio-2563EB?style=flat-square"></a>
</p>

</div>

---

Oxygen compiles to a single lightweight native Rust binary (**~14 MB** on Apple Silicon) with zero Electron or Chromium shell. It pairs low-latency screen capture, pointer & keyboard execution, and local safety gating with any AI model (`Ollama`, `DeepSeek`, `Gemini Live`, Anthropic, or any OpenAI-compatible API) — plus a native **macOS moveable floating HUD** and global hotkey kill-switch.

> **Interactive site & live HUD demo:** Visit **[coldrazer.github.io/oxygen](https://coldrazer.github.io/oxygen/)** to try the draggable **ON / START / OFF** floating HUD right in your browser.

---

## Features

| Capability | What Oxygen delivers |
| :--- | :--- |
| **Moveable Floating HUD** | Compact `324 × 42 pt` frosted-glass pill (`ON` / `START` / `OFF` / `🎤`). Drag anywhere across displays, floats above full-screen apps, never steals focus, saves coordinates across logins. |
| **Voice & Wake Word** | On-device **"Hey Oxygen"** wake word (`"Oxygen on"`, `"Oxygen start"`, `"Oxygen off"`) via Apple `SFSpeechRecognizer`, plus `oxygen-voice-mode` switching between **Offline (`whisper.cpp` + Ollama)**, **Gemini Live**, and **Hybrid (Whisper + DeepSeek)**. |
| **Global Hotkey (`⌃⌥D`)** | Native Carbon `RegisterEventHotKey` toggle — no Accessibility permission required. Fully customizable in `~/.config/oxygen/hotkey.json`. |
| **Live Stdio MCP Gate** | `oxygen-mcp-gate` cuts off tool calls immediately when OFF (even in already-open agent sessions) without hanging the host, and lazily respawns `oxygen mcp` when turned back ON. |
| **Any-Model Routing** | Run free & offline with local `Ollama` + Whisper, pay-as-you-go with `DeepSeek`, real-time voice + screen with `Gemini Live`, or any OpenAI-compatible endpoint. |
| **Cross-Platform Core** | macOS 14+ `ScreenCaptureKit` (Quartz fallback), Linux X11 (feature-gated Wayland), and Windows. |
| **Local Safety Boundaries** | Physical mouse/key takeover, double-`Esc` or `OFF` emergency stop, HUD-excluded captures, and local `Confirm` lock for destructive actions. |

---

## Moveable Floating HUD & Hotkey (macOS)

<div align="center">
  <img alt="Oxygen moveable floating HUD pill on macOS with drag grip, status dot, ON, START, OFF buttons, and on-device wake-word microphone toggle" src="assets/oxygen-hud-screenshot.png" width="92%">
  <br>
  <sub>Concept screenshot of the native Swift <code>OxygenHUD</code> floating pill (<code>324 × 42 pt</code>, frosted glass, non-activating, draggable across displays).</sub>
</div>

<br>

- **Drag anywhere** outside the buttons to place the pill on any monitor; position persists in `~/.config/oxygen/hud_position.json`.
- **`ON` (green):** Enables Oxygen MCP access (`~/.config/oxygen/mcp.state` → `on` and updates Antigravity via `agy mcp enable oxygen`).
- **`START` → `LIVE` (blue):** Turns Oxygen ON and launches `oxygen run` in Terminal (automatically sourcing `~/.config/oxygen/env` and `~/.config/oxygen/config.toml` if present).
- **`OFF` (red):** Disables Oxygen MCP access and immediately terminates active `oxygen` processes (`SIGTERM`, then `SIGKILL` if needed).
- **Mic icon (`🎤`):** Toggles local on-device **"Hey Oxygen"** wake-word listening (say `"Oxygen on"`, `"Oxygen start"`, or `"Oxygen off"`). Automatically pauses whenever `oxygen run` owns the microphone.
- **Voice mode switcher:** Switch between **Offline (`whisper.cpp` + Ollama)**, **Gemini Live**, and **Hybrid (Whisper + DeepSeek)** from the menu bar icon or `oxygen-voice-mode offline | live | deepseek | status`.
- **Synced everywhere:** Floating pill, menu bar power icon, global hotkey (`⌃⌥D`), and `oxygen hud` / `oxygen-toggle` CLI stay synced in real time via Darwin notifications.
- **Show / Hide / Reset:** Right-click the floating pill or click the menu bar power icon.

See [macos/OxygenHUD/README.md](macos/OxygenHUD/README.md) for architecture and hotkey customization details.

---

## Quick Start

### 1. Build & install the core Rust binary

```sh
git clone https://github.com/coldrazer/oxygen.git
cd oxygen
cargo build --release --locked
install -m 755 target/release/oxygen ~/.local/bin/oxygen
```

Or install directly with Cargo (Rust 1.89+):

```sh
cargo install --locked --git https://github.com/coldrazer/oxygen
```

### 2. Install the moveable HUD, global hotkey & MCP gate (macOS)

```sh
sh macos/OxygenHUD/install.sh
```

This builds and ad-hoc signs `~/Applications/OxygenHUD.app`, installs `oxygen-toggle` and `oxygen-mcp-gate` to `~/.local/bin/`, creates `~/.config/oxygen/start-session.command`, and loads the `com.oxygen.hud` LaunchAgent.

### 3. Verify & run

```sh
oxygen doctor --json          # Check permissions, audio, and model config
oxygen hud                    # Open or reveal the floating HUD
oxygen hud on | off | toggle  # Switch MCP state & stop active processes
oxygen hud status             # Print current state (on / off)
oxygen run                    # Interactive voice + screen session
oxygen run --text-only --prompt "Describe the active window."
oxygen run --config oxygen.example.toml
oxygen bench --output runs/bench --json
```

Store API keys locally outside git:

```sh
mkdir -p ~/.config/oxygen && chmod 700 ~/.config/oxygen
printf 'GEMINI_API_KEY=...\nDEEPSEEK_API_KEY=...\n' > ~/.config/oxygen/env
chmod 600 ~/.config/oxygen/env
```

---

## MCP Integration

Point Antigravity, Claude Code, Cursor, or any stdio MCP host at `oxygen-mcp-gate` for instant live ON/OFF gating:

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

| Tool | Purpose | Safety behavior |
| :--- | :--- | :--- |
| `desktop_observe` | Capture a PNG screenshot and display/window geometry. | Excludes Oxygen's overlay automatically. |
| `desktop_act` | Execute pointer, drag, scroll, key, text, or semantic actions. | Fenced by observation envelope; destructive actions require local **Confirm**. |
| `overlay_annotate` | Draw click-through `circle`, `box`, `arrow`, or `label` overlays. | Pass `shapes: []` to clear immediately. |
| `session_status` | Read session state and revision counters. | Read-only local state check. |
| `session_resume` | Explicitly resume a paused or stopped session. | Blocked while `oxygen-mcp-gate` is OFF. |
| `session_stop` | Halt automation, release held input, flush audio. | Prioritized ahead of queued stdio calls. |

---

## Safety & Privacy

| Mode | What leaves your machine | Destination |
| :--- | :--- | :--- |
| **Local `Ollama` + Whisper** | Nothing | `127.0.0.1` / LAN only |
| **Turn-based API** (`DeepSeek` / OpenAI-compat) | HUD-excluded screenshots + text history | Configured endpoint per turn |
| **Live voice** (`Gemini Live`) | Mic PCM audio + periodic screenshots | Gemini Live API while active |
| **`oxygen doctor` / local bench** | Nothing (TCP probe only if configured) | Local machine only |

---

## Documentation

- [Live Site & Interactive HUD Demo](https://coldrazer.github.io/oxygen/)
- [macOS Setup & ScreenCaptureKit](docs/macos.md)
- [OxygenHUD Companion Guide](macos/OxygenHUD/README.md)
- [Linux Wayland & X11 Guide](docs/wayland.md)
- [Agent Setup Skill](skills/oxygen/SKILL.md)
- [Example Model Routing Config](oxygen.example.toml)

---

## Attribution

Oxygen is licensed under the [Apache License 2.0](LICENSE). It is a derivative work based on [DeskDive](https://github.com/lymvista/DeskDive) v0.3.0 (Copyright © 2026 DeskDive contributors, dual-licensed MIT OR Apache-2.0). See [NOTICE](NOTICE) and [THIRD_PARTY_LICENSES/](THIRD_PARTY_LICENSES/) for full attribution and license texts.
