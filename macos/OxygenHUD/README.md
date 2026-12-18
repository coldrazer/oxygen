# Oxygen HUD (macOS)

A lightweight, native Swift menu bar companion, **moveable floating HUD**, and **on-device voice wake-word controller** for Oxygen:

- **Moveable frosted-glass pill (`324 × 42 pt`)** with four controls:
  - **`ON`** — Enables Oxygen MCP access (`oxygen-toggle on`).
  - **`START`** (turns blue **`LIVE`** while a session is active) — Ensures Oxygen is ON and launches `oxygen run` via `~/.config/oxygen/start-session.command` (automatically loading `~/.config/oxygen/env` and `~/.config/oxygen/config.toml` if present).
  - **`OFF`** — Disables Oxygen MCP access and immediately stops any active `oxygen` processes (`SIGTERM`, then `SIGKILL` if needed).
  - **Mic icon (`🎤`)** — Toggles local on-device **"Hey Oxygen"** wake-word listening via Apple `SFSpeechRecognizer` (`requiresOnDeviceRecognition = true`). Supported commands: `"Oxygen on"`, `"Oxygen start"` / `"Oxygen launch"`, and `"Oxygen off"` / `"Oxygen stop"`. Automatically pauses while `oxygen run` owns the microphone.
- **Voice Mode switcher (`oxygen-voice-mode`)**: Switch between **Offline (local `whisper.cpp` + Ollama)**, **Gemini Live (two-way real-time voice + screen)**, and **Hybrid (local Whisper + DeepSeek)** from the menu bar icon or CLI.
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
oxygen hud                          # Launch/show the floating HUD
oxygen hud on | off | toggle        # Enable/disable Oxygen MCP
oxygen hud status                   # Print current state (on/off)
oxygen-voice-mode status            # Show active voice mode
oxygen-voice-mode offline           # Local whisper.cpp + Ollama (free & offline)
oxygen-voice-mode live              # Gemini Live (requires GEMINI_API_KEY)
oxygen-voice-mode deepseek          # Local Whisper STT + DeepSeek (requires DEEPSEEK_API_KEY)
```

## Local Whisper Server Template

See `com.oxygen.whisper.plist.template` to run `whisper.cpp`'s `whisper-server` on `http://127.0.0.1:8178/v1/audio/transcriptions` at login.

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
