#!/usr/bin/env swift

import Foundation
import CryptoKit

// Generate a random API key (64 character hex string)
func generateAPIKey() -> String {
    let bytes = (0..<32).map { _ in UInt8.random(in: 0...255) }
    return bytes.map { String(format: "%02x", $0) }.joined()
}

// Generate a random User ID (UUID format)
func generateUserID() -> String {
    return UUID().uuidString
}

// Generate keys
let apiKey = generateAPIKey()
let userID = generateUserID()

print("Generated API Keys:")
print("==================")
print("API Key: \(apiKey)")
print("User ID: \(userID)")
print("")
print("Add these to your backend/database, then use them in the app Settings.")
