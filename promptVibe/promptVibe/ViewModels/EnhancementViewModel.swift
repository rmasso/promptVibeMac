//
//  EnhancementViewModel.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import AppKit
import Foundation
import Observation

@Observable
@MainActor
final class EnhancementViewModel {
    var result: EnhancementResult?
    var streamingContent: String?
    var isLoading: Bool = false
    var errorMessage: String?
    var sectionEnabled: [String: Bool] = [:]
    var sectionText: [String: String] = [:]

    var fullPromptPreview: String {
        guard let res = result else { return "" }
        let enabled = res.sections
            .filter { sectionEnabled[$0.id] ?? true }
            .compactMap { sectionText[$0.id] ?? $0.text }
        return enabled.joined(separator: "\n\n")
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
        sectionEnabled[id] = enabled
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
        errorMessage = nil
    }
}
