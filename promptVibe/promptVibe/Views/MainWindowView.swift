//
//  MainWindowView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

struct MainWindowView: View {
    @Bindable var viewModel: MainViewModel
    @State private var projectToDelete: Project?

    var body: some View {
        HStack(spacing: 0) {
            // Sidebar — slides in/out cleanly
            if !viewModel.sidebarCollapsed {
                sidebar
                    .frame(minWidth: 240, idealWidth: 280, maxWidth: 300)
                    .transition(.move(edge: .leading).combined(with: .opacity))

                Rectangle()
                    .fill(Theme.border)
                    .frame(width: 1)
            }

            // Main content — expand button lives in top bar (no overlap with project cards)
            mainArea
        }
        .background(Theme.background)
        .foregroundStyle(Theme.text)
        .animation(.easeInOut(duration: 0.25), value: viewModel.sidebarCollapsed)
        .onAppear {
            viewModel.loadProjects()
            viewModel.createDefaultProjectIfNeeded()
            viewModel.checkOnboarding()
        }
        .sheet(isPresented: $viewModel.showOnboarding) {
            OnboardingView(
                isEditMode: viewModel.hasAPIKey,
                userType: Binding(
                    get: { viewModel.enhancementViewModel.userType },
                    set: { viewModel.enhancementViewModel.setUserType($0) }
                ),
                onComplete: {
                    viewModel.showOnboarding = false
                    viewModel.checkOnboarding()
                }
            )
        }
        .confirmationDialog("Delete Project?", isPresented: Binding(
            get: { projectToDelete != nil },
            set: { if !$0 { projectToDelete = nil } }
        )) {
            Button("Delete", role: .destructive) {
                if let p = projectToDelete {
                    viewModel.deleteProject(p)
                    projectToDelete = nil
                }
            }
            Button("Cancel", role: .cancel) {
                projectToDelete = nil
            }
        } message: {
            if let p = projectToDelete {
                Text("This will permanently remove \"\(p.name)\" and its context. This cannot be undone.")
            }
        }
        .confirmationDialog("Paste to Cursor", isPresented: $viewModel.showPasteConfirmation) {
            Button("Paste") { viewModel.confirmPaste() }
            Button("Cancel", role: .cancel) { viewModel.showPasteConfirmation = false }
        } message: {
            Text("Ready to paste into Cursor? Make sure the prompt/composer is focused.")
        }
        .sheet(isPresented: $viewModel.showAccessibilityNeeded) {
            AccessibilityNeededView(
                onOpenSettings: {
                    viewModel.openAccessibilitySettings()
                },
                onDismiss: { viewModel.showAccessibilityNeeded = false }
            )
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            // Sidebar header row
            HStack(spacing: 8) {
                Text("Context")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.textMuted)
                    .tracking(1.2)
                    .textCase(.uppercase)

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        viewModel.sidebarCollapsed = true
                    }
                } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.textMuted)
                }
                .buttonStyle(PopScaleButtonStyle())
                .keyboardShortcut("s", modifiers: [.command, .option])
                .accessibilityLabel("Collapse sidebar")
            }
            .padding(.horizontal, Theme.spacing)
            .padding(.vertical, 12)

            Rectangle()
                .fill(Theme.border)
                .frame(height: 1)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let proj = viewModel.currentProject {
                        if proj.isContextEmpty {
                            contextImportFlow(proj)
                        } else {
                            projectEditor(proj)
                            contextHelper(proj)
                        }
                    }
                }
                .padding(Theme.spacing)
            }
        }
        .background(Theme.surface)
    }

    // MARK: - Context Import Flow (empty context — Copy + paste, no manual sections)

    @ViewBuilder
    private func contextImportFlow(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            projectNameRow(project)

            Text("Add context from your AI agent")
                .font(.caption)
                .foregroundStyle(Theme.textMuted)

            PrimaryButton(
                title: "Copy Context Analysis Prompt",
                action: { viewModel.copyContextPrompt(projectName: project.name) },
                icon: "doc.on.clipboard"
            )

            if viewModel.contextCopied {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Theme.accent)
                        Text("Added to clipboard")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(Theme.accent)
                    }
                    Text("Paste it into your AI Agent (e.g. Cursor), get the reply, then paste the answer below.")
                        .font(.caption)
                        .foregroundStyle(Theme.textMuted)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.background.opacity(0.6))
                .cornerRadius(Theme.cornerRadiusSmall)
                .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall).stroke(Theme.accent.opacity(0.3), lineWidth: 1))
            }

            Text("Paste AI reply here")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.textMuted)
                .tracking(0.8)
                .textCase(.uppercase)

            TextEditor(text: $viewModel.quickImportText)
                .font(.system(.caption, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(8)
                .frame(height: 100)
                .frame(maxWidth: .infinity)
                .background(Theme.background.opacity(0.6))
                .cornerRadius(Theme.cornerRadiusSmall)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                        .stroke(
                            viewModel.quickImportText.isEmpty ? Theme.border : Theme.accentBlue.opacity(0.4),
                            lineWidth: 1
                        )
                )

            if !viewModel.quickImportText.trimmingCharacters(in: .whitespaces).isEmpty {
                PrimaryButton(title: "Apply & Sort Context", action: { viewModel.applyQuickImport() }, icon: "arrow.down.doc")
            }
        }
    }

    // MARK: - Project Editor (sidebar fields — shown after context is populated)

    /// Project name + delete icon for sidebar (used in both empty and populated context).
    @ViewBuilder
    private func projectNameRow(_ project: Project) -> some View {
        ContextFieldWithHighlight(fieldId: "name", highlightFieldIds: viewModel.contextFieldsHighlight) {
            HStack(spacing: 8) {
                TextField("Project Name", text: projectBinding(project, \.name) { var x = project; x.name = $0; viewModel.updateProject(x) })
                    .textFieldStyle(.plain)
                    .font(.system(.title3, design: .monospaced).weight(.semibold))
                    .foregroundStyle(Theme.text)
                    .accessibilityLabel("Project name")

                Button {
                    projectToDelete = project
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.diffRemove.opacity(0.9))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PopScaleButtonStyle())
                .accessibilityLabel("Delete project")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Theme.background.opacity(0.6))
            .cornerRadius(Theme.cornerRadiusSmall)
            .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall).stroke(Theme.border, lineWidth: 1))
        }
    }

    @ViewBuilder
    private func projectEditor(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            projectNameRow(project)

            sidebarField(label: "Description", fieldId: "description") {
                TextEditor(text: projectBinding(project, \.description) { var x = project; x.description = $0; viewModel.updateProject(x) })
                    .font(.system(.caption, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .frame(height: 44)
            }

            sidebarField(label: "Tech Stack", fieldId: "techStack") {
                TextField("e.g. React + Node", text: projectBinding(project, \.techStack) { var x = project; x.techStack = $0; viewModel.updateProject(x) })
                    .textFieldStyle(.plain)
                    .font(.system(.caption, design: .monospaced))
                    .frame(height: 28)
            }

            sidebarField(label: "Key Files", fieldId: "keyFiles") {
                TextEditor(text: Binding(
                    get: { project.keyFiles.joined(separator: "\n") },
                    set: { var x = project; x.keyFiles = $0.split(separator: "\n").map(String.init); viewModel.updateProject(x) }
                ))
                .font(.system(.caption, design: .monospaced))
                .scrollContentBackground(.hidden)
                .frame(height: 52)
            }

            sidebarField(label: "Architecture Notes", fieldId: "architectureNotes") {
                TextEditor(text: projectBinding(project, \.architectureNotes) { var x = project; x.architectureNotes = $0; viewModel.updateProject(x) })
                    .font(.system(.caption, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .frame(height: 44)
            }

            sidebarField(label: "Common Issues", fieldId: "commonIssues") {
                TextEditor(text: Binding(
                    get: { project.commonIssues.joined(separator: "\n") },
                    set: { var x = project; x.commonIssues = $0.split(separator: "\n").map(String.init); viewModel.updateProject(x) }
                ))
                .font(.system(.caption, design: .monospaced))
                .scrollContentBackground(.hidden)
                .frame(height: 44)
            }
        }
    }

    /// Reusable sidebar text field container with label, dark background, and border.
    /// When highlight is true, shows a brief green overlay animation (same as section toggle feedback).
    @ViewBuilder
    private func sidebarField<Content: View>(label: String, fieldId: String, @ViewBuilder content: () -> Content) -> some View {
        let inner = VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.textMuted)
                .tracking(0.8)
                .textCase(.uppercase)

            content()
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.background.opacity(0.6))
                .cornerRadius(Theme.cornerRadiusSmall)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                        .stroke(Theme.border, lineWidth: 1)
                )
        }
        ContextFieldWithHighlight(fieldId: fieldId, highlightFieldIds: viewModel.contextFieldsHighlight) {
            inner
        }
    }

    private func projectBinding(_ p: Project, _ keyPath: KeyPath<Project, String>, _ set: @escaping (String) -> Void) -> Binding<String> {
        Binding(get: { p[keyPath: keyPath] }, set: set)
    }

    // MARK: - Context Helper (Quick Import section)

    @ViewBuilder
    private func contextHelper(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: Theme.spacingTight) {
            Rectangle()
                .fill(Theme.border)
                .frame(height: 1)
                .padding(.vertical, 4)

            // When context is filled: show "Update project context" + Refresh; expand to reveal Copy, To Cursor, paste JSON, Apply & Sort
            HStack(spacing: 8) {
                Text("Update project context")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.textMuted)
                    .tracking(0.8)
                    .textCase(.uppercase)
                Spacer()
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        viewModel.contextUpdateExpanded.toggle()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 28, height: 28)
                        .background(Theme.background.opacity(0.6))
                        .cornerRadius(Theme.cornerRadiusSmall)
                        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall).stroke(Theme.border, lineWidth: 1))
                }
                .buttonStyle(PopScaleButtonStyle())
                .accessibilityLabel("Refresh – get new context from Cursor")
            }

            if viewModel.contextUpdateExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        SecondaryButton(title: "Copy Context Analysis Prompt", action: {
                            viewModel.copyContextPrompt(projectName: project.name)
                        }, icon: "doc.on.clipboard")
                        SecondaryButton(title: "To Cursor", action: {
                            viewModel.pasteContextPromptToCursor(projectName: project.name)
                        }, icon: "arrow.right.doc.on.clipboard")
                    }

                    if viewModel.contextCopied {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.accent)
                                .font(.caption)
                            Text("Ready – paste to Cursor")
                                .font(.caption)
                                .foregroundStyle(Theme.accent)
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    }

                    Text("Paste Cursor's JSON reply")
                        .font(.caption2)
                        .foregroundStyle(Theme.textMuted.opacity(0.7))

                    TextEditor(text: $viewModel.quickImportText)
                        .font(.system(.caption, design: .monospaced))
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .frame(height: 60)
                        .frame(maxWidth: .infinity)
                        .background(Theme.background.opacity(0.6))
                        .cornerRadius(Theme.cornerRadiusSmall)
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                                .stroke(
                                    viewModel.quickImportText.isEmpty ? Theme.border : Theme.accentBlue.opacity(0.4),
                                    lineWidth: 1
                                )
                        )

                    if !viewModel.quickImportText.trimmingCharacters(in: .whitespaces).isEmpty {
                        PrimaryButton(title: "Apply & Sort Context", action: { viewModel.applyQuickImport() }, icon: "arrow.down.doc")
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeOut(duration: 0.2), value: viewModel.contextUpdateExpanded)
    }

    // MARK: - Main Area

    private var mainArea: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            // Top bar: expand sidebar (when collapsed) + project tabs + settings gear
            HStack(spacing: Theme.spacingTight) {
                if viewModel.sidebarCollapsed {
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            viewModel.sidebarCollapsed = false
                        }
                    } label: {
                        Image(systemName: "sidebar.left")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Theme.textMuted)
                            .frame(width: 32, height: 32)
                            .background(Theme.surface)
                            .cornerRadius(Theme.cornerRadiusSmall)
                            .overlay(
                                RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                                    .stroke(Theme.border, lineWidth: 1)
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PopScaleButtonStyle())
                    .keyboardShortcut("s", modifiers: [.command, .option])
                    .accessibilityLabel("Expand sidebar")
                }

                projectCarousel
                Spacer()
                Button {
                    viewModel.showOnboarding = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textMuted)
                        .padding(8)
                        .background(Theme.surface)
                        .cornerRadius(Theme.cornerRadiusSmall)
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                                .stroke(Theme.border, lineWidth: 1)
                        )
                }
                .buttonStyle(PopScaleButtonStyle())
                .accessibilityLabel("Settings – manage API key")
            }

            PromptAreaView(
                promptText: $viewModel.promptText,
                constructedPrompt: viewModel.enhancementViewModel.fullPromptPreview,
                hasResult: viewModel.enhancementViewModel.result != nil,
                detectedMode: viewModel.detectedMode,
                sectionChangeHighlight: viewModel.enhancementViewModel.sectionChangeHighlight,
                lastChangedSectionId: viewModel.enhancementViewModel.lastChangedSectionId,
                getSectionRange: { id in
                    viewModel.enhancementViewModel.rangeOfSection(
                        id: id,
                        prompt: viewModel.promptText,
                        constructed: viewModel.enhancementViewModel.fullPromptPreview
                    )
                },
                onEnhance: { await viewModel.enhance() },
                onPasteToCursor: { viewModel.pasteToCursor() },
                onClear: { viewModel.enhancementViewModel.clear() },
                onCopyAll: { viewModel.enhancementViewModel.copyAll() },
                onCopySelected: { viewModel.enhancementViewModel.copySelected() },
                isLoading: viewModel.enhancementViewModel.isLoading
            )

            if viewModel.enhancementViewModel.result != nil || viewModel.enhancementViewModel.streamingContent != nil {
                EnhancedOutputView(viewModel: viewModel.enhancementViewModel)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            Spacer(minLength: 0)
        }
        .padding(Theme.spacing)
        .animation(.easeInOut(duration: 0.25), value: viewModel.enhancementViewModel.result != nil || viewModel.enhancementViewModel.streamingContent != nil)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Project Carousel

    private var projectCarousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(viewModel.projects) { proj in
                    ProjectCardButton(
                        name: proj.name,
                        isSelected: viewModel.currentProject?.id == proj.id,
                        action: { viewModel.selectProject(proj) }
                    )
                }
                // New project button
                Button {
                    let p = Project(name: "New Project", techStack: "", keyFiles: [])
                    try? ProjectStorageService.saveProject(p)
                    viewModel.loadProjects()
                    viewModel.selectProject(p)
                    withAnimation(.easeInOut(duration: 0.25)) {
                        viewModel.sidebarCollapsed = false
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.textMuted)
                        .frame(width: 30, height: 30)
                        .background(Theme.surface)
                        .cornerRadius(Theme.cornerRadiusSmall)
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                                .stroke(Theme.border, lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(PopScaleButtonStyle())
                .accessibilityLabel("New project")
            }
        }
    }
}

