//
//  MainViewModel.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import AppKit
import Foundation
import Observation

/// Where to send pasted enhanced text from the toolbar.
enum PasteTarget: String, CaseIterable {
    case cursor = "cursor"
    case lastApp = "lastApp"

    var displayName: String {
        switch self {
        case .cursor: return "Cursor"
        case .lastApp: return "Last app"
        }
    }
}

@Observable
@MainActor
final class MainViewModel {
    var projects: [Project] = []
    var currentProject: Project?
    var promptText: String = ""
    var contextCopied: Bool = false
    var quickImportText: String = ""
    var sidebarCollapsed: Bool = false
    /// When true, "Update project context" section is expanded (Copy prompt, To Cursor, paste JSON, Apply & Sort).
    var contextUpdateExpanded: Bool = false
    /// Field IDs to show green highlight (e.g. "description", "techStack"). Cleared after ~1s.
    var contextFieldsHighlight: Set<String>? = nil

    /// Auto-detected mode from prompt text (weighted keyword heuristics).
    var detectedMode: PromptMode { ModeDetector.detect(from: promptText) }
    var hasAPIKey: Bool { KeychainService.getAPIKey() != nil }
    var showOnboarding: Bool = false
    var showPasteConfirmation: Bool = false
    var showAccessibilityNeeded: Bool = false
    var pasteFeedback: Bool = false
    /// Stored property for the menu bar popover — set directly from enhance() so NSHostingController can observe it without chained Observation.
    var menuBarEnhancedText: String = ""
    /// Where to paste enhanced text from toolbar: Cursor (activate then paste) or Last app (paste to focused field only). Stored so UI updates instantly; persisted in Settings.
    var pasteTarget: PasteTarget = .cursor {
        didSet {
            var s = ProjectStorageService.loadSettings()
            s.pasteTarget = pasteTarget.rawValue
            try? ProjectStorageService.saveSettings(s)
        }
    }

    private let enhancementVM = EnhancementViewModel()

    var enhancementViewModel: EnhancementViewModel { enhancementVM }

    init() {
        loadProjects()
        createDefaultProjectIfNeeded()
        loadPasteTargetFromSettings()
    }

    private func loadPasteTargetFromSettings() {
        let raw = ProjectStorageService.loadSettings().pasteTarget
        if let t = PasteTarget(rawValue: raw ?? "cursor") {
            pasteTarget = t
        }
    }

    func loadProjects() {
        projects = (try? ProjectStorageService.loadProjects()) ?? []
        let settings = ProjectStorageService.loadSettings()
        if let lastId = settings.lastProjectId,
           let p = projects.first(where: { $0.id == lastId }) {
            currentProject = p
        } else {
            currentProject = projects.first
        }
    }

    func selectProject(_ project: Project) {
        currentProject = project
        contextUpdateExpanded = false
        contextFieldsHighlight = nil
        var proj = project
        proj.lastUsed = Date()
        try? ProjectStorageService.saveProject(proj)
        var s = ProjectStorageService.loadSettings()
        s.lastProjectId = project.id
        try? ProjectStorageService.saveSettings(s)
    }

    func createDefaultProjectIfNeeded() {
        if projects.isEmpty {
            let p = Project(
                name: "My First Project",
                description: "Add your project description",
                techStack: "e.g. React 18 + Tailwind + Node 20",
                keyFiles: ["src/App.tsx"],
                architectureNotes: "",
                commonIssues: []
            )
            try? ProjectStorageService.saveProject(p)
            loadProjects()
            currentProject = projects.first
        }
    }

    func checkOnboarding() {
        showOnboarding = !hasAPIKey
    }

    func updateProject(_ project: Project) {
        try? ProjectStorageService.saveProject(project)
        if let idx = projects.firstIndex(where: { $0.id == project.id }) {
            projects[idx] = project
        }
        if currentProject?.id == project.id {
            currentProject = project
        }
    }

    func deleteProject(_ project: Project) {
        try? ProjectStorageService.deleteProject(project)
        projects.removeAll { $0.id == project.id }
        if currentProject?.id == project.id {
            currentProject = projects.first
        }
    }

    /// Returns the context analysis prompt text (for copy or paste to Cursor).
    private func contextAnalysisPrompt(projectName: String) -> String {
        """
        Describe this project as structured JSON. Look for relevant info in the codebase, memory banks (.cursor/memory-bank/), PRD, README, and project docs. Infer from what you find. Return ONLY valid JSON (no markdown, no extra text).

        Schema (describe each from what you see):
        - name: Project/repo name
        - description: 1–2 sentence summary of what the app does
        - techStack: Frameworks, runtimes, DBs (e.g. "React 18, Node 20, PostgreSQL")
        - keyFiles: Array of important file paths (entry points, main components, APIs)
        - architectureNotes: Folder structure, patterns, key design decisions
        - commonIssues: Recurring pain points or things to watch for

        Use "" or [] for unknown fields. Be concise.

        {
          "name": "\(projectName)",
          "description": "",
          "techStack": "",
          "keyFiles": [],
          "architectureNotes": "",
          "commonIssues": []
        }
        """
    }

