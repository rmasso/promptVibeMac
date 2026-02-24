//
//  SpellCheckTextView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import AppKit
import SwiftUI

/// NSTextView wrapper with spell check and auto-complete, themed for dark mode.
struct SpellCheckTextView: NSViewRepresentable {
    @Binding var text: String
    var font: NSFont = .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
    var minHeight: CGFloat = 100
    var maxHeight: CGFloat = 160

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        guard let textView = scrollView.documentView as? NSTextView else { return scrollView }

        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.font = font
        textView.drawsBackground = false
        textView.backgroundColor = .clear

        // Spell check and auto-complete
        textView.isContinuousSpellCheckingEnabled = true
        textView.isAutomaticSpellingCorrectionEnabled = true
        textView.isAutomaticTextCompletionEnabled = true

        // Theme colors (dark)
        textView.textColor = NSColor(white: 0.9, alpha: 1)
        textView.insertionPointColor = NSColor(white: 0.9, alpha: 1)

        scrollView.drawsBackground = true
        scrollView.backgroundColor = NSColor(red: 0.1, green: 0.1, blue: 0.12, alpha: 1)
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        if textView.string != text {
            context.coordinator.ignoreChanges = true
            textView.string = text
            context.coordinator.ignoreChanges = false
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    class Coordinator: NSObject, NSTextViewDelegate {
        @Binding var text: String
        var ignoreChanges = false

        init(text: Binding<String>) {
            _text = text
        }

        func textDidChange(_ notification: Notification) {
            guard !ignoreChanges,
                  let textView = notification.object as? NSTextView else { return }
            text = textView.string
        }
    }
}
