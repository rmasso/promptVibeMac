//
//  ContextParser.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import Foundation

enum ContextParser {
    private static let headers = ["common pain points", "common issues", "tech stack", "key files", "architecture", "pain points", "description", "summary", "key file"]

    /// Parse pasted context from Cursor. Tries JSON first, then heuristic.
    static func parse(_ text: String) -> (name: String, description: String, techStack: String, keyFiles: [String], architectureNotes: String, commonIssues: [String]) {
        if let json = parseJSON(text) { return json }
        return parseHeuristic(text)
    }

    /// Parse structured JSON from context analysis prompt.
    /// Robust: extracts JSON object by finding first `{` and last `}`, strips markdown code blocks.
    private static func parseJSON(_ text: String) -> (name: String, description: String, techStack: String, keyFiles: [String], architectureNotes: String, commonIssues: [String])? {
        var str = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // Strip markdown code blocks
        if str.hasPrefix("```") {
            let prefix = str.hasPrefix("```json") ? "```json" : "```"
            str = String(str.dropFirst(prefix.count))
        }
        if str.hasSuffix("```") { str = String(str.dropLast(3)) }
        str = str.trimmingCharacters(in: .whitespacesAndNewlines)

        // Extract JSON object: from first `{` to last `}` (handles wrapping text)
        guard let startIdx = str.firstIndex(of: "{"),
              let endIdx = str.lastIndex(of: "}"),
              startIdx < endIdx else { return nil }
        str = String(str[startIdx...endIdx])

        // Sanitize: replace smart/curly quotes with straight quotes (common paste issue)
        str = str
            .replacingOccurrences(of: "\u{201C}", with: "\"")  // "
            .replacingOccurrences(of: "\u{201D}", with: "\"")  // "
            .replacingOccurrences(of: "\u{2018}", with: "'")   // '
            .replacingOccurrences(of: "\u{2019}", with: "'")   // '

        // Fix literal newlines inside JSON strings (LLMs often emit these; JSON requires \n)
        str = sanitizeLiteralNewlinesInStrings(str)

        struct ContextJSON: Codable {
            var name: String?
            var description: String?
            var techStack: String?
            var keyFiles: [String]?
            var architectureNotes: String?
            var commonIssues: [String]?
        }

        guard let data = str.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(ContextJSON.self, from: data) else { return nil }

        return (
            decoded.name ?? "",
            decoded.description ?? "",
            decoded.techStack ?? "",
            decoded.keyFiles ?? [],
            decoded.architectureNotes ?? "",
            decoded.commonIssues ?? []
        )
    }

    /// Replaces literal newlines inside JSON string values with escaped \\n.
    /// LLMs often emit multi-line strings; JSON requires newlines to be escaped.
    private static func sanitizeLiteralNewlinesInStrings(_ json: String) -> String {
        var result = ""
        var i = json.startIndex
        var inString = false
        var escapeNext = false

        while i < json.endIndex {
            let c = json[i]
            if escapeNext {
                result.append(c)
                escapeNext = false
            } else if c == "\\" && inString {
                result.append(c)
                escapeNext = true
            } else if c == "\"" {
                inString.toggle()
                result.append(c)
            } else if (c == "\n" || c == "\r") && inString {
                if c == "\r" && json.index(after: i) < json.endIndex && json[json.index(after: i)] == "\n" {
                    i = json.index(after: i)
                }
                result.append("\\n")
            } else {
                result.append(c)
            }
            i = json.index(after: i)
        }
        return result
    }

    /// Fallback: heuristic parse by section headers.
    private static func parseHeuristic(_ text: String) -> (name: String, description: String, techStack: String, keyFiles: [String], architectureNotes: String, commonIssues: [String]) {
        let lines = text.components(separatedBy: .newlines)
        var description = ""
        var techStack = ""
        var keyFiles: [String] = []
        var architectureNotes = ""
        var commonIssues: [String] = []

        var section = ""
        var blockLines: [String] = []

        func flush() {
            let block = blockLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            switch section.lowercased() {
            case "tech stack", "tech":
                techStack = block
            case "key files", "key file":
                keyFiles = block.split(separator: "\n")
                    .map { $0.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "- ", with: "") }
                    .filter { !$0.isEmpty }
            case "architecture":
                architectureNotes = block
            case "common pain points", "common issues", "pain points":
                commonIssues = block.split(separator: "\n")
                    .map { $0.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "- ", with: "") }
                    .filter { !$0.isEmpty }
            case "description", "summary":
                description = block
            default:
                if !block.isEmpty { description = description.isEmpty ? block : description + "\n\n" + block }
            }
        }

        func normalizeHeader(_ s: String) -> String {
            s.trimmingCharacters(in: .whitespaces)
                .replacingOccurrences(of: ":", with: "")
                .replacingOccurrences(of: "-", with: "")
                .trimmingCharacters(in: .whitespaces)
                .lowercased()
        }

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let lower = trimmed.lowercased()
            if let h = headers.first(where: { lower.hasPrefix($0) || lower.hasPrefix("- \($0)") || lower.hasPrefix("* \($0)") }) {
                flush()
                if let colonIdx = trimmed.firstIndex(of: ":") {
                    let afterColon = trimmed[trimmed.index(after: colonIdx)...].trimmingCharacters(in: .whitespaces)
                    section = h
                    blockLines = afterColon.isEmpty ? [] : [afterColon]
                } else {
                    section = h
                    blockLines = []
                }
            } else {
                blockLines.append(line)
            }
        }
        flush()

        if techStack.isEmpty && keyFiles.isEmpty && architectureNotes.isEmpty && commonIssues.isEmpty && description.isEmpty {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { description = trimmed }
        }

        return ("", description, techStack, keyFiles, architectureNotes, commonIssues)
    }
}
