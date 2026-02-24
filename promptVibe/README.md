# PromptVibe

macOS app to enhance vague prompts for Cursor using xAI Grok API (grok-4-1-fast-non-reasoning, streaming).

## Build

1. Open `promptVibe.xcodeproj` in Xcode
2. Select the `promptVibe` scheme
3. Build (⌘B) and Run (⌘R)

## API Key

On first launch, you'll be prompted for your xAI Grok API key. Enter it and click Save. The key is stored securely in the Keychain.

To change the API key later, click the gear icon in the main window.

Get an API key at [console.x.ai](https://console.x.ai/).

## Features

- **Mode selector**: Debug, Implement feature, Refactor, Write tests, Explain code, Architecture, Documentation
- **Project context**: Store tech stack, key files, architecture notes per project
- **Enhance**: Sends your prompt + project context to Grok, returns structured sections
- **Inline diff**: Original vs Enhanced prompt with color highlighting (green=added, blue=technique blocks)
- **Copy**: Copy All or Copy Selected sections to clipboard for pasting into Cursor

## Shortcuts

- ⌘↵ Enhance
- ⌘K Clear prompt
- ⌘⇧P Focus prompt (when implemented)
