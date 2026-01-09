//
//  ClientFlowApp.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

@main
struct ClientFlowApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unifiedCompact)
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("Settings...") {
                    // Show settings window
                    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                }
                .keyboardShortcut(",", modifiers: [.command])
            }
            CommandGroup(replacing: .newItem) {
                Button("New Task") {
                    // Create new task
                    NotificationCenter.default.post(name: .createNewTask, object: nil)
                }
                .keyboardShortcut("n", modifiers: [.command])
            }
        }

        Settings {
            SettingsView()
        }
    }
}

// Notification names
extension Notification.Name {
    static let createNewTask = Notification.Name("createNewTask")
    static let showSettingsWindow = Notification.Name("showSettingsWindow")
}