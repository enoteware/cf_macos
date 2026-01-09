//
//  TaskSource.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Task source enum matching the Agent API
enum TaskSource: String, Codable {
    case manual = "manual"
    case email = "email"
    case telegram = "telegram"
    case api = "api"
    case gmail = "gmail"
    case upload = "upload"

    /// Display name for UI
    var displayName: String {
        switch self {
        case .manual:
            return "Manual"
        case .email:
            return "Email"
        case .telegram:
            return "Telegram"
        case .api:
            return "API"
        case .gmail:
            return "Gmail"
        case .upload:
            return "Upload"
        }
    }

    /// SF Symbol name for source
    var symbolName: String {
        switch self {
        case .manual:
            return "hand.draw"
        case .email:
            return "envelope"
        case .telegram:
            return "paperplane"
        case .api:
            return "terminal"
        case .gmail:
            return "mail"
        case .upload:
            return "arrow.up.doc"
        }
    }
}