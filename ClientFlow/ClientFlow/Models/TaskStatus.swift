//
//  TaskStatus.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Task status enum matching the Agent API
enum TaskStatus: String, Codable, CaseIterable {
    case not_started = "not_started"
    case pending = "pending"        // Legacy, maps to not_started
    case in_progress = "in_progress"
    case needing_review = "needing_review"
    case review = "review"          // Legacy, maps to needing_review
    case completed = "completed"
    case cancelled = "cancelled"
    case billed = "billed"

    /// Display name for UI
    var displayName: String {
        switch self {
        case .not_started, .pending:
            return "To Do"
        case .in_progress:
            return "In Progress"
        case .needing_review, .review:
            return "Review"
        case .completed:
            return "Done"
        case .cancelled:
            return "Cancelled"
        case .billed:
            return "Billed"
        }
    }

    /// SF Symbol name for status
    var symbolName: String {
        switch self {
        case .not_started, .pending:
            return "circle"
        case .in_progress:
            return "clock"
        case .needing_review, .review:
            return "eye"
        case .completed:
            return "checkmark.circle.fill"
        case .cancelled:
            return "xmark.circle"
        case .billed:
            return "dollarsign.circle"
        }
    }

    /// Color name for status
    var colorName: String {
        switch self {
        case .not_started, .pending:
            return "gray"
        case .in_progress:
            return "blue"
        case .needing_review, .review:
            return "orange"
        case .completed:
            return "green"
        case .cancelled:
            return "red"
        case .billed:
            return "purple"
        }
    }
}