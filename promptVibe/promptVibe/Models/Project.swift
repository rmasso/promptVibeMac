//
//  Project.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import Foundation

struct Project: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var description: String
    var techStack: String
    var keyFiles: [String]
    var architectureNotes: String
    var commonIssues: [String]
    var lastUsed: Date

    init(
        id: UUID = UUID(),
        name: String,
        description: String = "",
        techStack: String = "",
        keyFiles: [String] = [],
        architectureNotes: String = "",
        commonIssues: [String] = [],
        lastUsed: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.techStack = techStack
        self.keyFiles = keyFiles
        self.architectureNotes = architectureNotes
        self.commonIssues = commonIssues
        self.lastUsed = lastUsed
    }

    var isContextEmpty: Bool {
        description.trimmingCharacters(in: .whitespaces).isEmpty
            && techStack.trimmingCharacters(in: .whitespaces).isEmpty
            && keyFiles.isEmpty
            && architectureNotes.trimmingCharacters(in: .whitespaces).isEmpty
            && commonIssues.isEmpty
    }

    /// Context JSON for Grok API
    var contextJSON: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(self),
              let str = String(data: data, encoding: .utf8) else { return "{}" }
        return str
    }
}
