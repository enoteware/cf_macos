//
//  AppDelegate.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        setupNotifications()
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Cleanup
    }

    private func setupMenuBar() {
        // Create status item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let statusItem = statusItem, let button = statusItem.button {
            // Set menu bar icon
            button.image = NSImage(systemSymbolName: "checkmark.circle", accessibilityDescription: "ClientFlow")
            button.image?.size = NSSize(width: 18, height: 18)
            button.action = #selector(togglePopover)
            button.target = self

            // Set up badge (initially hidden)
            button.imagePosition = .imageLeading
        }

        // Create popover
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: 400)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(rootView: MenuBarPopover())
    }

    @objc private func togglePopover() {
        guard let popover = popover, let button = statusItem?.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(showSettingsWindow),
            name: .showSettingsWindow,
            object: nil
        )
    }

    @objc func showSettingsWindow() {
        // Create and show settings window
        let settingsWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 400),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )

        settingsWindow.title = "ClientFlow Settings"
        settingsWindow.contentView = NSHostingView(
            rootView: NavigationStack {
                SettingsView()
            }
        )
        settingsWindow.center()

        let windowController = NSWindowController(window: settingsWindow)
        windowController.showWindow(nil)
        windowController.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}