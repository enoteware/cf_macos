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
    private let userIdAccount = "user_id"
    private let logger = Logger.shared

    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    private init() {
        setupDevelopmentCredentialsIfNeeded()
        checkAuthenticationStatus()
    }
    
    /// Setup development credentials if not already set
    /// This is a convenience for development - in production, users should set these via Settings
    private func setupDevelopmentCredentialsIfNeeded() {
        // Only set if credentials don't already exist
        // Check without throwing errors to avoid Keychain prompts
        let hasAPIKey: Bool
        let hasUserID: Bool
        
        do {
            hasAPIKey = try getAPIKey() != nil
        } catch {
            hasAPIKey = false
        }
        
        do {
            hasUserID = try getUserID() != nil
        } catch {
            hasUserID = false
        }
        
        if !hasAPIKey || !hasUserID {
            #if DEBUG
            // Development credentials - set these for local testing
            let devAPIKey = "8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925"
            let devUserID = "63edd5da-d2bf-47f2-934d-8416104ad129"
            
            // Set credentials only if they don't exist
            if !hasAPIKey {
                do {
                    try setAPIKey(devAPIKey)
                    logger.info("Set development API key", category: "AuthManager")
                } catch {
                    logger.error("Failed to set API key: \(error)", category: "AuthManager")
                }
            }
            if !hasUserID {
                do {
                    try setUserID(devUserID)
                    logger.info("Set development User ID", category: "AuthManager")
                } catch {
                    logger.error("Failed to set User ID: \(error)", category: "AuthManager")
                }
            }
            #endif
        }
    }

    // MARK: - Public Methods

    /// Store API key in Keychain
    func setAPIKey(_ apiKey: String) throws {
        try storeInKeychain(account: apiKeyAccount, value: apiKey)
        checkAuthenticationStatus()
    }

    /// Store user ID in Keychain
    func setUserID(_ userID: String) throws {
        try storeInKeychain(account: userIdAccount, value: userID)
        checkAuthenticationStatus()
    }

    /// Get API key from Keychain
    func getAPIKey() throws -> String? {
        try retrieveFromKeychain(account: apiKeyAccount)
    }

    /// Get user ID from Keychain
    func getUserID() throws -> String? {
        try retrieveFromKeychain(account: userIdAccount)
    }

    /// Get authentication headers for API requests
    func getAuthHeaders() async throws -> [String: String]? {
        guard let apiKey = try getAPIKey(), let userID = try getUserID() else {
            return nil
        }

        return [
            "x-agent-key": apiKey,
            "x-user-id": userID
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
        try deleteFromKeychain(account: userIdAccount)
        checkAuthenticationStatus()
    }

    /// Check if user has valid credentials stored
    func hasValidCredentials() -> Bool {
        do {
            let hasAPIKey = try getAPIKey() != nil
            let hasUserID = try getUserID() != nil
            return hasAPIKey && hasUserID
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

        // Create access control that doesn't require user authentication
        // This prevents the password prompt on every app launch
        var accessError: Unmanaged<CFError>?
        guard let accessControl = SecAccessControlCreateWithFlags(
            kCFAllocatorDefault,
            kSecAttrAccessibleAfterFirstUnlock,
            [], // No additional flags - this is key to avoiding prompts
            &accessError
        ) else {
            if let error = accessError?.takeRetainedValue() {
                logger.error("Failed to create access control: \(error)", category: "AuthManager")
            }
            throw KeychainError.operationFailed(status: errSecParam)
        }

        // Create new item with access control
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessControl as String: accessControl,
            kSecAttrSynchronizable as String: false,
            kSecUseDataProtectionKeychain as String: true // Use data protection keychain (more modern)
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            logger.error("Keychain store failed with status: \(status)", category: "AuthManager")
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
