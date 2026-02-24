//
//  SpellCheckTextView.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import AppKit
import SwiftUI

/// NSTextView wrapper with spell check and auto-complete, themed for dark mode.
/// Supports optional range highlight (scroll to range + temporary background color) for section add/remove feedback.
struct SpellCheckTextView: NSViewRepresentable {
    @Binding var text: String
    var font: NSFont = .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
    var minHeight: CGFloat = 100
    var maxHeight: CGFloat = 160
    var highlightRange: NSRange? = nil
    var highlightColor: NSColor? = nil

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        guard let textView = scrollView.documentView as? NSTextView else { return scrollView }

        context.coordinator.textView = textView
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
        context.coordinator.applyHighlightIfNeeded(range: highlightRange, color: highlightColor)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    class Coordinator: NSObject, NSTextViewDelegate {
        @Binding var text: String
        weak var textView: NSTextView?
        var ignoreChanges = false
        var appliedHighlightRange: NSRange?
        var removalWorkItem: DispatchWorkItem?

        init(text: Binding<String>) {
            _text = text
        }

        func textDidChange(_ notification: Notification) {
            guard !ignoreChanges,
                  let textView = notification.object as? NSTextView else { return }
            text = textView.string
        }

        func applyHighlightIfNeeded(range: NSRange?, color: NSColor?) {
            removalWorkItem?.cancel()
            removalWorkItem = nil

            if let r = appliedHighlightRange, let tv = textView, r.location < tv.string.count {
                let safeLength = min(r.length, tv.string.count - r.location)
                tv.textStorage?.removeAttribute(.backgroundColor, range: NSRange(location: r.location, length: safeLength))
            }
            appliedHighlightRange = nil

            guard let range = range, range.length > 0, let color = color, let tv = textView else { return }
            let str = tv.string
            guard range.location < str.count, range.location + range.length <= str.count else { return }

            tv.textStorage?.addAttribute(.backgroundColor, value: color, range: range)
            appliedHighlightRange = range
            tv.scrollRangeToVisible(range)

            let item = DispatchWorkItem { [weak self] in
                guard let self, let tv = self.textView, let r = self.appliedHighlightRange else { return }
                let s = tv.string
                guard r.location < s.count else { return }
                let len = min(r.length, s.count - r.location)
                tv.textStorage?.removeAttribute(.backgroundColor, range: NSRange(location: r.location, length: len))
                self.appliedHighlightRange = nil
            }
            removalWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: item)
        }
    }
}
