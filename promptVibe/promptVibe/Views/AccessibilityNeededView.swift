//
//  AccessibilityNeededView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

struct AccessibilityNeededView: View {
    let onOpenSettings: () -> Void
    let onDismiss: () -> Void

    private func openSettingsAndRequest() {
        AccessibilityService.requestAccessibilityPermission()
        onOpenSettings()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            HStack {
                Image(systemName: "accessibility")
                    .font(.system(size: 32))
                    .foregroundStyle(Theme.accent)
                Text("Accessibility Required")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
            }

            Text("To paste directly into Cursor, promptVibe needs Accessibility permission. This lets the app insert text into the focused field.")
                .font(.body)
                .foregroundStyle(Theme.textMuted)

            Text("1. Click \"Open System Settings\" below\n2. Enable promptVibe in the list\n3. Return here and try again")
                .font(.subheadline)
                .foregroundStyle(Theme.text)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.background.opacity(0.6))
                .cornerRadius(Theme.cornerRadiusSmall)

            HStack(spacing: Theme.spacingTight) {
                PrimaryButton(title: "Open System Settings", action: openSettingsAndRequest, icon: "gearshape")
                SecondaryButton(title: "Cancel", action: onDismiss)
                Spacer()
            }
        }
        .padding(Theme.spacing)
        .frame(minWidth: 400)
        .background(Theme.surface)
        .foregroundStyle(Theme.text)
    }
}
