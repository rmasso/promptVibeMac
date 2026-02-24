# PromptVibe

macOS app that turns short, vague prompts into professional, context-rich prompts for Cursor using the xAI Grok API.

## Quick Start

1. Open `promptVibe.xcodeproj` in Xcode
2. Select the `promptVibe` scheme → My Mac
3. Build (⌘B) and Run (⌘R)
4. Enter your [xAI Grok API key](https://console.x.ai/) when prompted — it's stored in Keychain

## Features

- **Project context** — Per-project tech stack, key files, architecture notes
- **Context from Cursor** — Copy a prompt, get JSON from Cursor, apply to project
- **Enhance** — Sends prompt + context to Grok; returns structured sections
- **Section toggles** — Include or exclude sections; edit text inline
- **To Cursor** — Paste the enhanced prompt into Cursor (⌘⇧P)
- **Mode detection** — Debug, Implement, Refactor, Tests, Explain, Architecture, Documentation

## Documentation

| Document | Description |
|----------|-------------|
| [User Guide](docs/USER_GUIDE.md) | Setup, workflows, shortcuts, troubleshooting |
| [Testing Guide](docs/TESTING.md) | Pre-release verification checklist |
| [Security](SECURITY.md) | API key storage, reporting vulnerabilities |

## Requirements

- macOS 14+
- [xAI Grok API key](https://console.x.ai/)
- Cursor (optional, for To Cursor and context import)

## Shortcuts

| Shortcut | Action |
|----------|--------|
| ⌘↵ | Enhance |
| ⌘⇧P | To Cursor |
| ⌘K | Clear prompt |
| ⌘⌥S | Toggle sidebar |
