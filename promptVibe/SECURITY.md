# Security

## API Key Storage

PromptVibe stores your xAI Grok API key in the **macOS Keychain**, not in configuration files or environment variables.

### How It Works

- **Location:** System Keychain, service `com.massolabs.promptVibe`, account `xai-grok-api-key`
- **Accessibility:** `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`
  - Key is only readable when the Mac is unlocked
  - Key does not sync to iCloud Keychain or other devices
- **Sandbox:** The app runs under App Sandbox; Keychain access is per-app and isolated

### What We Don’t Do

- No plain-text storage (no `.env`, config files, or UserDefaults)
- No logging of the key; debug logs redact the Authorization header as `Bearer ***`
- No network use of the key except for authenticated requests to `api.x.ai`

### Recommendations for Users

1. **Create a dedicated API key** for PromptVibe in [console.x.ai](https://console.x.ai/) so you can revoke it without affecting other services.
2. **Revoke the key** in the xAI console if you suspect it was exposed.
3. **Clear saved key** via Settings (gear icon) → "Clear saved key" before sharing your Mac or disk images.

## Reporting Vulnerabilities

If you discover a security issue, please report it responsibly. Open a GitHub Security Advisory (if public) or contact the maintainer privately. Do not open a public issue for security vulnerabilities.
