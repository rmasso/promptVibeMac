//
//  AccessibilityService.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import AppKit
import ApplicationServices
import Foundation

/// Service for pasting text into Cursor via Accessibility API or clipboard fallback.
/// Requires Accessibility permission in System Settings → Privacy & Security → Accessibility.
enum AccessibilityService {
    /// Whether the app has Accessibility permission (user must grant in System Settings).
    static var isAccessibilityGranted: Bool {
        AXIsProcessTrustedWithOptions([
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false
        ] as CFDictionary)
    }

    /// Triggers the system Accessibility permission prompt. This adds the app to the list and shows
    /// "promptVibe would like to control this computer." Call before opening System Settings so
    /// the app appears in the Accessibility pane when the user gets there.
    static func requestAccessibilityPermission() {
        _ = AXIsProcessTrustedWithOptions([
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary)
    }

    /// Opens System Settings to Privacy & Security → Accessibility so user can grant permission.
    static func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    /// Activates Cursor if running, so the paste goes to the right app. Call before paste when our app has focus.
    static func activateCursor() {
        let apps = NSWorkspace.shared.runningApplications
        let cursor = apps.first { app in
            let bid = app.bundleIdentifier ?? ""
            let name = app.localizedName ?? ""
            return bid.contains("todesktop") || bid.contains("cursor") || name == "Cursor"
        }
        if let cursor {
            cursor.activate()
            usleep(300_000) // ~300ms for Cursor to focus the composer
        }
    }

    /// Pastes text into the currently focused text field. Uses AX API first, falls back to clipboard + Cmd+V.
    /// Call activateCursor() first if our app may have focus (e.g. after showing a confirmation dialog).
    /// - Returns: true if paste succeeded (AX or simulated), false otherwise.
    @discardableResult
    static func pasteToFocusedField(_ text: String, activateCursorFirst: Bool = false) -> Bool {
        guard !text.isEmpty else { return false }

        if activateCursorFirst {
            activateCursor()
        }

        // 1. Try Accessibility API first
        if pasteViaAccessibility(text) {
            return true
        }

        // 2. Fallback: clipboard + simulate Cmd+V
        return pasteViaClipboardAndKeystroke(text)
    }

    /// Attempts to set text directly on the focused AX element.
    private static func pasteViaAccessibility(_ text: String) -> Bool {
        let systemWide = AXUIElementCreateSystemWide()
        var focusedRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(
            systemWide,
            kAXFocusedUIElementAttribute as CFString,
            &focusedRef
        )
        guard result == .success, let element = focusedRef else { return false }

        let axElement = element as! AXUIElement

        // Check if it's a text field or text area
        var roleRef: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(
            axElement,
            kAXRoleAttribute as CFString,
            &roleRef
        )
        guard roleResult == .success else { return false }

        let role = roleRef as? String
        let isTextInput = role == kAXTextAreaRole as String
            || role == kAXTextFieldRole as String
            || role == kAXComboBoxRole as String
        guard isTextInput else { return false }

        // Set value (replaces content)
        let setResult = AXUIElementSetAttributeValue(
            axElement,
            kAXValueAttribute as CFString,
            text as CFTypeRef
        )
        return setResult == .success
    }

    /// Fallback: copy to clipboard and simulate Cmd+V.
    private static func pasteViaClipboardAndKeystroke(_ text: String) -> Bool {
        NSPasteboard.general.clearContents()
        guard NSPasteboard.general.setString(text, forType: .string) else { return false }

        // Small delay so clipboard is ready
        usleep(50_000)

        // Simulate Cmd+V
        guard let vKey = CGEvent(keyboardEventSource: nil, virtualKey: 0x09, keyDown: true),
              let vKeyUp = CGEvent(keyboardEventSource: nil, virtualKey: 0x09, keyDown: false) else {
            return false
        }
        vKey.flags = .maskCommand
        vKeyUp.flags = .maskCommand
        vKey.post(tap: .cgSessionEventTap)
        vKeyUp.post(tap: .cgSessionEventTap)
        return true
    }
}
