//
//  ModeDetector.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import Foundation

/// Infers PromptMode from prompt text using weighted keyword heuristics.
enum ModeDetector {
    /// Weighted keywords per mode (keyword -> score). Higher = stronger match.
    private static let keywords: [PromptMode: [(String, Int)]] = [
        .debugFix: [
            ("bug", 3), ("debug", 3), ("fix", 2), ("error", 2), ("crash", 2),
            ("broken", 2), ("not working", 2), ("fail", 1), ("issue", 1)
        ],
        .implementFeature: [
            ("add", 2), ("implement", 3), ("create", 2), ("feature", 3),
            ("new", 1), ("build", 2), ("support", 1)
        ],
        .refactor: [
            ("refactor", 3), ("clean", 2), ("simplify", 2), ("rewrite", 2),
            ("improve", 1), ("optimize", 1), ("reduce duplication", 2)
        ],
        .writeTests: [
            ("test", 3), ("tests", 3), ("unit test", 2), ("coverage", 2),
            ("mock", 1), ("assert", 1)
        ],
        .explainCode: [
            ("explain", 3), ("how does", 2), ("what does", 2), ("why", 1),
            ("understand", 1), ("walkthrough", 2)
        ],
        .architecture: [
            ("architecture", 3), ("design", 2), ("plan", 2), ("structure", 1),
            ("high-level", 2), ("approach", 1)
        ],
        .documentation: [
            ("document", 2), ("docstring", 2), ("comment", 2), ("readme", 1),
            ("api docs", 2)
        ]
    ]

    /// Detect intent/mode from prompt text. Returns .implementFeature if no strong match.
    static func detect(from prompt: String) -> PromptMode {
        let text = prompt.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return .implementFeature }

        var scores: [PromptMode: Int] = [:]
        for (mode, pairs) in keywords {
            var total = 0
            for (keyword, weight) in pairs {
                if text.contains(keyword) { total += weight }
            }
            if total > 0 { scores[mode] = total }
        }

        return scores.max(by: { ($0.value, $0.key.rawValue) < ($1.value, $1.key.rawValue) })?.key ?? .implementFeature
    }
}
