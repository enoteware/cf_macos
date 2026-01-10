//
//  AuthManager.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation
import Security
import Combine

/// Manages API authentication credentials stored in macOS Keychain
class AuthManager: ObservableObject {
    // MARK: - Properties

    static let shared = AuthManager()

    @Published var isAuthenticated: Bool = false
    @Published var lastTestResult: TestConnectionResult?

    private let serviceName = "com.clientflow.api"
    private let apiKeyAccount = "agent_api_key"
    private let logger = Logger.shared

    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    private init() {
        // Skip Keychain access in preview mode to avoid password prompts and timeouts
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PLAYGROUNDS"] == "1" {
            // In preview/playground mode, skip Keychain access
            isAuthenticated = false
            return
        }
        
        // Check authentication status on init
        // Users should set API key via Settings UI
        checkAuthenticationStatus()
        
        #if DEBUG
        // Auto-set development keys if none exist (for testing)
        setupDevelopmentKeysIfNeeded()
        #endif
    }
    
    #if DEBUG
    /// Setup development keys for testing if none exist
    private func setupDevelopmentKeysIfNeeded() {
        guard !hasValidCredentials() else { return }

        // Admin API key for enoteware@gmail.com (63edd5da-d2bf-47f2-934d-8416104ad129)
        let devAPIKey = "d8eaf6d64b2d935bbb8f8723f6bfad1cae9a03407bbd51efcff5ad1ac1ebd1a1"

        do {
            try setAPIKey(devAPIKey)
            logger.info("Set development API key for admin account", category: "AuthManager")
        } catch {
            logger.error("Failed to set development key: \(error)", category: "AuthManager")
        }
    }
    #endif

    // MARK: - Public Methods

    /// Store API key in Keychain
    func setAPIKey(_ apiKey: String) throws {
        try storeInKeychain(account: apiKeyAccount, value: apiKey)
        checkAuthenticationStatus()
    }

    /// Get API key from Keychain
    func getAPIKey() throws -> String? {
        try retrieveFromKeychain(account: apiKeyAccount)
    }

    /// Get authentication headers for API requests
    func getAuthHeaders() async throws -> [String: String]? {
        guard let apiKey = try getAPIKey() else {
            return nil
        }

        return [
            "x-agent-key": apiKey
        ]
    }

    /// Test connection to API
    func testConnection() async -> TestConnectionResult {
        do {
            let apiClient = APIClient(authManager: self)
            let _: HealthResponse = try await apiClient.request(endpoint: "/health")

            let result = TestConnectionResult(success: true, message: "Connection successful", suggestion: nil)
            await MainActor.run {
                lastTestResult = result
            }
            return result

        } catch let error as APIError {
            let result = TestConnectionResult(
                success: false,
                message: error.errorDescription ?? "Unknown error",
                suggestion: error.recoverySuggestion
            )
            await MainActor.run {
                lastTestResult = result
            }
            return result

        } catch {
            let result = TestConnectionResult(
                success: false,
                message: "Unexpected error: \(error.localizedDescription)",
                suggestion: nil
            )
            await MainActor.run {
                lastTestResult = result
            }
            return result
        }
    }

    /// Clear all stored credentials
    func clearCredentials() throws {
        try deleteFromKeychain(account: apiKeyAccount)
        checkAuthenticationStatus()
    }

    /// Check if user has valid credentials stored
    func hasValidCredentials() -> Bool {
        do {
            return try getAPIKey() != nil
        } catch {
            return false
        }
    }

    // MARK: - Private Methods

    private func checkAuthenticationStatus() {
        isAuthenticated = hasValidCredentials()
    }

    private func storeInKeychain(account: String, value: String) throws {
        let data = value.data(using: .utf8)!

        // Delete existing item first
        try? deleteFromKeychain(account: account)

        // For sandboxed macOS apps, use kSecAttrAccessibleAfterFirstUnlock
        // This avoids password prompts while remaining secure
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
            kSecAttrSynchronizable as String: false
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            logger.error("Keychain store failed with status: \(status)", category: "AuthManager")
            throw KeychainError.operationFailed(status: status)
        }
    }

    private func retrieveFromKeychain(account: String) throws -> String? {
        // Skip Keychain access in preview mode
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PLAYGROUNDS"] == "1" {
            return nil
        }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess, let data = result as? Data else {
            throw KeychainError.operationFailed(status: status)
        }

        return String(data: data, encoding: .utf8)
    }

    private func deleteFromKeychain(account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)
        if status != errSecSuccess && status != errSecItemNotFound {
            throw KeychainError.operationFailed(status: status)
        }
    }
}

// MARK: - Supporting Types

/// Result of connection test
struct TestConnectionResult {
    let success: Bool
    let message: String
    let suggestion: String?
}

/// Health check response
struct HealthResponse: Decodable {
    let status: String
    let timestamp: String
}

/// Keychain operation errors
enum KeychainError: LocalizedError {
    case operationFailed(status: OSStatus)

    var errorDescription: String? {
        switch self {
        case .operationFailed(let status):
            return "Keychain operation failed with status: \(status)"
        }
    }
}
