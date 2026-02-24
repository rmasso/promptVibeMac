//
//  PromptAreaView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import AppKit
import SwiftUI

struct PromptAreaView: View {
    @Binding var promptText: String
    let constructedPrompt: String
    let hasResult: Bool
    let detectedMode: PromptMode
    let sectionChangeHighlight: SectionChangeKind?
    let lastChangedSectionId: String?
    let getSectionRange: (String) -> NSRange?  /// Returns range of section in combined prompt string
    let onEnhance: () async -> Void
    let onPasteToCursor: (() -> Void)?
    let onClear: () -> Void
    let onCopyAll: () -> Void
    let onCopySelected: () -> Void
    let isLoading: Bool

    @State private var loadingPulse = false
    @State private var copyAllFeedback = false
    @State private var copySelectedFeedback = false
    @State private var clearFeedback = false

    /// Range and color for section highlight when toggling sections.
    private var highlightRange: NSRange? {
        guard let id = lastChangedSectionId, sectionChangeHighlight != nil else { return nil }
        return getSectionRange(id)
    }
    private var highlightColor: NSColor? {
        guard sectionChangeHighlight != nil else { return nil }
        return sectionChangeHighlight == .added
            ? NSColor(red: 0.2, green: 0.7, blue: 0.4, alpha: 0.4)
            : NSColor(red: 0.9, green: 0.3, blue: 0.4, alpha: 0.4)
    }

    /// Combined content: user prompt + enhanced text in one box
    private var combinedBinding: Binding<String> {
        Binding(
            get: {
                guard hasResult, !constructedPrompt.isEmpty else { return promptText }
                return promptText + "\n\n" + constructedPrompt
            },
            set: { newValue in
                guard hasResult, !constructedPrompt.isEmpty else {
                    promptText = newValue
                    return
                }
                let separator = "\n\n" + constructedPrompt
                if newValue.hasSuffix(separator) {
                    promptText = String(newValue.dropLast(separator.count))
                } else if let range = newValue.range(of: separator) {
                    promptText = String(newValue[..<range.lowerBound])
                } else {
                    promptText = newValue
                }
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            Text("Prompt")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(Theme.textMuted)
                .accessibilityHidden(true)

            // Single prompt box: user input + enhanced text + buttons
            VStack(alignment: .leading, spacing: 0) {
                SpellCheckTextView(
                    text: combinedBinding,
                    font: .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular),
                    minHeight: hasResult ? 140 : 100,
                    maxHeight: hasResult ? 260 : 160,
                    highlightRange: highlightRange,
                    highlightColor: highlightColor
                )
                .frame(minHeight: hasResult ? 140 : 100, maxHeight: hasResult ? 260 : 160)
                .padding(12)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(
                            isLoading
                                ? Theme.accent.opacity(loadingPulse ? 0.7 : 0.25)
                                : Theme.border,
                            lineWidth: isLoading ? 1.5 : 1
                        )
                        .animation(
                            isLoading
                                ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true)
                                : .easeInOut(duration: 0.2),
                            value: loadingPulse
                        )
                )
                .accessibilityLabel("Prompt input")
                .accessibilityHint("Type your prompt. Enhanced content appears below when available.")
                .onChange(of: isLoading) { _, newValue in
                    loadingPulse = newValue
                }

                // Buttons inside the prompt box
                HStack(spacing: Theme.spacingTight) {
                    PrimaryButton(
                        title: "Enhance",
                        action: { Task { await onEnhance() } },
                        isEnabled: !promptText.isEmpty && !isLoading,
                        icon: "sparkles"
                    )
                    .keyboardShortcut(.return, modifiers: .command)

                    SecondaryButton(
                        title: clearFeedback ? "Cleared" : "Clear",
                        action: {
                            withAnimation(.easeOut(duration: 0.15)) {
                                promptText = ""
                                onClear()
                                clearFeedback = true
                            }
                            Task {
                                try? await Task.sleep(for: .seconds(1.5))
                                withAnimation(.easeOut(duration: 0.2)) {
                                    clearFeedback = false
                                }
                            }
                        },
                        icon: clearFeedback ? "checkmark" : "trash"
                    )
                    .keyboardShortcut("k", modifiers: .command)

                    if hasResult {
                        copyButton(title: "Copy All", icon: "doc.on.doc", isPrimary: true, feedback: $copyAllFeedback, action: onCopyAll)
                        copyButton(title: "Copy Selected", icon: "doc.on.clipboard", isPrimary: false, feedback: $copySelectedFeedback, action: onCopySelected)
                        if let onPasteToCursor {
                            SecondaryButton(title: "To Cursor", action: onPasteToCursor, icon: "arrow.right.doc.on.clipboard")
                                .keyboardShortcut("p", modifiers: [.command, .shift])
                        }
                    }

                    if isLoading {
                        ProgressView()
                            .scaleEffect(0.85)
                            .transition(.scale(scale: 0.7).combined(with: .opacity))
                    }
                }
                .padding(12)
                .animation(.spring(response: 0.3, dampingFraction: 0.75), value: isLoading)
                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: hasResult)
            }
            .background(Theme.surface)
            .cornerRadius(Theme.cornerRadius)
            .shadow(color: Theme.shadowColor.opacity(0.8), radius: 6, x: 0, y: 2)

            // Mode badge
            if !promptText.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "wand.and.stars")
                        .font(.caption2)
                        .foregroundStyle(Theme.accent.opacity(0.8))
                    Text("Auto: \(detectedMode.displayName)")
                        .font(.caption2)
                        .foregroundStyle(Theme.textMuted)
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .opacity
                ))
                .id("mode-\(detectedMode.displayName)")
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: detectedMode.displayName)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: promptText.isEmpty)
    }

    @ViewBuilder
    private func copyButton(title: String, icon: String, isPrimary: Bool, feedback: Binding<Bool>, action: @escaping () -> Void) -> some View {
        let showing = feedback.wrappedValue
        Group {
            if isPrimary {
                PrimaryButton(
                    title: showing ? "Copied" : title,
                    action: {
                        action()
                        showFeedback(feedback)
                    },
                    icon: showing ? "checkmark" : icon
                )
            } else {
                SecondaryButton(
                    title: showing ? "Copied" : title,
                    action: {
                        action()
                        showFeedback(feedback)
                    },
                    icon: showing ? "checkmark" : icon
                )
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                .stroke(showing ? Theme.accent : .clear, lineWidth: 2)
        )
        .animation(.easeOut(duration: 0.2), value: showing)
    }

    private func showFeedback(_ binding: Binding<Bool>) {
        withAnimation(.easeOut(duration: 0.15)) {
            binding.wrappedValue = true
        }
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation(.easeOut(duration: 0.2)) {
                binding.wrappedValue = false
            }
        }
    }
}
