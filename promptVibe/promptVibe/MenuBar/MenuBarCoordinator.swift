//
//  MenuBarCoordinator.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import AppKit
import SwiftUI

/// Shared coordinator for the menu bar status item. Configured from the main window when it loads.
@MainActor
final class MenuBarCoordinator {
    static let shared = MenuBarCoordinator()

    weak var viewModel: MainViewModel?
    var openMainWindow: (() -> Void)?

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var statusItemButton: NSButton?
    private var contentUpdateObserver: NSObjectProtocol?
    /// App that was frontmost before we showed the popover; used when pasting to "Last app" so we can activate it and paste there.
    private(set) var lastFrontmostAppBeforePopover: NSRunningApplication?

    private init() {
        contentUpdateObserver = NotificationCenter.default.addObserver(
            forName: .menuBarBridgeFinalContentDidUpdate,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshPopoverContent()
            }
        }
    }

    /// Replace popover content with a fresh SwiftUI view so it reads current bridge state.
    /// setNeedsDisplay does not fix NSPopover's failure to composite SwiftUI updates; swapping the hosting controller does.
    private func refreshPopoverContent() {
        guard let popover = popover, popover.isShown, let vm = viewModel else { return }
        let size = popover.contentSize
        let newContent = NSHostingController(
            rootView: MenuBarPopoverView(viewModel: vm, coordinator: self)
                .preferredColorScheme(.dark)
        )
        popover.contentViewController = newContent
        popover.contentSize = size
    }

    /// Call from the main window's onAppear so the menu bar can use the same VM and open the window.
    func configure(viewModel: MainViewModel, openWindow: @escaping () -> Void) {
        self.viewModel = viewModel
        self.openMainWindow = openWindow
        viewModel.openMainWindowForAccessibility = openWindow
        if statusItem == nil {
            setupStatusItem()
        }
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item

        guard let button = item.button else { return }
        statusItemButton = button

        let image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "PromptVibe")
        image?.isTemplate = true
        button.image = image
        button.toolTip = "PromptVibe"

        button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        button.action = #selector(StatusItemButtonReceiver.handleClick(_:))
        button.target = StatusItemButtonReceiver.shared
    }

    /// Call when the status item is clicked (before showing popover) so we know which app to return to for "Paste to Last app".
    func recordFrontmostAppBeforePopover() {
        let front = NSWorkspace.shared.frontmostApplication
        if front?.bundleIdentifier != Bundle.main.bundleIdentifier {
            lastFrontmostAppBeforePopover = front
        }
    }

    func showPopover() {
        guard let button = statusItemButton else { return }
        guard let vm = viewModel else { return }

        if popover == nil {
            let p = NSPopover()
            p.contentSize = NSSize(width: 300, height: 420)
            p.behavior = .transient
            p.animates = true
            p.contentViewController = NSHostingController(
                rootView: MenuBarPopoverView(viewModel: vm, coordinator: self)
                    .preferredColorScheme(.dark)
            )
            popover = p
        }

        popover?.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    func hidePopover() {
        popover?.performClose(nil)
    }

    func togglePopover() {
        if popover?.isShown == true {
            hidePopover()
        } else {
            showPopover()
        }
    }

    func closePopover() {
        hidePopover()
    }

    /// Close popover, activate the app that was frontmost when popover opened, then run the given action after a short delay so paste goes to that app.
    func closePopoverAndPasteToLastApp(then runPaste: @escaping () -> Void) {
        hidePopover()
        lastFrontmostAppBeforePopover?.activate(options: [])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            runPaste()
        }
    }

    func showContextMenu() {
        guard let button = statusItemButton else { return }
        guard let vm = viewModel else { return }

        let menu = NSMenu()

        let projectsItem = NSMenuItem(title: "Switch project", action: nil, keyEquivalent: "")
        let projectsSubmenu = NSMenu()
        for proj in vm.projects {
            let mi = NSMenuItem(title: proj.name, action: #selector(StatusItemButtonReceiver.selectProject(_:)), keyEquivalent: "")
            mi.target = StatusItemButtonReceiver.shared
            mi.representedObject = proj
            projectsSubmenu.addItem(mi)
        }
        if vm.projects.isEmpty {
            let empty = NSMenuItem(title: "No projects", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            projectsSubmenu.addItem(empty)
        }
        projectsItem.submenu = projectsSubmenu
        menu.addItem(projectsItem)

        menu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(StatusItemButtonReceiver.openSettings(_:)), keyEquivalent: ",")
        settingsItem.target = StatusItemButtonReceiver.shared
        menu.addItem(settingsItem)

        let openItem = NSMenuItem(title: "Open PromptVibe", action: #selector(StatusItemButtonReceiver.openMainWindow(_:)), keyEquivalent: "")
        openItem.target = StatusItemButtonReceiver.shared
        menu.addItem(openItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit PromptVibe", action: #selector(StatusItemButtonReceiver.quit(_:)), keyEquivalent: "q")
        quitItem.target = StatusItemButtonReceiver.shared
        menu.addItem(quitItem)

        NSApp.activate(ignoringOtherApps: true)
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }
}

/// Receives button actions and forwards to coordinator (target for NSButton/NSMenuItem).
@objc private final class StatusItemButtonReceiver: NSObject {
    static let shared = StatusItemButtonReceiver()

    @objc func handleClick(_ sender: NSButton?) {
        guard let event = NSApp.currentEvent else { return }
        Task { @MainActor in
            if event.type == .rightMouseDown {
                MenuBarCoordinator.shared.showContextMenu()
            } else {
                MenuBarCoordinator.shared.recordFrontmostAppBeforePopover()
                MenuBarCoordinator.shared.togglePopover()
            }
        }
    }

    @objc func selectProject(_ sender: NSMenuItem?) {
        guard let proj = sender?.representedObject as? Project else { return }
        Task { @MainActor in
            MenuBarCoordinator.shared.viewModel?.selectProject(proj)
        }
    }

    @objc func openSettings(_ sender: Any?) {
        Task { @MainActor in
            MenuBarCoordinator.shared.openMainWindow?()
            NSApp.activate(ignoringOtherApps: true)
            try? await Task.sleep(for: .milliseconds(150))
            MenuBarCoordinator.shared.viewModel?.showOnboarding = true
        }
    }

    @objc func openMainWindow(_ sender: Any?) {
        Task { @MainActor in
            MenuBarCoordinator.shared.openMainWindow?()
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    @objc func quit(_ sender: Any?) {
        NSApplication.shared.terminate(nil)
    }
}
