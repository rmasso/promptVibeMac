//
//  MenuBarBridge.swift
//  promptVibe
//
//  Combine-based bridge for menu bar popover updates.
//  Uses ObservableObject + @Published instead of @Observable so NSHostingController
//  receives objectWillChange notifications and reliably re-renders inside NSPopover.
//  @Observable's withObservationTracking does not reliably schedule re-renders
//  in the AppKit-hosted view hierarchy.
//

import Foundation
import Combine

/// Posted once when enhancement completes and final text is in the bridge. Coordinator replaces popover content so the new view shows it.
extension Notification.Name {
    static let menuBarBridgeFinalContentDidUpdate = Notification.Name("menuBarBridgeFinalContentDidUpdate")
}

final class MenuBarBridge: ObservableObject {
    static let shared = MenuBarBridge()

    @Published var enhancedText: String = ""
    @Published var isLoading: Bool = false

    private init() {}

    @MainActor
    func update(text: String) {
        let isEmpty = text.isEmpty
        enhancedText = text
        //print("[MenuBar DEBUG] MenuBarBridge.update: text.count=\(text.count), isEmpty=\(isEmpty)")
    }

    @MainActor
    func setLoading(_ loading: Bool) {
        isLoading = loading
        //print("[MenuBar DEBUG] MenuBarBridge.setLoading(\(loading))")
    }

    @MainActor
    func clear() {
        enhancedText = ""
        isLoading = false
        //print("[MenuBar DEBUG] MenuBarBridge.clear")
    }
}
