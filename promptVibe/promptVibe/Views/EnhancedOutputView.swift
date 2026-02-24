//
//  EnhancedOutputView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

struct EnhancedOutputView: View {
    @Bindable var viewModel: EnhancementViewModel

    var body: some View {
        Group {
            if let result = viewModel.result {
                resultView(result)
            } else if let streaming = viewModel.streamingContent {
                streamingView(streaming)
            } else if let err = viewModel.errorMessage {
                errorView(err)
            }
        }
        .foregroundStyle(Theme.text)
        .animation(.easeInOut(duration: 0.2), value: viewModel.errorMessage)
    }

    @ViewBuilder
    private func resultView(_ result: EnhancementResult) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.spacing) {
                ForEach(Array(result.sections.enumerated()), id: \.element.id) { index, section in
                    SectionCardView(
                        section: section,
                        isEnabled: viewModel.sectionEnabled[section.id] ?? true,
                        text: viewModel.sectionText[section.id] ?? section.text,
                        delay: Double(index) * 0.09,
                        onToggle: { viewModel.toggleSection(section.id, enabled: $0) },
                        onTextChange: { viewModel.updateSectionText(section.id, text: $0) }
                    )
                }
            }
            .padding(.trailing, 4)
        }
        .scrollIndicators(.visible)
        .frame(maxHeight: 380)
    }

    @ViewBuilder
    private func streamingView(_ content: String) -> some View {
        StreamingPreviewView(content: content)
            .frame(minHeight: 280, maxHeight: 450)
    }

    @ViewBuilder
    private func errorView(_ err: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.diffRemove)
            Text(err)
                .foregroundStyle(Theme.diffRemove)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.diffRemove.opacity(0.1))
        .cornerRadius(Theme.cornerRadiusSmall)
        .transition(.move(edge: .top).combined(with: .opacity))
        .accessibilityLabel("Error: \(err)")
    }
}

// MARK: - Streaming Progress (7 sections, user-friendly)

private let streamingSectionOrder: [(id: String, title: String)] = [
    ("context_injection", "Project Context"),
    ("intent_and_approach", "Intent & Strategy"),
    ("cot_plan", "Step-by-Step Plan"),
    ("implementation_sequence", "Implementation Sequence"),
    ("typical_issues", "Pitfalls & Mitigations"),
    ("verification_steps", "Verification & Testing"),
    ("output_contract", "Output Contract")
]

private func completedSections(from content: String) -> Set<String> {
    var done: Set<String> = []
    for (id, _) in streamingSectionOrder {
        if content.contains("\"id\": \"\(id)\"") || content.contains("\"id\":\"\(id)\"") {
            done.insert(id)
        }
    }
    return done
}

private struct StreamingPreviewView: View {
    let content: String
    private var completed: Set<String> { completedSections(from: content) }

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: Theme.spacing) {
                HStack(spacing: 12) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Optimizing your prompt…")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.text)
                }

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(streamingSectionOrder, id: \.id) { item in
                        StreamingSectionRow(
                            title: item.title,
                            isCompleted: completed.contains(item.id),
                            isCurrent: isCurrentSection(item.id)
                        )
                    }
                }
                .padding(Theme.spacing)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.background.opacity(0.6))
                .cornerRadius(Theme.cornerRadius)
            }
            .padding(.trailing, 4)
        }
        .scrollIndicators(.visible)
    }

    private func isCurrentSection(_ id: String) -> Bool {
        guard !completed.contains(id) else { return false }
        for (sectionId, _) in streamingSectionOrder {
            if sectionId == id { return true }
            if !completed.contains(sectionId) { return false }
        }
        return false
    }
}

private struct StreamingSectionRow: View {
    let title: String
    let isCompleted: Bool
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: isCompleted ? "checkmark.circle.fill" : (isCurrent ? "ellipsis.circle" : "circle"))
                .font(.system(size: 16))
                .foregroundStyle(isCompleted ? Theme.accent : (isCurrent ? Theme.textMuted : Theme.textMuted.opacity(0.6)))
            Text(title)
                .font(.subheadline)
                .fontWeight(isCurrent ? .medium : .regular)
                .foregroundStyle(isCompleted ? Theme.text : (isCurrent ? Theme.text : Theme.textMuted.opacity(0.8)))
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Section Card
// Extracted as struct so each card owns its own @State for the staggered entrance.

private struct SectionCardView: View {
    let section: EnhancementResult.EnhancementSection
    let isEnabled: Bool
    let text: String
    let delay: Double
    let onToggle: (Bool) -> Void
    let onTextChange: (String) -> Void

    @State private var appeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Toggle("", isOn: Binding(
                    get: { isEnabled },
                    set: { onToggle($0) }
                ))
                .toggleStyle(.switch)
                Text(section.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(Theme.text)
            }

            TextEditor(text: Binding(
                get: { text },
                set: { onTextChange($0) }
            ))
            .font(.system(.caption, design: .monospaced))
            .scrollContentBackground(.hidden)
            .padding(8)
            .frame(minHeight: 36, maxHeight: 80)
            .background(Theme.background)
            .cornerRadius(Theme.cornerRadiusSmall)
        }
        .padding(Theme.spacingTight)
        .background(Theme.surfaceElevated.opacity(0.6))
        .cornerRadius(Theme.cornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .stroke(Theme.textMuted.opacity(0.12), lineWidth: 1)
        )
        // Staggered entrance: slides from right, fades in
        .opacity(appeared ? 1 : 0)
        .offset(x: appeared ? 0 : 28)
        .onAppear {
            withAnimation(
                .spring(response: 0.46, dampingFraction: 0.72)
                .delay(delay)
            ) {
                appeared = true
            }
        }
    }
}
