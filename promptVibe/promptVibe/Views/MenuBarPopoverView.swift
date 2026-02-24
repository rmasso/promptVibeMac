//
//  MenuBarPopoverView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

struct MenuBarPopoverView: View {
    @Bindable var viewModel: MainViewModel
    weak var coordinator: MenuBarCoordinator?

    /// Combine-based bridge — NSHostingController subscribes to objectWillChange
    /// reliably inside NSPopover, unlike @Observable's withObservationTracking.
    @ObservedObject private var bridge = MenuBarBridge.shared

    @State private var showClearConfirm = false
    @State private var copyFeedback = false
    @State private var enhanceDoneFeedback = false

    private let popoverWidth: CGFloat = 300

    var body: some View {
        let enhancedEmpty = bridge.enhancedText.isEmpty
        return VStack(alignment: .leading, spacing: Theme.spacing) {
            projectRow
            pasteTargetRow
            promptField
            actionsRow
            if !enhancedEmpty {
                enhancedPreviewSection
            }
            secondaryRow
        }
        .padding(Theme.spacing)
        .frame(width: popoverWidth, alignment: .leading)
        .background(Theme.background)
        .onAppear {
            //print("[MenuBar DEBUG] MenuBarPopoverView body onAppear: bridge.enhancedText.count=\(bridge.enhancedText.count), isEmpty=\(bridge.enhancedText.isEmpty)")
        }
        .onChange(of: bridge.enhancedText) { old, new in
            //print("[MenuBar DEBUG] MenuBarPopoverView onChange(bridge.enhancedText): old.count=\(old.count), new.count=\(new.count), sectionVisible=\(!new.isEmpty)")
            if old.isEmpty && !new.isEmpty {
                enhanceDoneFeedback = true
                Task {
                    try? await Task.sleep(for: .seconds(1.2))
                    enhanceDoneFeedback = false
                }
            }
        }
        .confirmationDialog("Clear prompt and result?", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("Clear", role: .destructive) {
                viewModel.clearEnhancement()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will clear the prompt text and the last enhanced result.")
        }
    }

    private var projectRow: some View {
        HStack(spacing: Theme.spacingTight) {
            Text("Project")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.textMuted)
                .textCase(.uppercase)
            Spacer(minLength: 4)
            Menu {
                ForEach(viewModel.projects) { proj in
                    Button(proj.name) {
                        viewModel.selectProject(proj)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(viewModel.currentProject?.name ?? "None")
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .font(.caption)
                        .foregroundStyle(Theme.text)
                    Image(systemName: "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(Theme.textMuted)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(Theme.surface)
                .cornerRadius(Theme.cornerRadiusSmall)
            }
            .menuStyle(.borderlessButton)
        }
    }

    private var pasteTargetRow: some View {
        HStack(spacing: Theme.spacingTight) {
            Text("Paste to")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.textMuted)
                .textCase(.uppercase)
            Spacer(minLength: 4)
            Menu {
                ForEach(PasteTarget.allCases, id: \.rawValue) { target in
                    Button(target.displayName) {
                        viewModel.pasteTarget = target
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(viewModel.pasteTarget.displayName)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .font(.caption)
                        .foregroundStyle(Theme.text)
                    Image(systemName: "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(Theme.textMuted)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(Theme.surface)
                .cornerRadius(Theme.cornerRadiusSmall)
            }
            .menuStyle(.borderlessButton)
        }
    }

    private var promptField: some View {
        TextField("Type prompt and Enhance", text: $viewModel.promptText, axis: .vertical)
            .textFieldStyle(.plain)
            .font(.system(.caption, design: .monospaced))
            .lineLimit(2...4)
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(Theme.surface)
            .cornerRadius(Theme.cornerRadiusSmall)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                    .stroke(Theme.border, lineWidth: 1)
            )
    }

    private var enhancedPreviewSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Enhanced")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.accent)
                .textCase(.uppercase)
            ScrollView(.vertical, showsIndicators: true) {
                Text(bridge.enhancedText)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(Theme.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .frame(maxHeight: 100)
            .padding(8)
            .background(Theme.surface)
            .cornerRadius(Theme.cornerRadiusSmall)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                    .stroke(Theme.border, lineWidth: 1)
            )
        }
    }

    private var actionsRow: some View {
        HStack(spacing: Theme.spacingTight) {
            Button {
                Task { await viewModel.enhance() }
            } label: {
                Group {
                    if enhanceDoneFeedback {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Theme.diffAdd)
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 14, weight: .medium))
                    }
                }
            }
            .buttonStyle(MenuBarIconButtonStyle())
            .disabled(viewModel.currentProject == nil || viewModel.promptText.trimmingCharacters(in: .whitespaces).isEmpty)
            .accessibilityLabel("Enhance")

            Button {
                viewModel.enhancementViewModel.copyAll()
                copyFeedback = true
                Task {
                    try? await Task.sleep(for: .seconds(1.2))
                    copyFeedback = false
                }
            } label: {
                Group {
                    if copyFeedback {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Theme.diffAdd)
                    } else {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 14, weight: .medium))
                    }
                }
            }
            .buttonStyle(MenuBarIconButtonStyle())
            .disabled(bridge.enhancedText.isEmpty)
            .accessibilityLabel("Copy to clipboard")

            Button {
                if viewModel.pasteTarget == .lastApp {
                    coordinator?.closePopoverAndPasteToLastApp { viewModel.pasteToCursorDirectly() }
                } else {
                    viewModel.pasteToCursorDirectly()
                }
            } label: {
                Group {
                    if viewModel.pasteFeedback {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Theme.diffAdd)
                    } else {
                        Image(systemName: "arrow.right.doc.on.clipboard")
                            .font(.system(size: 14, weight: .medium))
                    }
                }
            }
            .buttonStyle(MenuBarIconButtonStyle())
            .disabled(bridge.enhancedText.isEmpty)
            .accessibilityLabel("Paste to \(viewModel.pasteTarget.displayName)")

            if bridge.isLoading {
                ProgressView()
                    .scaleEffect(0.7)
                    .frame(width: 28, height: 28)
            }
        }
        .animation(.easeOut(duration: 0.2), value: copyFeedback)
        .animation(.easeOut(duration: 0.2), value: viewModel.pasteFeedback)
        .animation(.easeOut(duration: 0.2), value: enhanceDoneFeedback)
    }

    private var secondaryRow: some View {
        HStack(spacing: Theme.spacingTight) {
            Button("Open full window") {
                coordinator?.closePopover()
                coordinator?.openMainWindow?()
                NSApp.activate(ignoringOtherApps: true)
            }
            .buttonStyle(.plain)
            .font(.caption)
            .foregroundStyle(Theme.accent)

            Spacer(minLength: 4)

            Button("Clear") {
                showClearConfirm = true
            }
            .buttonStyle(.plain)
            .font(.caption)
            .foregroundStyle(Theme.textMuted)
            .accessibilityLabel("Clear prompt and result")
        }
    }
}

private struct MenuBarIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? Theme.accent : Theme.text)
            .frame(width: 32, height: 32)
            .background(configuration.isPressed ? Theme.surfaceElevated : Theme.surface)
            .cornerRadius(Theme.cornerRadiusSmall)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                    .stroke(Theme.border, lineWidth: 1)
            )
    }
}

#Preview {
    MenuBarPopoverView(viewModel: MainViewModel(), coordinator: nil)
        .frame(width: 300)
        .preferredColorScheme(.dark)
}
