//
//  Theme.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import SwiftUI

enum Theme {
    // Core colors (dark coder aesthetic)
    static let background = Color(red: 0.05, green: 0.05, blue: 0.06)
    static let surface = Color(red: 0.1, green: 0.1, blue: 0.12)
    static let surfaceElevated = Color(red: 0.15, green: 0.15, blue: 0.18)
    static let accent = Color(red: 0.25, green: 0.85, blue: 0.6)
    static let accentBlue = Color(red: 0.3, green: 0.6, blue: 1.0)
    static let text = Color(white: 0.95)
    static let textMuted = Color(white: 0.55)
    static let diffAdd = Color(red: 0.2, green: 0.7, blue: 0.4)
    static let diffRemove = Color(red: 0.9, green: 0.3, blue: 0.4)
    static let diffTechnique = Color(red: 0.35, green: 0.65, blue: 1.0)
    static let border = Color(white: 1.0, opacity: 0.1)

    // Layout constants
    static let cornerRadius: CGFloat = 12
    static let cornerRadiusSmall: CGFloat = 8
    static let spacing: CGFloat = 16
    static let spacingTight: CGFloat = 8

    // Modern touches: use .shadow(color: Theme.shadowColor, radius: 8, y: 2)
    static let shadowColor = Color.black.opacity(0.5)
}
