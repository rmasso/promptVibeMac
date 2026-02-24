# CursorPromptHelper – Complete macOS App Specification
**App Name:** CursorPromptHelper (short: PromptHelper)  
**Platform:** macOS 14+ (Sequoia ready), SwiftUI, Dark Mode ONLY, minimalist coder aesthetic (black/gray/neon accents, SF Mono font where possible)  
**Target Users:** Developers who juggle 3–10 projects and want dramatically better results from Cursor by never sending vague prompts again.  
**Core Value:** Turn rushed 5-word prompts into professional, context-stacked, technique-rich prompts optimized for Cursor in one click.

## 1. High-Level Vision
A tiny, always-available macOS window (or menu-bar companion in Phase 2) with:
- Instant project switching via animated horizontal card carousel at the top.
- Large central prompt textarea (exactly like Grok’s chat input).
- Collapsible left sidebar showing current project’s full context.
- One “Enhance” button → Grok returns structured JSON → user toggles sections → one-click “Copy All” or “Copy Selected” to clipboard (ready for Cursor).

Phase 1 = rock-solid MVP (manual everything, clipboard only).  
Phase 2 = auto-magic (not in scope for first build).

## 2. Data Model (SwiftData preferred, fallback Codable + JSON files)

```swift
struct Project: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var description: String
    var techStack: String                  // e.g. "React 18 + Tailwind + Node 20 + PostgreSQL"
    var keyFiles: [String]                 // ["src/components/Button.tsx", "app/api/route.ts"]
    var architectureNotes: String
    var commonIssues: [String]             // user-editable list
    var lastUsed: Date
}

Storage:

~/Library/Application Support/CursorPromptHelper/projects/ folder
One project-{id}.json per project + single settings.json for API key (encrypted via Keychain), last project ID, etc.

3. UI Layout (Dark Coder Vibes)

┌─────────────────────────────────────────────────────────────┐
│  [◀] Project Cards Carousel (animated slide)  [Current: MyApp – React/Tailwind] [＋ New] │
├─────────────────────────────────────────────────────────────┤
│ Sidebar (collapsible, Cmd+Option+S)          │ Main Area               │
│ • Project Name (editable)                    │                         │
│ • Description (TextEditor)                   │  ┌───────────────────┐  │
│ • Tech Stack (TextField)                     │  │ Prompt TextArea   │  │
│ • Key Files (multi-line, editable list)      │  │ "button not       │  │
│ • Architecture Notes                         │  │ centered"         │  │
│ • Common Issues (add/remove rows)            │  └───────────────────┘  │
│                                              │  [Enhance] [Clear]      │
├─────────────────────────────────────────────────────────────┤
│ Enhanced Output (appears below or right panel)              │
│ • Toggle switches for every section                         │
│ • Editable text fields per section                          │
│ • Live "Full Prompt Preview" box (read-only, monospaced)    │
│ • [Copy All] [Copy Selected]                                │
│ • Diff pane: Original vs Enhanced (color-highlighted)       │
└─────────────────────────────────────────────────────────────┘

Top bar: minimal, shows current project name + settings gear (API key, appearance).
All animations subtle (SwiftUI .transition .animation).
Keyboard shortcuts: Cmd+Enter = Enhance, Cmd+Shift+P = focus prompt, Cmd+1/2/3… = quick project switch (if <10 projects).

4. User Flows (Phase 1)
First Launch

Onboarding sheet: “Welcome! Enter your xAI Grok API key” → saved to Keychain.
“Create your first project” form → pre-filled example.

Daily Use

Launch → last used project loads instantly.
(Optional) Click carousel → animated switch + context reloads in sidebar.
Type vague prompt → hit Enhance.
Grok returns JSON → sections render as toggleable cards (all enabled by default).
User deselects/edits sections → clicks Copy → paste into Cursor.

Context Setup Helper (Phase 1)

In sidebar: Button “Copy Context Analysis Prompt”
Copies this to clipboard:

Give me a concise summary I can of:
- Tech stack
- Key files/folders
- Main architecture decisions
- Common pain points you've seen

User pastes Cursor’s reply into a “Quick Import” multiline field → app parses with a second lightweight Grok call (or manual) and populates fields.

5. Grok Enhancer Prompt (Critical – paste this verbatim into code)
System Prompt (stored in app bundle or Settings):

You are the world's best prompt engineer specialized in Cursor (the AI code editor).

Given:
- Current Project Context (JSON below)
- User's raw vague prompt

Rules:
1. Detect intent: bug-fix, new-feature, refactor, explain, test, etc.
2. Inject ALL relevant context (tech stack, exact file names, architecture, common issues).
3. Automatically apply the best technique(s):
   - Bug → ReAct + step-by-step debug sequence + typical stack issues
   - New feature → Chain-of-Thought + high-level architecture first
   - Refactor → Contract (strict output format) + Tree-of-Thought
4. Always include logical sequence for Cursor: "1. Understand existing code in these files… 2. Plan changes… 3. Implement… 4. Verify…"
5. Mention likely pitfalls and how to avoid them using the tech stack.

Return ONLY valid JSON (no markdown, no extra text):

{
  "fullPrompt": "The complete ready-to-paste prompt for Cursor...",
  "sections": [
    {
      "id": "context_injection",
      "title": "Project Context",
      "text": "..."
    },
    {
      "id": "intent_and_approach",
      "title": "Detected Intent & Strategy",
      "text": "..."
    },
    {
      "id": "cot_plan",
      "title": "Step-by-Step Plan (CoT)",
      "text": "..."
    },
    {
      "id": "debug_sequence",
      "title": "Debugging / Implementation Sequence",
      "text": "..."
    },
    {
      "id": "typical_issues",
      "title": "Common Pitfalls & Mitigations",
      "text": "..."
    },
    {
      "id": "output_contract",
      "title": "Output Format Contract",
      "text": "..."
    }
  ]
}

User Message to Grok:
Project Context: {JSON.stringify(currentProject)}

User Prompt: {userInput}

App code must handle JSON parsing safely (with fallback error UI).
6. Enhanced Output UI Requirements

Each section: title, toggle (Switch), editable TextEditor (so user can tweak), preview snippet.
“Full Prompt Preview” box at bottom that live-updates with selected sections in logical order + original user prompt woven in.
Buttons always visible: Copy All, Copy Selected.

6a. Inline Diff / Change Highlighting

After enhancement, show a second tab/pane: "Original prompt" vs "Enhanced prompt" with color diff.
- Added context: green background/highlight
- Technique blocks (CoT, contract, debug sequence, etc.): blue accent
- Removed text (if any): red strikethrough in Original pane
Helps users build trust and learn what makes a good prompt.
Diff computed client-side (original vs fullPrompt); technique blocks derived from JSON sections where text matches substrings in fullPrompt.

6b. Mode / Persona Selector (high leverage)

Dropdown or segmented control above prompt area:
- Debug / Fix bug
- Implement feature
- Refactor / Clean code
- Write tests
- Explain code
- Architecture / Planning
- Documentation / Comments

Each mode changes the system prompt slightly (different CoT structure, contract strictness, verbosity). Lets users get dramatically better results without typing mode instructions every time. Store last-selected mode in settings; default to "Implement feature".

6c. Grok API Configuration

- Model: grok-code-fast-1 (256K context, functions, structured, reasoning)
- Endpoint: https://api.x.ai/v1/chat/completions
- Auth: Bearer token (API key from Keychain)

7. Technical Implementation Notes

Architecture: SwiftUI + Observation (Observable macro), single @MainActor ViewModel.
API Calls: URLSession + async/await, streaming optional but not required for MVP.
Storage: SwiftData (preferred) or simple JSON FileManager + Codable.
Keychain:KeychainAccess or built-in for API key.
Error Handling: Graceful (API down, invalid JSON, rate limit, no projects).
Menu Bar (Phase 1 optional): Add NSStatusItem with “Enhance Last Prompt” global action.
Global Hotkey (Phase 1 optional):HotKey package – Cmd+Shift+Space brings app forward and focuses prompt.

8. Phase 2 Features (Document but do NOT implement yet)

Menu-bar mode + global hotkey that enhances clipboard content automatically.
AppleScript best-effort paste directly into Cursor’s chat/composer (focus Cursor → Cmd+V).
Auto-import: “Scan Current Cursor Workspace” button (copies analysis prompt + optional second Grok parse).
Enhancement history with thumbs up/down (future fine-tuning).
Project sharing via JSON export/import.
iOS companion (read-only prompts).

9. Non-Functional Requirements

Launch < 800 ms.
Zero telemetry/tracking.
Fully offline except Grok calls.
Supports 20+ projects without lag.
Beautiful dark theme, no light mode toggle.

10. Deliverables Cursor Should Generate

Full Xcode project (SwiftUI, macOS).
All views + ViewModels.
Grok service layer with exact prompts.
Project persistence.
Onboarding + settings.
README with build instructions and how to add API key.

Start building from the top: create the project, data model, then main window with the carousel and prompt area. Use the exact Grok system prompt above.