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
    @State private var isTestingConnection = false

    var body: some View {
        Form {
            Section {
                Group {
                    if !authManager.isAuthenticated {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.orange)
                                Text("API credentials required")
                                    .font(.headline)
                            }
                            Text("Enter your API key to connect to the Agent API.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    
                    Button {
                        openAPIKeySettings()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.up.right.square")
                            Text("Get API Key from Web App")
                        }
                    }
                    .buttonStyle(.bordered)
                    .help("Opens web app where you can log in and copy your API key")
                    
                    SecureField("API Key", text: $apiKey)
                        .onAppear {
                            apiKey = (try? authManager.getAPIKey()) ?? ""
                        }
                        .onChange(of: apiKey) { newValue in
                            // Auto-save as user types (with debounce)
                            Task {
                                try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second debounce
                                try? authManager.setAPIKey(newValue)
                            }
                        }
                    
                    Text("Get your API key from your web dashboard or contact your administrator.")
                        .font(.caption)
                        .foregroundColor(.secondary)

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
                    .disabled(apiKey.isEmpty || isTestingConnection)
                    .buttonStyle(.borderedProminent)

                    if let result = authManager.lastTestResult {
                        HStack {
                            Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundColor(result.success ? .green : .red)
                            Text(result.message)
                                .foregroundColor(result.success ? .green : .red)
                        }
                        .font(.caption)
                        
                        if let suggestion = result.suggestion {
                            Text(suggestion)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .padding(.leading, 20)
                        }
                    }
                }
            } header: {
                Text("API Configuration")
            } footer: {
                if apiKey.isEmpty {
                    Text("API key is stored securely in macOS Keychain.")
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
                
                #if DEBUG
                Button("Generate Test Keys") {
                    generateTestKeys()
                }
                #endif
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 300)
        .onDisappear {
            saveSettings()
        }
    }

    private func openAPIKeySettings() {
        if let url = URL(string: "https://app.noteware.dev/settings") {
            NSWorkspace.shared.open(url)
        }
    }

    private func testConnection() {
        isTestingConnection = true

        // Use concurrency Task
        _Concurrency.Task { @MainActor in
            // Save current value first
            try? authManager.setAPIKey(apiKey)

            await authManager.testConnection()
            isTestingConnection = false
        }
    }

    private func saveSettings() {
        do {
            try authManager.setAPIKey(apiKey)
        } catch {
            print("Failed to save settings: \(error)")
        }
    }
    
    private func runDiagnostics() {
        _Concurrency.Task {
            let diagnostics = NetworkDiagnostics()
            await diagnostics.runFullDiagnostics(host: "app.noteware.dev")
        }
    }
    
    #if DEBUG
    private func generateTestKeys() {
        // Generate random API key (64 hex chars)
        let apiKeyBytes = (0..<32).map { _ in UInt8.random(in: 0...255) }
        let newAPIKey = apiKeyBytes.map { String(format: "%02x", $0) }.joined()
        
        // Set the generated key
        apiKey = newAPIKey
        
        // Save it
        do {
            try authManager.setAPIKey(newAPIKey)
            
            // Show success message
            Logger.shared.info("Generated new test API key", category: "Settings")
            Logger.shared.info("API Key: \(newAPIKey)", category: "Settings")
        } catch {
            Logger.shared.error("Failed to save generated key: \(error)", category: "Settings")
        }
    }
    #endif
}

// MARK: - Preview

#Preview {
    SettingsView()
}
