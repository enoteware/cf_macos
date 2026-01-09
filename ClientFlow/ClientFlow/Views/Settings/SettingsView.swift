//
//  SettingsView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct SettingsView: View {
    @ObservedObject var authManager = AuthManager.shared

    @State private var apiKey = ""
    @State private var userId = ""
    @State private var isTestingConnection = false

    var body: some View {
        Form {
            Section("API Configuration") {
                SecureField("API Key", text: $apiKey)
                    .onAppear {
                        apiKey = (try? authManager.getAPIKey()) ?? ""
                    }

                TextField("User ID", text: $userId)
                    .onAppear {
                        userId = (try? authManager.getUserID()) ?? ""
                    }

                Button {
                    testConnection()
                } label: {
                    if isTestingConnection {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Text("Test Connection")
                    }
                }
                .disabled(apiKey.isEmpty || userId.isEmpty || isTestingConnection)

                if let result = authManager.lastTestResult {
                    Text(result.message)
                        .foregroundColor(result.success ? .green : .red)
                        .font(.caption)
                }
            }

            Section("About") {
                Text("ClientFlow")
                    .font(.headline)
                Text("Version 1.0.0")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Section("Diagnostics") {
                NavigationLink("View Logs") {
                    LogViewerView()
                }
                
                Button("Run Network Diagnostics") {
                    runDiagnostics()
                }
                
                Button("Clear Old Logs") {
                    Logger.shared.clearOldLogs(keepRecent: 2)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 300)
        .onDisappear {
            saveSettings()
        }
    }

    private func testConnection() {
        isTestingConnection = true

        // Use concurrency Task
        Task { @MainActor in
            // Save current values first
            try? authManager.setAPIKey(apiKey)
            try? authManager.setUserID(userId)

            await authManager.testConnection()
            isTestingConnection = false
        }
    }

    private func saveSettings() {
        do {
            try authManager.setAPIKey(apiKey)
            try authManager.setUserID(userId)
        } catch {
            print("Failed to save settings: \(error)")
        }
    }
    
    private func runDiagnostics() {
        Task {
            let diagnostics = NetworkDiagnostics()
            await diagnostics.runFullDiagnostics(host: "app.noteware.dev")
        }
    }
}

// MARK: - Preview

#Preview {
    SettingsView()
}
