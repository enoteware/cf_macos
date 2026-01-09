//
//  TaskComment.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Task comment model matching the Agent API contract
struct TaskComment: Codable, Identifiable, Hashable {
    let id: Int
    let task_id: Int
    let user_id: String
    let user_name: String
    let user_role: UserRole
    let comment_text: String
    let created_at: String
    let edited_at: String?
    let is_edited: Bool
    let attachments: [CommentAttachment]
    let can_edit: Bool
    let can_delete: Bool

    // Threading support
    let parent_comment_id: Int?
    let replies: [TaskComment]?
    let awaiting_response_from: AwaitingResponseFrom?

    // Identifiable conformance
    var stableId: String { "\(id)" }

    // Computed properties for UI
    var displayText: String { comment_text }
    var displayAuthor: String { user_name }
    var isReply: Bool { parent_comment_id != nil }

    var canModify: Bool { can_edit || can_delete }

    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: TaskComment, rhs: TaskComment) -> Bool {
        lhs.id == rhs.id
    }
}

/// User role enum
enum UserRole: String, Codable {
    case admin = "admin"
    case client = "client"

    var displayName: String {
        switch self {
        case .admin:
            return "Admin"
        case .client:
            return "Client"
        }
    }

    var symbolName: String {
        switch self {
        case .admin:
            return "person.badge.shield.checkmark"
        case .client:
            return "person"
        }
    }
}

/// Comment attachment
struct CommentAttachment: Codable, Identifiable, Hashable {
    let id: Int
    let comment_id: Int
    let file_url: String
    let file_name: String
    let file_type: String
    let file_size: Int
    let thumbnail_url: String?
    let uploaded_at: String
    let uploaded_by_user_id: String

    // Identifiable conformance
    var stableId: String { "\(id)" }

    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: CommentAttachment, rhs: CommentAttachment) -> Bool {
        lhs.id == rhs.id
    }
}