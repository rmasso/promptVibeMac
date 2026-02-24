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

// MARK: - Streaming Preview (debounced scroll to avoid "multiple updates per frame")

private struct StreamingPreviewView: View {
    let content: String
    @State private var scrollTask: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ProgressView()
                    .scaleEffect(0.7)
                Text("Receiving...")
                    .font(.caption)
                    .foregroundStyle(Theme.textMuted)
            }
            ScrollViewReader { proxy in
                ScrollView {
                    Text(content)
                        .font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .id("streamBottom")
                }
                .scrollIndicators(.visible)
                .frame(maxHeight: 240)
                .onAppear {
                    proxy.scrollTo("streamBottom", anchor: .bottom)
                }
                .onChange(of: content) { _, _ in
                    scrollTask?.cancel()
                    scrollTask = Task {
                        try? await Task.sleep(for: .milliseconds(80))
                        guard !Task.isCancelled else { return }
                        await MainActor.run {
                            withAnimation(.easeOut(duration: 0.12)) {
                                proxy.scrollTo("streamBottom", anchor: .bottom)
                            }
                        }
                    }
                }
                .onDisappear { scrollTask?.cancel() }
            }
            .background(Theme.background.opacity(0.6))
            .cornerRadius(Theme.cornerRadiusSmall)
        }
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
