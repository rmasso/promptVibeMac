//
//  OnboardingView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

struct OnboardingView: View {
    let isEditMode: Bool
    @Binding var userType: UserType
    let onComplete: () -> Void

    @State private var apiKey = ""
    @State private var selectedPage = 0
    @State private var contentVisible = false
    @State private var goingForward = true
    /// Custom enhancement prompt (settings). Empty = use default.
    @State private var enhancementPromptText = ""
    @State private var showDefaultPrompt = false
    @State private var showGenericPrompt = false

    private let totalPages = 4

    // MARK: - Root

    @ViewBuilder
    private var onboardingContent: some View {
        if isEditMode {
            settingsEditContent
        } else {
            ZStack(alignment: .bottom) {
                pageBackground

                VStack(spacing: 0) {
                    ZStack {
                        if selectedPage == 0 {
                            onboardingWelcomePage().transition(pageTransition)
                        } else if selectedPage == 1 {
                            onboardingFeaturesPage().transition(pageTransition)
                        } else if selectedPage == 2 {
                            onboardingUserTypePage().transition(pageTransition)
                        } else {
                            onboardingAPIKeyPage(showCancel: false).transition(pageTransition)
                        }
                    }
                    .animation(.spring(response: 0.45, dampingFraction: 0.88), value: selectedPage)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    progressDots.padding(.bottom, 28)
                }
            }
            .onChange(of: selectedPage) {
                contentVisible = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) {
                        contentVisible = true
                    }
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) {
                        contentVisible = true
                    }
                }
            }
        }
    }

    var body: some View {
        onboardingContent
            .frame(width: 560, height: isEditMode ? nil : 590)
            .background(Theme.background)
            .preferredColorScheme(.dark)
            .onAppear {
                if let existingKey = KeychainService.getAPIKey() {
                    apiKey = existingKey
                }
                if isEditMode {
                    let settings = ProjectStorageService.loadSettings()
                    enhancementPromptText = settings.customEnhancementPrompt ?? ""
                }
            }
    }

    // MARK: - Settings (edit mode): API Key + Enhancement prompt

    private var settingsEditContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Settings")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Theme.text)

                settingsAPIKeySection
                settingsShortcutsSection
                settingsEnhancementPromptSection
            }
            .padding(40)
            .padding(.bottom, 24)
        }
        .frame(minWidth: 560, maxWidth: 560, minHeight: 420, maxHeight: 620)
    }

    private var settingsAPIKeySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("API Key")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.textMuted)
                .textCase(.uppercase)
                .tracking(0.8)
            SecureField("sk-...", text: $apiKey)
                .textFieldStyle(.plain)
                .font(.system(.body, design: .monospaced))
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(Theme.surface)
                .foregroundStyle(Theme.text)
                .cornerRadius(Theme.cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(apiKey.isEmpty ? Theme.border : Theme.accent.opacity(0.5), lineWidth: 1)
                )
            Button("Clear saved key") {
                try? KeychainService.deleteAPIKey()
                apiKey = ""
            }
            .buttonStyle(.plain)
            .font(.caption)
            .foregroundStyle(Theme.diffRemove.opacity(0.75))
        }
    }

    private var settingsShortcutsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Shortcuts")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.textMuted)
                .textCase(.uppercase)
                .tracking(0.8)
            VStack(alignment: .leading, spacing: 6) {
                shortcutRow("⌘↵", "Enhance")
                shortcutRow("⌘⇧P", "To Cursor")
                shortcutRow("⌘K", "Clear prompt")
                shortcutRow("⌘⌥S", "Toggle sidebar")
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface)
            .cornerRadius(Theme.cornerRadius)
            .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.border, lineWidth: 1))
        }
    }

    private func shortcutRow(_ keys: String, _ action: String) -> some View {
        HStack {
            Text(keys)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(Theme.accent)
            Text(action)
                .font(.caption)
                .foregroundStyle(Theme.text)
        }
    }

    private var settingsEnhancementPromptSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Enhancement prompt")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.textMuted)
                    .textCase(.uppercase)
                    .tracking(0.8)
                Spacer()
                Button("View default") { showDefaultPrompt = true }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(Theme.textMuted)
                Button("View generic") { showGenericPrompt = true }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(Theme.textMuted)
                Button("Use generic template") {
                    enhancementPromptText = GrokService.genericEnhancementPromptTemplate
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(Theme.accent)
                Button("Reset to default") {
                    enhancementPromptText = ""
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(Theme.accent)
            }
            Text("System prompt sent to Grok. Empty = Cursor (code) default. Use generic template for design, art, web.")
                .font(.caption2)
                .foregroundStyle(Theme.textMuted)
            TextEditor(text: $enhancementPromptText)
                .font(.system(.caption, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(10)
                .frame(minHeight: 180, maxHeight: 240)
                .frame(maxWidth: .infinity)
                .background(Theme.surface)
                .foregroundStyle(Theme.text)
                .cornerRadius(Theme.cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(Theme.border, lineWidth: 1)
                )
            HStack(spacing: Theme.spacing) {
                SecondaryButton(title: "Cancel", action: onComplete)
                PrimaryButton(
                    title: "Save & Finish",
                    action: saveSettingsAndFinish,
                    isEnabled: true
                )
            }
            .padding(.top, 8)
        }
        .sheet(isPresented: $showDefaultPrompt) {
            defaultPromptSheet
        }
        .sheet(isPresented: $showGenericPrompt) {
            genericPromptSheet
        }
    }

    private var defaultPromptSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Default enhancement prompt")
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                Spacer()
                Button("Done") { showDefaultPrompt = false }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.accent)
            }
            .padding(.horizontal)
            .padding(.top, 16)
            ScrollView {
                Text(GrokService.defaultSystemPromptBase)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(Theme.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .padding()
            }
            .background(Theme.surface)
            .cornerRadius(Theme.cornerRadius)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .frame(minWidth: 480, minHeight: 400)
        .background(Theme.background)
        .preferredColorScheme(.dark)
    }

    private var genericPromptSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Generic template (design, art, web)")
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                Spacer()
                Button("Done") { showGenericPrompt = false }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.accent)
            }
            .padding(.horizontal)
            .padding(.top, 16)
            ScrollView {
                Text(GrokService.genericEnhancementPromptTemplate)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(Theme.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .padding()
            }
            .background(Theme.surface)
            .cornerRadius(Theme.cornerRadius)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .frame(minWidth: 480, minHeight: 400)
        .background(Theme.background)
        .preferredColorScheme(.dark)
    }

    private func saveSettingsAndFinish() {
        if !apiKey.isEmpty { try? KeychainService.saveAPIKey(apiKey) }
        var settings = ProjectStorageService.loadSettings()
        let trimmed = enhancementPromptText.trimmingCharacters(in: .whitespacesAndNewlines)
        settings.customEnhancementPrompt = trimmed.isEmpty ? nil : trimmed
        try? ProjectStorageService.saveSettings(settings)
        onComplete()
    }

    private var pageTransition: AnyTransition {
        .asymmetric(
            insertion: .move(edge: goingForward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: goingForward ? .leading : .trailing).combined(with: .opacity)
        )
    }

    private func advance(to page: Int) {
        goingForward = page > selectedPage
        selectedPage = page
    }

    // MARK: - Ambient glow background

    private var pageBackground: some View {
        let colors: [Color] = [Theme.accent, Theme.accentBlue, .purple, Theme.accent]
        let glow = selectedPage < colors.count ? colors[selectedPage] : Theme.accent
        return ZStack {
            RadialGradient(
                colors: [glow.opacity(0.13), .clear],
                center: .init(x: 0.5, y: 0.18),
                startRadius: 0,
                endRadius: 300
            )
            .animation(.easeInOut(duration: 0.7), value: selectedPage)
        }
        .allowsHitTesting(false)
    }

    // MARK: - Custom progress dots

    private var progressDots: some View {
        HStack(spacing: 7) {
            ForEach(0..<totalPages, id: \.self) { idx in
                Capsule()
                    .fill(idx == selectedPage ? Theme.accent : Theme.textMuted.opacity(0.25))
                    .frame(width: idx == selectedPage ? 26 : 8, height: 8)
                    .animation(.spring(response: 0.35, dampingFraction: 0.72), value: selectedPage)
            }
        }
    }

    // MARK: - Page 0: Welcome

    private func onboardingWelcomePage() -> some View {
        VStack(spacing: 0) {
            Spacer()

            // Hero icon with layered glow rings
            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(0.06))
                    .frame(width: 148, height: 148)
                    .blur(radius: 28)
                Circle()
                    .stroke(Theme.accent.opacity(0.14), lineWidth: 1)
                    .frame(width: 112, height: 112)
                Circle()
                    .stroke(Theme.accent.opacity(0.08), lineWidth: 1)
                    .frame(width: 88, height: 88)
                Image(systemName: "sparkles")
                    .font(.system(size: 46, weight: .thin))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Theme.accent)
            }
            .stagger(visible: contentVisible, index: 0)

            Text("Welcome to PromptVibe")
                .font(.system(size: 34, weight: .semibold, design: .default))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.center)
                .padding(.top, 28)
                .stagger(visible: contentVisible, index: 1)

            Text("Turn vague prompts into professional,\ncontext-rich instructions for Cursor.")
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(Theme.textMuted)
                .multilineTextAlignment(.center)
                .lineSpacing(5)
                .padding(.top, 14)
                .stagger(visible: contentVisible, index: 2)

            Spacer()

            PrimaryButton(title: "Get Started", action: { advance(to: 1) }, icon: "arrow.right")
                .scaleEffect(1.12)
                .padding(.bottom, 12)
                .stagger(visible: contentVisible, index: 3)
        }
        .padding(.horizontal, 52)
        .padding(.vertical, 36)
    }

    // MARK: - Page 1: Features

    private func onboardingFeaturesPage() -> some View {
        VStack(spacing: 0) {
            Spacer()

            Text("What PromptVibe Does")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.text)
                .stagger(visible: contentVisible, index: 0)

            Text("A smarter way to write prompts for AI coding.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.textMuted)
                .padding(.top, 8)
                .stagger(visible: contentVisible, index: 1)

            VStack(spacing: 10) {
                featureCard(
                    icon: "wand.and.stars",
                    title: "AI-Powered Enhancement",
                    description: "Grok expands your short prompt with intent, context, and clear constraints.",
                    color: Theme.accent,
                    index: 2
                )
                featureCard(
                    icon: "folder.badge.gearshape",
                    title: "Project-Aware Context",
                    description: "Store tech stack, key files, and architecture — per project.",
                    color: Theme.accentBlue,
                    index: 3
                )
                featureCard(
                    icon: "cursorarrow.click",
                    title: "One-Click to Cursor",
                    description: "Paste your enhanced prompt directly into Cursor with ⌘⇧P.",
                    color: .purple,
                    index: 4
                )
            }
            .padding(.top, 22)

            Spacer()

            PrimaryButton(title: "Next", action: { advance(to: 2) }, icon: "arrow.right")
                .scaleEffect(1.12)
                .padding(.bottom, 12)
                .stagger(visible: contentVisible, index: 5)
        }
        .padding(.horizontal, 52)
        .padding(.vertical, 36)
    }

    private func featureCard(icon: String, title: String, description: String, color: Color, index: Int) -> some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 11)
                    .fill(color.opacity(0.13))
                    .frame(width: 44, height: 44)
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(description)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(2)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(Theme.surface)
        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
        .stagger(visible: contentVisible, index: index)
    }

    // MARK: - Page 2: UserType

    private func onboardingUserTypePage() -> some View {
        VStack(spacing: 0) {
            Spacer()

            Text("How do you use Cursor?")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.text)
                .stagger(visible: contentVisible, index: 0)

            Text("We'll tailor context fields for your workflow.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.textMuted)
                .padding(.top, 8)
                .stagger(visible: contentVisible, index: 1)

            HStack(spacing: 16) {
                ForEach(Array(UserType.allCases.enumerated()), id: \.element) { idx, type in
                    userTypeCard(type: type, index: idx + 2)
                }
            }
            .padding(.top, 28)

            Spacer()

            PrimaryButton(title: "Next", action: { advance(to: 3) }, icon: "arrow.right")
                .scaleEffect(1.12)
                .padding(.bottom, 12)
                .stagger(visible: contentVisible, index: 5)
        }
        .padding(.horizontal, 52)
        .padding(.vertical, 36)
    }

    private func userTypeCard(type: UserType, index: Int) -> some View {
        let isSelected = userType == type
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) { userType = type }
        } label: {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(isSelected ? Theme.accent.opacity(0.14) : Theme.surfaceElevated)
                        .frame(width: 60, height: 60)
                    Image(systemName: type.icon)
                        .font(.system(size: 24, weight: .regular))
                        .foregroundStyle(isSelected ? Theme.accent : Theme.textMuted)
                        .animation(.easeInOut(duration: 0.15), value: isSelected)
                }
                Text(type.displayName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(type.contextLabel)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textMuted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .fill(isSelected ? Theme.accent.opacity(0.06) : Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .stroke(isSelected ? Theme.accent : Theme.border, lineWidth: isSelected ? 1.5 : 1)
            )
            .scaleEffect(isSelected ? 1.025 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.72), value: isSelected)
        }
        .buttonStyle(.plain)
        .stagger(visible: contentVisible, index: index)
    }

    // MARK: - Page 3: API Key

    @ViewBuilder
    private func onboardingAPIKeyPage(showCancel: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(0.08))
                    .frame(width: 100, height: 100)
                    .blur(radius: 20)
                Image(systemName: "key.fill")
                    .font(.system(size: 34, weight: .thin))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Theme.accent)
            }
            .stagger(visible: contentVisible, index: 0)

            Text(isEditMode ? "Update API Key" : "Connect xAI Grok")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.text)
                .padding(.top, 22)
                .stagger(visible: contentVisible, index: 1)

            if !isEditMode {
                Text("Tailored for \(userType.displayName)s")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.accent.opacity(0.85))
                    .padding(.top, 6)
                    .stagger(visible: contentVisible, index: 2)
            }

            Text(isEditMode
                    ? "Replace your current xAI Grok API key below."
                    : "Enter your xAI key to unlock AI enhancement.\nGet one free at console.x.ai")
                .font(.system(size: 13))
                .foregroundStyle(Theme.textMuted)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.top, 10)
                .stagger(visible: contentVisible, index: 3)

            SecureField("sk-...", text: $apiKey)
                .textFieldStyle(.plain)
                .font(.system(.body, design: .monospaced))
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(Theme.surface)
                .foregroundStyle(Theme.text)
                .cornerRadius(Theme.cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(apiKey.isEmpty ? Theme.border : Theme.accent.opacity(0.5), lineWidth: 1)
                )
                .padding(.top, 24)
                .stagger(visible: contentVisible, index: 4)

            if isEditMode {
                Button("Clear saved key") {
                    try? KeychainService.deleteAPIKey()
                    apiKey = ""
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(Theme.diffRemove.opacity(0.75))
                .padding(.top, 12)
            }

            Spacer()

            HStack(spacing: Theme.spacing) {
                if showCancel {
                    SecondaryButton(title: "Cancel", action: onComplete)
                }
                PrimaryButton(
                    title: "Save & Finish",
                    action: {
                        if !apiKey.isEmpty { try? KeychainService.saveAPIKey(apiKey) }
                        onComplete()
                    },
                    isEnabled: !apiKey.isEmpty
                )
            }
            .scaleEffect(1.08)
            .padding(.bottom, 12)
            .stagger(visible: contentVisible, index: 5)
        }
        .padding(.horizontal, 52)
        .padding(.vertical, 36)
    }
}

// MARK: - Stagger entrance modifier

private struct StaggerModifier: ViewModifier {
    let visible: Bool
    let index: Int

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : 18)
            .animation(
                .spring(response: 0.52, dampingFraction: 0.84)
                    .delay(Double(index) * 0.065),
                value: visible
            )
    }
}

private extension View {
    func stagger(visible: Bool, index: Int) -> some View {
        modifier(StaggerModifier(visible: visible, index: index))
    }
}
