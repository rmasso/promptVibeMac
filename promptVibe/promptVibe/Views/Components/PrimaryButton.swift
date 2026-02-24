//
//  PrimaryButton.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

/// Styled primary action button with hover and disabled states.
struct PrimaryButton: View {
    let title: String
    let action: () -> Void
    var isEnabled: Bool = true
    var icon: String? = nil

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .medium))
                }
                Text(title)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                isEnabled
                    ? LinearGradient(
                        colors: [Theme.accent.opacity(isHovered ? 1.0 : 0.9), Theme.accent.opacity(isHovered ? 0.8 : 0.7)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    : LinearGradient(colors: [Theme.surface, Theme.surface], startPoint: .top, endPoint: .bottom)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                    .stroke(isEnabled ? Theme.accent.opacity(0.5) : Theme.textMuted.opacity(0.3), lineWidth: 1)
            )
            .foregroundStyle(isEnabled ? .black : Theme.textMuted)
            .cornerRadius(Theme.cornerRadiusSmall)
            .shadow(color: isEnabled ? Theme.accent.opacity(0.2) : .clear, radius: isHovered ? 6 : 4, x: 0, y: isHovered ? 3 : 2)
            .animation(.easeInOut(duration: 0.15), value: isHovered)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .onHover { isHovered = $0 && isEnabled }
        .accessibilityLabel(title)
        .accessibilityHint(isEnabled ? "Double-click to activate" : "Disabled")
    }
}

/// Secondary outline-style button.
struct SecondaryButton: View {
    let title: String
    let action: () -> Void
    var icon: String? = nil

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .medium))
                }
                Text(title)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isHovered ? Theme.surfaceElevated : Theme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                    .stroke(Theme.textMuted.opacity(0.4), lineWidth: 1)
            )
            .foregroundStyle(Theme.text)
            .cornerRadius(Theme.cornerRadiusSmall)
            .animation(.easeInOut(duration: 0.15), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(title)
    }
}
