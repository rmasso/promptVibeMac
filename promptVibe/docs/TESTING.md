# Testing Guide

Pre-release verification checklist for PromptVibe.

## Prerequisites

- macOS 14+
- Xcode 15+
- Valid xAI Grok API key ([console.x.ai](https://console.x.ai/))
- Cursor installed (for To Cursor / paste tests)

---

## 1. Build & Launch

| Step | Action | Expected |
|------|--------|----------|
| 1.1 | Open `promptVibe.xcodeproj` in Xcode | Project loads |
| 1.2 | Select `promptVibe` scheme, choose My Mac | Scheme builds |
| 1.3 | ⌘B Build | Build succeeds, no errors |
| 1.4 | ⌘R Run | App launches, onboarding appears if no API key |

---

## 2. Onboarding & API Key

| Step | Action | Expected |
|------|--------|----------|
| 2.1 | Launch with no stored key | Onboarding sheet: "Enter your xAI Grok API key" |
| 2.2 | Enter invalid key (e.g. `abc123`), Save | Dismisses; later Enhance shows "Invalid API key" |
| 2.3 | Enter valid key, Save | Onboarding dismisses, main window appears |
| 2.4 | Settings (gear) → Update API Key | Onboarding in edit mode; can replace key |
| 2.5 | Clear saved key | Key removed; next launch shows onboarding |
| 2.6 | Quit, relaunch | Key persists (stored in Keychain) |

---

## 3. Projects

| Step | Action | Expected |
|------|--------|----------|
| 3.1 | First launch | Default project "My First Project" |
| 3.2 | Click + to add project | New project card appears |
| 3.3 | Rename project (sidebar) | Name updates |
| 3.4 | Edit Description, Tech Stack, Key Files, etc. | Changes persist after relaunch |
| 3.5 | Delete project (trash icon) | Confirmation dialog; project removed |
| 3.6 | Collapse sidebar (arrow) | Sidebar hides; expand button in main area |

---

## 4. Context Import (Empty Project)

| Step | Action | Expected |
|------|--------|----------|
| 4.1 | New or empty project (no context) | "Add context from your AI agent" flow |
| 4.2 | Copy Context Analysis Prompt | Copied to clipboard; "Ready – paste to Cursor" |
| 4.3 | Paste in Cursor, get JSON reply, paste in "Paste AI reply here" | Text area accepts paste |
| 4.4 | Apply & Sort Context | Fields populate; green highlight on updated fields |
| 4.5 | Relaunch | Context persists |

---

## 5. Update Project Context (Filled Project)

| Step | Action | Expected |
|------|--------|----------|
| 5.1 | Project with context | "Update project context" + Refresh button |
| 5.2 | Click Refresh | Expands: Copy prompt, To Cursor, paste area, Apply & Sort |
| 5.3 | Copy prompt or To Cursor | Same as initial import |
| 5.4 | Paste new JSON, Apply & Sort | Fields update; green highlight |

---

## 6. Enhance Flow

| Step | Action | Expected |
|------|--------|----------|
| 6.1 | Type prompt (e.g. "fix the login button") | Mode badge shows detected mode |
| 6.2 | ⌘↵ or Enhance | Streaming UI: "Optimizing your prompt…" with section checklist |
| 6.3 | Wait for completion | Section cards appear; toggles, Copy All, Copy Selected |
| 6.4 | Toggle section off | Section removed from preview; red highlight on prompt area |
| 6.5 | Toggle section on | Section reappears; green highlight on prompt area |
| 6.6 | Edit section text | Preview updates; section title included in output |
| 6.7 | Copy All | Full prompt (with titles) in clipboard |
| 6.8 | Copy Selected | Only enabled sections in clipboard |

---

## 7. To Cursor

| Step | Action | Expected |
|------|--------|----------|
| 7.1 | Enhance a prompt | To Cursor button appears with Copy buttons |
| 7.2 | Click To Cursor (or ⌘⇧P) | Paste confirmation or Accessibility guidance |
| 7.3 | If Accessibility not granted | Sheet explains; button to open System Settings |
| 7.4 | Confirm paste (Accessibility granted) | Cursor activates; prompt pasted into composer |

---

## 8. Shortcuts

| Shortcut | Action | Expected |
|----------|--------|----------|
| ⌘↵ | Enhance | Same as Enhance button |
| ⌘⇧P | To Cursor | Same as To Cursor button |
| ⌘K | Clear prompt | Prompt text cleared |
| ⌘⌥S | Toggle sidebar | Expands or collapses sidebar |

---

## 9. Error Handling

| Step | Action | Expected |
|------|--------|----------|
| 9.1 | Enhance with no API key | "No API key. Add your xAI Grok API key in Settings." |
| 9.2 | Enhance with invalid key | "Invalid API key." |
| 9.3 | Enhance with rate limit | "Rate limited. Try again shortly." |
| 9.4 | Enhance with no prompt | Enhance disabled |
| 9.5 | Malformed JSON from Grok | Error message; no crash |

---

## 10. Security

| Step | Action | Expected |
|------|--------|----------|
| 10.1 | Search repo for hardcoded keys | None |
| 10.2 | Run Release build | Debug prints disabled (no key in logs) |
| 10.3 | Inspect Keychain | Key stored under service `com.massolabs.promptVibe` |

---

## Quick Smoke (5 min)

1. Launch → enter API key → main window
2. Type prompt → Enhance → wait for result
3. Toggle a section → see highlight
4. Copy All → paste elsewhere → verify format
5. To Cursor (if Cursor installed) → confirm paste

---

## Regression Notes

- Section highlight: green for add, red for remove; scroll to changed text
- Context field highlight: green on Apply & Sort for updated fields
- Output format: `Section Title:\ncontent` per section
