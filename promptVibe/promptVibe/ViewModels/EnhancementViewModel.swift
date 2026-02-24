//
//  EnhancementViewModel.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import AppKit
import Foundation
import Observation

enum SectionChangeKind {
    case added
    case removed
}

@Observable
@MainActor
final class EnhancementViewModel {
    var userType: UserType
    var result: EnhancementResult?
    var streamingContent: String?
    var isLoading: Bool = false
    var errorMessage: String?
    var sectionEnabled: [String: Bool] = [:]
    var sectionText: [String: String] = [:]
    /// Set when a section is toggled; used for prompt-area highlight (add=green, remove=red). Cleared after ~1s.
    var sectionChangeHighlight: SectionChangeKind? = nil
    /// Section ID being highlighted; used to compute the text range for scroll + highlight.
    var lastChangedSectionId: String? = nil

    init() {
        let settings = ProjectStorageService.loadSettings()
        self.userType = (settings.userType.flatMap { UserType(rawValue: $0) }) ?? .aiDeveloper
    }

    func setUserType(_ type: UserType) {
        userType = type
        var settings = ProjectStorageService.loadSettings()
        settings.userType = type.rawValue
        try? ProjectStorageService.saveSettings(settings)
    }

    var fullPromptPreview: String {
        guard let res = result else { return "" }
        let enabled = res.sections
            .filter { sectionEnabled[$0.id] ?? true }
        return enabled
            .map { section in
                let text = sectionText[section.id] ?? section.text
                return "\(section.title):\n\(text)"
            }
            .joined(separator: "\n\n")
    }

    var originalPrompt: String = ""

    func enhance(prompt: String, project: Project, mode: PromptMode) async {
        originalPrompt = prompt
        result = nil
        streamingContent = nil
        errorMessage = nil
        isLoading = true
        defer {
            isLoading = false
            streamingContent = nil
            //print("[MenuBar DEBUG] EnhancementViewModel defer: isLoading=false, streamingContent=nil")
        }

        do {
            let res = try await GrokService.enhance(
                prompt: prompt,
                project: project,
                mode: mode,
                onStreamingChunk: { [weak self] accumulated in
                    Task { @MainActor in
                        self?.streamingContent = accumulated
                    }
                }
            )
            result = res
            for s in res.sections {
                sectionEnabled[s.id] = true
                sectionText[s.id] = s.text
            }
            let previewLen = fullPromptPreview.count
            //print("[MenuBar DEBUG] API returned: result set, fullPromptPreview.count=\(previewLen)")
        } catch let e as GrokService.GrokError {
            errorMessage = switch e {
            case .noAPIKey: "No API key. Add your xAI Grok API key in Settings."
            case .unauthorized: "Invalid API key."
            case .rateLimited: "Rate limited. Try again shortly."
            case .apiError(let code, let body): "API error \(code): \(body.prefix(200))"
            case .invalidJSON(let c): "Could not parse response: \(c.prefix(100))..."
            case .invalidResponse: "Invalid response from API."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleSection(_ id: String, enabled: Bool) {
        lastChangedSectionId = id
        sectionChangeHighlight = enabled ? .added : .removed

        if enabled {
            sectionEnabled[id] = true
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.2))
                sectionChangeHighlight = nil
                lastChangedSectionId = nil
            }
        } else {
            // Delay removal so the view can highlight the text before it disappears
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(0.55))
                sectionEnabled[id] = false
                try? await Task.sleep(for: .seconds(0.7))
                sectionChangeHighlight = nil
                lastChangedSectionId = nil
            }
        }
    }

    /// Returns the character range of the given section in the combined string (prompt + "\n\n" + constructed).
    func rangeOfSection(id: String, prompt: String, constructed: String) -> NSRange? {
        guard let res = result,
              let section = res.sections.first(where: { $0.id == id }) else { return nil }
        let text = sectionText[id] ?? section.text
        let sectionStr = "\(section.title):\n\(text)"
        let combined = prompt + "\n\n" + constructed
        guard let range = combined.range(of: sectionStr) else { return nil }
        return NSRange(range, in: combined)
    }

    func updateSectionText(_ id: String, text: String) {
        sectionText[id] = text
    }

    func copyAll() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(fullPromptPreview, forType: .string)
    }

    func copySelected() {
        copyAll()
    }

    func clear() {
        result = nil
        streamingContent = nil
        sectionEnabled = [:]
        sectionText = [:]
        sectionChangeHighlight = nil
        lastChangedSectionId = nil
        errorMessage = nil
    }
}
