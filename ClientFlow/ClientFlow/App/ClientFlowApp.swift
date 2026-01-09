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

    init() {
        Self.logEntitlements()
    }

    private static func logEntitlements() {
        #if DEBUG
        // Attempt to read the embedded entitlements from the main bundle's code signature
        var staticCode: SecStaticCode?
        if let bundleURL = Bundle.main.bundleURL as CFURL? {
            let status = SecStaticCodeCreateWithPath(bundleURL, SecCSFlags(), &staticCode)
            if status == errSecSuccess, let staticCode = staticCode {
                var information: CFDictionary?
                let infoStatus = SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &information)
                if infoStatus == errSecSuccess, let info = information as? [String: Any],
                   let entitlements = info[kSecCodeInfoEntitlementsDict as String] as? [String: Any] {
                    let sandbox = entitlements["com.apple.security.app-sandbox"] as? Bool ?? false
                    let networkClient = entitlements["com.apple.security.network.client"] as? Bool ?? false
                    print("[Entitlements] App Sandbox: \(sandbox), Network Client: \(networkClient)")
                } else {
                    print("[Entitlements] Unable to read entitlements from signing information (status: \(infoStatus))")
                }
            } else {
                print("[Entitlements] Unable to create static code from bundle (status: \(status))")
            }
        } else {
            print("[Entitlements] Bundle URL not available")
        }
        #endif
    }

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