    func copyContextPrompt(projectName: String) {
        let prompt = contextAnalysisPrompt(projectName: projectName)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(prompt, forType: .string)
        contextCopied = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            contextCopied = false
        }
    }

    /// Pastes the context analysis prompt to Cursor (activate + paste). User gets JSON reply there, pastes back here.
    func pasteContextPromptToCursor(projectName: String) {
        if !AccessibilityService.isAccessibilityGranted {
            AccessibilityService.requestAccessibilityPermission()
            showAccessibilityNeeded = true
            return
        }
        let prompt = contextAnalysisPrompt(projectName: projectName)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(prompt, forType: .string)
        _ = AccessibilityService.pasteToFocusedField(prompt, activateCursorFirst: true)
        contextUpdateExpanded = true
    }

    func applyQuickImport() {
        guard var proj = currentProject else { return }
        let parsed = ContextParser.parse(quickImportText)
        var updated: Set<String> = []
        if !parsed.name.isEmpty { proj.name = parsed.name; updated.insert("name") }
        proj.description = parsed.description
        updated.insert("description")
        proj.techStack = parsed.techStack
        updated.insert("techStack")
        proj.keyFiles = parsed.keyFiles
        updated.insert("keyFiles")
        proj.architectureNotes = parsed.architectureNotes
        updated.insert("architectureNotes")
        proj.commonIssues = parsed.commonIssues
        updated.insert("commonIssues")
        updateProject(proj)
        quickImportText = ""
        contextFieldsHighlight = updated
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            contextFieldsHighlight = nil
        }
    }

    func enhance() async {
        guard let proj = currentProject else { return }
        menuBarEnhancedText = ""
        MenuBarBridge.shared.clear()
        MenuBarBridge.shared.setLoading(true)

        // Poll streamingContent and push every chunk to the Combine bridge so
        // NSHostingController re-renders the popover via objectWillChange.
        let streamPoller = Task { @MainActor in
            while !Task.isCancelled {
                if let s = enhancementVM.streamingContent, !s.isEmpty {
                    menuBarEnhancedText = s
                    MenuBarBridge.shared.update(text: s)
                }
                try? await Task.sleep(for: .milliseconds(200))
            }
        }

        await enhancementVM.enhance(
            prompt: promptText,
            project: proj,
            mode: detectedMode
        )

        streamPoller.cancel()
        let finalText = enhancementVM.fullPromptPreview
        let isEmpty = finalText.isEmpty
        //print("[MenuBar DEBUG] MainViewModel.enhance done: finalText.count=\(finalText.count), isEmpty=\(isEmpty)")
        MenuBarBridge.shared.setLoading(false)
        if isEmpty {
            //print("[MenuBar DEBUG] MainViewModel.enhance WARNING: finalText is empty, not pushing to bridge")
        } else {
            menuBarEnhancedText = finalText
            MenuBarBridge.shared.update(text: finalText)
            //print("[MenuBar DEBUG] MainViewModel.enhance pushed to menuBarEnhancedText and MenuBarBridge")
            NotificationCenter.default.post(name: .menuBarBridgeFinalContentDidUpdate, object: nil)
        }
    }

    /// Clears prompt text, enhancement result, and the menu bar text in one call.
    func clearEnhancement() {
        promptText = ""
        enhancementVM.clear()
        menuBarEnhancedText = ""
        MenuBarBridge.shared.clear()
    }

    /// Shows paste confirmation (or accessibility guidance). Paste only, no enhance.
    func pasteToCursor() {
        guard !enhancementVM.fullPromptPreview.isEmpty else { return }
        if !AccessibilityService.isAccessibilityGranted {
            AccessibilityService.requestAccessibilityPermission()
            showAccessibilityNeeded = true
            return
        }
        showPasteConfirmation = true
    }

    /// Called when user confirms paste. Pastes enhanced prompt to Cursor.
    func confirmPaste() {
        showPasteConfirmation = false
        performPasteToCursor()
    }

    /// Pastes enhanced prompt to Cursor immediately (no confirmation). Used from menu bar. If accessibility not granted, opens main window and shows accessibility sheet.
    func pasteToCursorDirectly() {
        guard !enhancementVM.fullPromptPreview.isEmpty else { return }
        if !AccessibilityService.isAccessibilityGranted {
            AccessibilityService.requestAccessibilityPermission()
            showAccessibilityNeeded = true
            openMainWindowForAccessibility?()
            return
        }
        performPasteToCursor()
    }

    /// Callback set by menu bar so it can open the main window when accessibility is needed (e.g. from toolbar paste).
    var openMainWindowForAccessibility: (() -> Void)?

    private func performPasteToCursor() {
        let text = enhancementVM.fullPromptPreview
        guard !text.isEmpty else { return }
        enhancementVM.copyAll()
        let activateCursorFirst = (pasteTarget == .cursor)
        _ = AccessibilityService.pasteToFocusedField(text, activateCursorFirst: activateCursorFirst)
        pasteFeedback = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            pasteFeedback = false
        }
    }

    func openAccessibilitySettings() {
        AccessibilityService.openAccessibilitySettings()
    }
}
