//
//  OnboardingView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

struct OnboardingView: View {
    @State private var apiKey = ""
    @State private var isEditMode = false
    let onComplete: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: isEditMode ? "key.fill" : "sparkles")
                .font(.system(size: 36))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Theme.accent)

            Text(isEditMode ? "Update API Key" : "Welcome to PromptVibe")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.text)

            Text(isEditMode
                    ? "Replace your current xAI Grok API key."
                    : "Enter your xAI Grok API key to get started.")
                .font(.subheadline)
                .foregroundStyle(Theme.textMuted)
                .multilineTextAlignment(.center)

            SecureField("sk-...", text: $apiKey)
                .textFieldStyle(.plain)
                .font(.system(.body, design: .monospaced))
                .padding(12)
                .frame(width: 320)
                .background(Theme.surface)
                .foregroundStyle(Theme.text)
                .cornerRadius(Theme.cornerRadiusSmall)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                        .stroke(apiKey.isEmpty ? Theme.border : Theme.accent.opacity(0.5), lineWidth: 1)
                )
                .accessibilityLabel("API key input")
                .accessibilityHint("Enter your xAI Grok API key")

            if isEditMode {
                Button("Clear saved key") {
                    try? KeychainService.deleteAPIKey()
                    apiKey = ""
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(Theme.diffRemove.opacity(0.8))
            }

            HStack(spacing: Theme.spacing) {
                SecondaryButton(title: "Cancel", action: onComplete)
                PrimaryButton(
                    title: "Save",
                    action: {
                        if !apiKey.isEmpty {
                            try? KeychainService.saveAPIKey(apiKey)
                        }
                        onComplete()
                    },
                    isEnabled: !apiKey.isEmpty
                )
            }
        }
        .padding(40)
        .frame(width: 440)
        .background(Theme.background)
        .onAppear {
            if let existingKey = KeychainService.getAPIKey() {
                apiKey = existingKey
                isEditMode = true
            }
        }
    }
}
