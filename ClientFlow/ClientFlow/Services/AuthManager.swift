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
        
        // Generated development keys - these need to be registered in your backend
        let devAPIKey = "8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925"
        
        do {
            try setAPIKey(devAPIKey)
            logger.info("Set development API key for testing", category: "AuthManager")
            logger.warning("⚠️ This is a test key - register it in your backend to use", category: "AuthManager")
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

        // For sandboxed apps, use simpler Keychain storage without access control
        // This avoids the errSecInteractionNotAllowed (-34018) error
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked, // Available when device is unlocked
            kSecAttrSynchronizable as String: false // Don't sync across devices
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            logger.error("Keychain store failed with status: \(status)", category: "AuthManager")

            // If the first attempt fails, try a fallback approach without accessibility attribute
            if status == errSecInteractionNotAllowed || status == -34018 {
                logger.info("Retrying Keychain storage with minimal attributes", category: "AuthManager")

                let fallbackQuery: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrService as String: serviceName,
                    kSecAttrAccount as String: account,
                    kSecValueData as String: data,
                    kSecAttrSynchronizable as String: false
                ]

                let fallbackStatus = SecItemAdd(fallbackQuery as CFDictionary, nil)
                guard fallbackStatus == errSecSuccess else {
                    logger.error("Fallback Keychain store also failed with status: \(fallbackStatus)", category: "AuthManager")
                    throw KeychainError.operationFailed(status: fallbackStatus)
                }

                logger.info("Successfully stored credentials using fallback method", category: "AuthManager")
                return
            }

            throw KeychainError.operationFailed(status: status)
        }
    }

    private func retrieveFromKeychain(account: String) throws -> String? {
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
