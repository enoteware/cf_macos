//
//  OnboardingView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct OnboardingView: View {
    // MARK: - Properties

    @ObservedObject var authManager = AuthManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var apiKey = ""
    @State private var isTestingConnection = false
    @State private var testResult: TestConnectionResult?
    @State private var hasAttemptedTest = false


    // MARK: - Body

    var body: some View {
        VStack(spacing: 24) {
            // Header
            VStack(spacing: 8) {
                Image(systemName: "key.fill")
                    .font(.system(size: 48))
                    .foregroundColor(.accentColor)

                Text("Welcome to ClientFlow")
                    .font(.title)
                    .fontWeight(.bold)

                Text("To get started, please enter your API key. It will be securely stored in your macOS Keychain.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.top, 16)

            // Get API Key button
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

            // Form fields
            VStack(spacing: 20) {
                // API Key field
                VStack(alignment: .leading, spacing: 8) {
                    Text("API Key")
                        .font(.headline)

                    HStack {
                        SecureField("Paste your API key here", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()

                        Button {
                            pasteIntoField(&apiKey)
                        } label: {
                            Image(systemName: "doc.on.clipboard")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.borderless)
                        .help("Paste from clipboard")
                    }

                    Text("Your agent API key from the backend")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Test Connection Button
                VStack(spacing: 12) {
                Button {
                    _Concurrency.Task {
                        await testConnection()
                    }
                } label: {
                        HStack {
                            if isTestingConnection {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Testing Connection...")
                            } else {
                                Image(systemName: "network")
                                Text("Test Connection")
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(apiKey.isEmpty || isTestingConnection)
                    .keyboardShortcut(.return, modifiers: [])

                    // Connection test result
                    if let result = testResult {
                        HStack(spacing: 8) {
                            Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundColor(result.success ? .green : .red)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(result.message)
                                    .font(.caption)
                                    .foregroundColor(result.success ? .green : .red)

                                if let suggestion = result.suggestion {
                                    Text(suggestion)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                    }
                }
            }
            .padding(.horizontal, 20)

            Spacer()

            // Action buttons
            VStack(spacing: 12) {
                Button {
                    saveAndContinue()
                } label: {
                    Text("Continue")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .disabled(apiKey.isEmpty)
                .keyboardShortcut(.defaultAction)

                Button {
                    dismiss()
                } label: {
                    Text("Skip for Now")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .frame(width: 500, height: 500)
        .onChange(of: apiKey) { _ in
            scheduleConnectionTest()
        }
        .onAppear {
            // Auto-populate if credentials already exist
            if let existingAPIKey = try? authManager.getAPIKey() {
                apiKey = existingAPIKey
            }
        }
    }

    // MARK: - Private Methods

    private func pasteIntoField(_ field: inout String) {
        if let pasteboardString = NSPasteboard.general.string(forType: .string) {
            field = pasteboardString
        }
    }

    private func openAPIKeySettings() {
        if let url = URL(string: "https://app.noteware.dev/settings") {
            NSWorkspace.shared.open(url)
        }
    }

    private func scheduleConnectionTest() {
        // Only test if field has content and we haven't tested yet
        guard !apiKey.isEmpty && !hasAttemptedTest else { return }

        // Schedule test after 2 second delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            _Concurrency.Task {
                await testConnection()
            }
        }
    }

    private func testConnection() async {
        guard !isTestingConnection && !apiKey.isEmpty else { return }

        await MainActor.run {
            isTestingConnection = true
            hasAttemptedTest = true
        }

        // Save current value temporarily for testing
        do {
            try authManager.setAPIKey(apiKey)
        } catch {
            await MainActor.run {
                testResult = TestConnectionResult(
                    success: false,
                    message: "Failed to save credentials: \(error.localizedDescription)",
                    suggestion: nil
                )
                isTestingConnection = false
            }
            return
        }

        // Test the connection
        let result = await authManager.testConnection()

        await MainActor.run {
            testResult = result
            isTestingConnection = false
        }
    }

    private func saveAndContinue() {
        do {
            try authManager.setAPIKey(apiKey)
            dismiss()
        } catch {
            testResult = TestConnectionResult(
                success: false,
                message: "Failed to save credentials: \(error.localizedDescription)",
                suggestion: "Please try again or contact support."
            )
        }
    }
}

// MARK: - Preview

#Preview {
    OnboardingView()
}