# PromptVibe — User Guide

Turn short, vague prompts into professional, context-rich prompts for Cursor using xAI Grok.

---

## Installation

1. Clone or download the repo
2. Open `promptVibe.xcodeproj` in Xcode
3. Select the `promptVibe` scheme → My Mac
4. Build (⌘B) and Run (⌘R)

---

## First Launch

1. You’ll be asked for your **xAI Grok API key**
2. Get a key at [console.x.ai](https://console.x.ai/)
3. Enter it and click **Save** — it’s stored in your Mac’s Keychain
4. The main window opens

---

## Projects & Context

### Create a Project

- Click **+** in the project carousel to add a project
- Use the sidebar to edit name, description, tech stack, key files, architecture notes, common issues

### Add Context from Cursor (Recommended)

1. Select a project
2. If empty: click **Copy Context Analysis Prompt**
3. In Cursor, paste the prompt and ask it to analyze your codebase
4. Copy the JSON reply from Cursor
5. Paste it into the “Paste AI reply here” field
6. Click **Apply & Sort Context** — fields auto-populate

### Update Existing Context

1. Project already has context → **Update project context** section
2. Click the **Refresh** icon (↻) to expand
3. **Copy** or **To Cursor** the context prompt
4. Get a new JSON reply, paste it, then **Apply & Sort Context**

---

## Enhancing Prompts

1. Type your prompt in the main text area (e.g. “fix the login button”)
2. Pick a project so context is included
3. Click **Enhance** (or ⌘↵)
4. Wait for the streaming response
5. Toggle sections on/off to include or exclude parts
6. Edit section text as needed
7. **Copy All** or **Copy Selected** to clipboard
8. Paste into Cursor

---

## To Cursor

After enhancing:

1. Click **To Cursor** (or ⌘⇧P)
2. Confirm the paste
3. PromptVibe switches to Cursor and pastes the enhanced prompt

**Accessibility permission** is required. If prompted, enable it in System Settings → Privacy & Security → Accessibility.

---

## Shortcuts

| Shortcut | Action |
|----------|--------|
| ⌘↵ | Enhance |
| ⌘⇧P | To Cursor |
| ⌘K | Clear prompt |
| ⌘⌥S | Toggle sidebar |

---

## Mode Detection

PromptVibe infers a mode from your prompt:

- **Debug** — “fix bug”, “debug”, “crash”
- **Implement** — “add”, “create”, “implement”
- **Refactor** — “refactor”, “clean up”
- **Write tests** — “test”, “unit test”
- **Explain** — “explain”, “how does”
- **Architecture** — “architecture”, “design”
- **Documentation** — “document”, “README”

The detected mode is shown under the prompt box.

---

## Settings

Click the **gear** icon to:

- Update your API key
- Clear the saved key

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| “No API key” | Add key via Settings (gear) |
| “Invalid API key” | Check key at console.x.ai; create a new one if needed |
| “Rate limited” | Wait a bit, then try again |
| To Cursor doesn’t paste | Grant Accessibility in System Settings |
| Context not applying | Ensure JSON is valid; try Copy from Cursor again |

---

## Privacy & Security

- API key is stored in macOS Keychain, not in config files
- Only xAI’s API is contacted (api.x.ai)
- No telemetry or analytics

See [SECURITY.md](../SECURITY.md) for details.
