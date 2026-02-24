//
//  MainViewModel.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import AppKit
import Foundation
import Observation

@Observable
@MainActor
final class MainViewModel {
    var projects: [Project] = []
    var currentProject: Project?
    var promptText: String = ""
    var contextCopied: Bool = false
    var quickImportText: String = ""
    var sidebarCollapsed: Bool = false

    /// Auto-detected mode from prompt text (weighted keyword heuristics).
    var detectedMode: PromptMode { ModeDetector.detect(from: promptText) }
    var hasAPIKey: Bool { KeychainService.getAPIKey() != nil }
    var showOnboarding: Bool = false

    private let enhancementVM = EnhancementViewModel()

    var enhancementViewModel: EnhancementViewModel { enhancementVM }

    init() {}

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

    func copyContextPrompt(projectName: String) {
        let prompt = """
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
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(prompt, forType: .string)
        contextCopied = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            contextCopied = false
        }
    }

    func applyQuickImport() {
        guard var proj = currentProject else { return }
        let parsed = ContextParser.parse(quickImportText)
        if !parsed.name.isEmpty { proj.name = parsed.name }
        proj.description = parsed.description
        proj.techStack = parsed.techStack
        proj.keyFiles = parsed.keyFiles
        proj.architectureNotes = parsed.architectureNotes
        proj.commonIssues = parsed.commonIssues
        updateProject(proj)
        quickImportText = ""
    }

    func enhance() async {
        guard let proj = currentProject else { return }
        await enhancementVM.enhance(
            prompt: promptText,
            project: proj,
            mode: detectedMode
        )
    }
}