// MARK: - Pop Scale Button Style

/// Lightweight scale-down-on-press animation for buttons. Preserves .plain behavior.
private struct PopScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Project Card Button

private struct ProjectCardButton: View {
    let name: String
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false
    @State private var selectionScale: CGFloat = 1.0

    var body: some View {
        Button(action: action) {
            Text(name)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundStyle(isSelected ? .black : Theme.text)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
        }
        .buttonStyle(PopScaleButtonStyle())
        .scaleEffect(selectionScale)
        .onChange(of: isSelected) { _, newValue in
            if newValue {
                // Spring pop: briefly compress then spring to 1.0
                withAnimation(.easeIn(duration: 0.08)) { selectionScale = 0.93 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
                        selectionScale = 1.0
                    }
                }
            }
        }
        .background(
            isSelected
                ? LinearGradient(
                    colors: [Theme.accent, Theme.accent.opacity(0.85)],
                    startPoint: .top, endPoint: .bottom
                )
                : LinearGradient(
                    colors: [isHovered ? Theme.surfaceElevated : Theme.surface,
                             isHovered ? Theme.surfaceElevated : Theme.surface],
                    startPoint: .top, endPoint: .bottom
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                .stroke(isSelected ? Theme.accent.opacity(0.5) : Theme.border, lineWidth: 1)
        )
        .cornerRadius(Theme.cornerRadiusSmall)
        .shadow(color: isSelected ? Theme.accent.opacity(0.2) : .clear, radius: 4, y: 2)
        .onHover { isHovered = $0 }
        .animation(.easeInOut(duration: 0.15), value: isHovered)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
        .accessibilityLabel("Project \(name)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - Context Field Highlight (green flash when Apply & Sort updates fields)

private struct ContextFieldWithHighlight<Content: View>: View {
    let fieldId: String
    let highlightFieldIds: Set<String>?
    @ViewBuilder let content: () -> Content
    @State private var opacity: Double = 0

    private var isHighlighted: Bool { highlightFieldIds?.contains(fieldId) == true }

    private func runHighlightAnimation() {
        withAnimation(.easeOut(duration: 0.12)) {
            opacity = 1
        }
        Task {
            try? await Task.sleep(for: .seconds(0.25))
            withAnimation(.easeOut(duration: 0.5)) {
                opacity = 0
            }
        }
    }

    var body: some View {
        content()
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                    .fill(Theme.diffAdd.opacity(opacity * 0.35))
                    .allowsHitTesting(false)
            )
            .onChange(of: highlightFieldIds) { _, ids in
                guard ids?.contains(fieldId) == true else {
                    opacity = 0
                    return
                }
                runHighlightAnimation()
            }
            .onAppear {
                if isHighlighted { runHighlightAnimation() }
            }
    }
}
