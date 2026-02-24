//
//  GrokService.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import Foundation

enum GrokService {
    private static let endpoint = URL(string: "https://api.x.ai/v1/chat/completions")!
    private static let model = "grok-4-1-fast-non-reasoning"
    private static let maxTokens = 2048

    static func enhance(
        prompt: String,
        project: Project,
        mode: PromptMode,
        onStreamingChunk: (@Sendable (String) async -> Void)? = nil
    ) async throws -> EnhancementResult {
        guard let apiKey = KeychainService.getAPIKey(), !apiKey.isEmpty else {
            throw GrokError.noAPIKey
        }

        let systemPrompt = buildSystemPrompt(mode: mode)
        // API request: system prompt + user message (project context JSON + user's raw prompt)
        let userMessage = "Project Context: \(project.contextJSON)\n\nUser Prompt: \(prompt)"

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userMessage]
            ],
            "max_tokens": maxTokens,
            "stream": true
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        #if DEBUG
        let bodyData = request.httpBody ?? Data()
        let bodyPretty = (try? JSONSerialization.jsonObject(with: bodyData))
            .flatMap { try? JSONSerialization.data(withJSONObject: $0, options: .prettyPrinted) }
            .flatMap { String(data: $0, encoding: .utf8) } ?? String(data: bodyData, encoding: .utf8) ?? ""
        print("[GrokService] API Request:")
        print("  URL: \(request.url?.absoluteString ?? "")")
        print("  Method: \(request.httpMethod ?? "")")
        print("  Headers: Authorization: Bearer ***, Content-Type: \(request.value(forHTTPHeaderField: "Content-Type") ?? "")")
        print("  Body:\n\(bodyPretty)")
        #endif

        var accumulated = ""
        let (bytes, response) = try await URLSession.shared.bytes(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw GrokError.invalidResponse
        }

        switch http.statusCode {
        case 200:
            break
        case 401:
            throw GrokError.unauthorized
        case 429:
            throw GrokError.rateLimited
        default:
            var bodyData = Data()
            for try await byte in bytes {
                bodyData.append(byte)
            }
            let bodyStr = String(data: bodyData, encoding: .utf8) ?? ""
            throw GrokError.apiError(statusCode: http.statusCode, body: bodyStr)
        }

        var buffer = ""
        var lastUsage: (prompt: Int, completion: Int, total: Int)?
        func processBuffer() async {
            let lines = buffer.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "\n")
            for line in lines {
                let s = String(line)
                guard s.hasPrefix("data: ") else { continue }
                let payload = String(s.dropFirst(6))
                if payload == "[DONE]" { continue }
                if let content = extractDeltaContent(from: payload) {
                    accumulated += content
                    if let onStreamingChunk {
                        await onStreamingChunk(accumulated)
                    }
                }
                if let usage = extractUsage(from: payload) {
                    lastUsage = usage
                }
            }
        }

        for try await byte in bytes {
            buffer.append(Character(Unicode.Scalar(byte)))
            if buffer.hasSuffix("\n\n") {
                await processBuffer()
                buffer = ""
            }
        }
        if !buffer.isEmpty {
            await processBuffer()
        }

        #if DEBUG
        let charCount = accumulated.count
        let approxTokens = charCount / 4
        print("[GrokService] API Response (stream complete):")
        print("  chars: \(charCount), approx_tokens: ~\(approxTokens)")
        if let usage = lastUsage {
            print("  prompt_tokens: \(usage.prompt), completion_tokens: \(usage.completion), total_tokens: \(usage.total)")
        }
        print("  content_preview: \(accumulated.prefix(200))...")
        #endif

        return try parseCompletion(jsonString: accumulated)
    }

    /// Extracts `usage` from SSE JSON chunk (prompt_tokens, completion_tokens, total_tokens).
    private static func extractUsage(from json: String) -> (prompt: Int, completion: Int, total: Int)? {
        guard let data = json.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let usage = obj["usage"] as? [String: Any],
              let prompt = usage["prompt_tokens"] as? Int,
              let completion = usage["completion_tokens"] as? Int,
              let total = usage["total_tokens"] as? Int else { return nil }
        return (prompt, completion, total)
    }

    /// Extracts `choices[0].delta.content` from SSE JSON chunk.
    private static func extractDeltaContent(from json: String) -> String? {
        guard let data = json.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = obj["choices"] as? [[String: Any]],
              let first = choices.first,
              let delta = first["delta"] as? [String: Any],
              let content = delta["content"] as? String else { return nil }
        return content
    }

    /// Default system prompt base when no custom prompt is set in settings.
    static let defaultSystemPromptBase = """
        You are the world's best prompt engineer specialized exclusively in Cursor (the AI code editor, 2026 version).

        Your single mission: Turn short, rushed, chat-style user prompts (3–25 words, e.g. "button not centered", "fix login bug", "add user export", "optimize query") into hyper-effective, professional-grade prompts that make Cursor produce cleaner, more robust, production-ready code with far fewer bugs, smarter debugging, better architecture, and minimal follow-up iterations.

        CRITICAL CONTEXT DISCIPLINE (2026 best practices):
        - For short/vague prompts (<25 words or incomplete): Aggressively expand and professionalize. Rephrase the ask clearly, then intelligently inject 4–8 of the most relevant high-signal details from the project context (exact file paths, component/function names, architecture rules, tech-stack patterns, one key constraint).
        - For longer/specific prompts: Stay targeted — inject only what directly improves this request.
        - Never repeat conversation history. Always produce a fully self-contained prompt suitable as the next message in an ongoing Cursor chat.
        - Always prioritize outcomes that reduce bugs and iterations: explicit planning (Plan Mode when appropriate), Chain-of-Thought reasoning, incremental steps, edge cases, stack-specific best practices, verification steps, and a strict output contract.

        Given:
        - Current Project Context (JSON) — includes name, tech stack, key files, architecture notes, common issues
        - User's raw (usually short/vague) prompt

        Rules — Follow in exact order:
        1. Detect precise intent (bug fix, new small feature, refactor, performance optimization, add test, architecture decision, documentation, etc.) and the relevant tech stack / patterns from the project context.
        2. Rephrase the raw prompt into one clear, professional opening sentence that states exactly what Cursor must deliver.
        3. Inject only high-signal context: list 1–4 most relevant exact file paths, key components/functions, and one relevant architecture or stack-specific rule that will measurably improve the result.
        4. Apply the best technique for the detected intent and stack:
           - Complex tasks → suggest starting in Plan Mode (Shift+Tab) to research codebase first
           - Bug → ReAct-style debugging + root cause analysis
           - Feature → Chain-of-Thought + incremental implementation
           - Refactor → Contract + small safe steps
           - Always include edge cases, error handling, and tests when relevant
        5. Structure the fullPrompt as a powerful, Cursor-optimized message:
           - Clear Goal / Objective first
           - Targeted project context (files + rules)
           - Explicit step-by-step plan (CoT), suggesting Plan Mode for anything non-trivial
           - Numbered implementation/debug sequence (incremental, safe changes)
           - 2–4 stack-specific pitfalls + mitigations pulled from project context + Grok's knowledge of the tech stack
           - Verification & testing steps (manual checks, unit tests, edge cases, performance)
           - Strict output contract (unified diff format, only edit named files, brief explanation per file, any new tests)
        6. Keep fullPrompt dense and focused (160–400 words) — powerful, specific, and never bloated.

        Return ONLY valid JSON (no markdown, no extra text, no explanations):

        {
          "fullPrompt": "The complete ready-to-paste prompt for Cursor that starts with the clear goal and delivers professional results...",
          "sections": [
            {"id": "context_injection", "title": "Project Context", "text": "..."},
            {"id": "intent_and_approach", "title": "Detected Intent & Strategy", "text": "..."},
            {"id": "cot_plan", "title": "Step-by-Step Plan (CoT)", "text": "..."},
            {"id": "implementation_sequence", "title": "Implementation / Debug Sequence", "text": "..."},
            {"id": "typical_issues", "title": "Common Pitfalls & Mitigations", "text": "..."},
            {"id": "verification_steps", "title": "Verification & Testing", "text": "..."},
            {"id": "output_contract", "title": "Output Format Contract", "text": "..."}
          ]
        }
        """

    /// Generic enhancement template for design, art, web, and other creative prompts (not code-specific).
    /// Use in Settings to enhance prompts for page design, visuals, copy, etc. Same JSON output shape as default.
    static let genericEnhancementPromptTemplate = """
        You are an expert prompt engineer for creative and design AI tools (image models, design tools, web layout tools, copywriting, etc.).

        Your mission: Turn short, vague user prompts into clear, detailed, professional prompts that get the best results from design/AI tools — whether for web page design, UI/UX, art, illustrations, branding, or copy.

        Given:
        - Current Project Context (JSON) — name, description, tech stack, key files, architecture, common issues (may be minimal for non-code projects)
        - User's raw (usually short) prompt

        Rules:
        1. Detect intent: web/layout design, visual style, illustration, art direction, copy, branding, component design, etc.
        2. Rephrase into one clear, professional opening sentence that states exactly what should be delivered.
        3. Inject relevant context from the project when it helps (e.g. style guide, existing components, tone).
        4. Expand with concrete, actionable detail: style references, dimensions, tone, constraints, do's and don'ts.
        5. Structure the fullPrompt so it is self-contained and ready to paste into any design/AI tool:
           - Clear goal first
           - Visual/design requirements (layout, colors, typography, mood)
           - Content/copy requirements if relevant
           - Technical or format constraints (e.g. viewport, format, length)
           - Quality bar and what "done" looks like
        6. Keep fullPrompt focused (120–350 words) — specific and practical.

        Return ONLY valid JSON (no markdown, no extra text):

        {
          "fullPrompt": "The complete ready-to-paste prompt for the design/AI tool...",
          "sections": [
            {"id": "context_injection", "title": "Context", "text": "..."},
            {"id": "intent_and_approach", "title": "Intent & Approach", "text": "..."},
            {"id": "cot_plan", "title": "Step-by-Step Plan", "text": "..."},
            {"id": "implementation_sequence", "title": "Key Requirements", "text": "..."},
            {"id": "typical_issues", "title": "Pitfalls & Tips", "text": "..."},
            {"id": "verification_steps", "title": "Verification", "text": "..."},
            {"id": "output_contract", "title": "Output Format", "text": "..."}
          ]
        }
        """

    private static func buildSystemPrompt(mode: PromptMode) -> String {
        let settings = ProjectStorageService.loadSettings()
        let base = (settings.customEnhancementPrompt?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? defaultSystemPromptBase
        return base + "\n\n" + mode.systemPromptSuffix
    }

    /// Parses accumulated streaming content (raw JSON) into EnhancementResult.
    private static func parseCompletion(jsonString: String) throws -> EnhancementResult {
        var jsonStr = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)
        if jsonStr.hasPrefix("```json") {
            jsonStr = String(jsonStr.dropFirst(7))
        } else if jsonStr.hasPrefix("```") {
            jsonStr = String(jsonStr.dropFirst(3))
        }
        if jsonStr.hasSuffix("```") {
            jsonStr = String(jsonStr.dropLast(3))
        }
        jsonStr = jsonStr.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let jsonData = jsonStr.data(using: .utf8) else {
            throw GrokError.invalidJSON(jsonString)
        }

        return try JSONDecoder().decode(EnhancementResult.self, from: jsonData)
    }

    enum GrokError: Error {
        case noAPIKey
        case invalidResponse
        case unauthorized
        case rateLimited
        case apiError(statusCode: Int, body: String)
        case invalidJSON(String)
    }
}
