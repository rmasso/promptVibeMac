//
//  PromptMode.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import Foundation

enum PromptMode: String, CaseIterable, Codable {
    case debugFix = "debug_fix"
    case implementFeature = "implement_feature"
    case refactor = "refactor"
    case writeTests = "write_tests"
    case explainCode = "explain_code"
    case architecture = "architecture"
    case documentation = "documentation"

    var displayName: String {
        switch self {
        case .debugFix: return "Debug / Fix bug"
        case .implementFeature: return "Implement feature"
        case .refactor: return "Refactor / Clean code"
        case .writeTests: return "Write tests"
        case .explainCode: return "Explain code"
        case .architecture: return "Architecture / Planning"
        case .documentation: return "Documentation / Comments"
        }
    }

    /// Mode-specific system prompt suffix (injected after base prompt)
    var systemPromptSuffix: String {
        switch self {
        case .debugFix:
            return """
            MODE: Debug/Fix bug. Use ReAct-style reasoning, step-by-step debug sequence, and surface typical stack issues. Be concise. Emphasize reproduction, hypothesis, and verification.
            """
        case .implementFeature:
            return """
            MODE: Implement feature. Use Chain-of-Thought with high-level architecture first, then implementation details. Medium contract strictness. Balanced verbosity.
            """
        case .refactor:
            return """
            MODE: Refactor/Clean code. Use Tree-of-Thought for options. Apply strict output contract (file-by-file, before/after). Low verbosity. Preserve behavior.
            """
        case .writeTests:
            return """
            MODE: Write tests. Structure with AAA (Arrange-Act-Assert), fixtures, and edge cases. Strict output format (test names, assertions). Medium verbosity.
            """
        case .explainCode:
            return """
            MODE: Explain code. Focus on understanding, no implementation. Loose contract. Verbose explanations. Cover intent, flow, and trade-offs.
            """
        case .architecture:
            return """
            MODE: Architecture/Planning. High-level only, no implementation code. Loose contract. Medium verbosity. Diagrams, modules, and decisions.
            """
        case .documentation:
            return """
            MODE: Documentation/Comments. Docstring and comment style. Strict format (params, returns, examples). Concise.
            """
        }
    }
}

// MARK: - User Type (extensible; add cases for new personas)

enum UserType: String, CaseIterable, Codable {
    case aiDeveloper = "ai_developer"
    case designer = "designer"

    var icon: String {
        switch self {
        case .aiDeveloper: return "chevron.left.forwardslash.chevron.right"
        case .designer: return "paintbrush.fill"
        }
    }

    var displayName: String {
        switch self {
        case .aiDeveloper: return "AI Developer"
        case .designer: return "Designer"
        }
    }

    /// Persona-specific labels for dynamic copy
    var contextLabel: String {
        switch self {
        case .aiDeveloper: return "your projects"
        case .designer: return "your designs"
        }
    }
}
