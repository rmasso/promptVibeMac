//
//  ProjectStorageService.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import Foundation

enum ProjectStorageService {
    private static let fileManager = FileManager.default

    static var appSupportURL: URL {
        fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PromptVibe", isDirectory: true)
    }

    static var projectsURL: URL {
        appSupportURL.appendingPathComponent("projects", isDirectory: true)
    }

    static var settingsURL: URL {
        appSupportURL.appendingPathComponent("settings.json", isDirectory: false)
    }

    static func ensureDirectories() throws {
        try fileManager.createDirectory(at: appSupportURL, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: projectsURL, withIntermediateDirectories: true)
    }

    static func loadProjects() throws -> [Project] {
        try ensureDirectories()
        let contents = try fileManager.contentsOfDirectory(at: projectsURL, includingPropertiesForKeys: nil)
        return contents
            .filter { $0.pathExtension == "json" }
            .compactMap { url -> Project? in
                guard let data = try? Data(contentsOf: url),
                      let project = try? JSONDecoder().decode(Project.self, from: data) else { return nil }
                return project
            }
            .sorted { $0.lastUsed > $1.lastUsed }
    }

    static func saveProject(_ project: Project) throws {
        try ensureDirectories()
        let url = projectsURL.appendingPathComponent("project-\(project.id.uuidString).json")
        let data = try JSONEncoder().encode(project)
        try data.write(to: url)
    }

    static func deleteProject(_ project: Project) throws {
        let url = projectsURL.appendingPathComponent("project-\(project.id.uuidString).json")
        try? fileManager.removeItem(at: url)
    }

    struct Settings: Codable {
        var lastProjectId: UUID?
        var selectedMode: String?
        var userType: String?
        /// Custom system prompt for enhancement. Nil or empty = use built-in default.
        var customEnhancementPrompt: String?
        /// Paste target for toolbar: "cursor" or "lastApp". Nil = cursor (default).
        var pasteTarget: String?
    }

    static func loadSettings() -> Settings {
        guard let data = try? Data(contentsOf: settingsURL),
              let settings = try? JSONDecoder().decode(Settings.self, from: data) else {
            return Settings()
        }
        return settings
    }

    static func saveSettings(_ settings: Settings) throws {
        try ensureDirectories()
        let data = try JSONEncoder().encode(settings)
        try data.write(to: settingsURL)
    }
}
