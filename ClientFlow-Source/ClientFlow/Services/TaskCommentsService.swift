//
//  TaskCommentsService.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Service for managing task comments via the Agent API
class TaskCommentsService {
    private let apiClient: APIClient

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    // MARK: - Comment Operations

    /// Get comments for a task
    func getComments(taskUUID: String, userRole: UserRole = .client) async throws -> [TaskComment] {
        var headers: [String: String] = [:]
        headers["x-user-role"] = userRole.rawValue

        // Note: The APIClient doesn't support custom headers yet, so we'll work with the standard ones
        let response: CommentsResponse = try await apiClient.request(
            endpoint: "/tasks/\(taskUUID)/comments"
        )

        return response.comments
    }

    /// Add comment to task
    func addComment(
        taskUUID: String,
        text: String,
        userName: String? = nil,
        userRole: UserRole = .client,
        attachmentIds: [Int]? = nil,
        parentCommentId: Int? = nil
    ) async throws -> TaskComment {
        let request = CreateCommentRequest(
            comment_text: text,
            attachment_ids: attachmentIds,
            parent_comment_id: parentCommentId
        )

        // Set optional headers for user context
        var headers: [String: String] = [:]
        if let userName = userName {
            headers["x-user-name"] = userName
        }
        headers["x-user-role"] = userRole.rawValue

        // Note: APIClient would need to be extended to support additional headers
        let response: CreateCommentResponse = try await apiClient.request(
            endpoint: "/tasks/\(taskUUID)/comments",
            method: .post,
            body: request,
            idempotencyKey: UUID().uuidString
        )

        return response.comment
    }

    /// Update comment
    func updateComment(
        taskUUID: String,
        commentId: Int,
        text: String,
        attachmentIds: [Int]? = nil
    ) async throws -> TaskComment {
        let request = UpdateCommentRequest(
            comment_text: text,
            attachment_ids: attachmentIds
        )

        let response: CommentResponse = try await apiClient.request(
            endpoint: "/tasks/\(taskUUID)/comments/\(commentId)",
            method: .patch,
            body: request
        )

        return response.comment
    }

    /// Delete comment
    func deleteComment(taskUUID: String, commentId: Int) async throws {
        try await apiClient.request(
            endpoint: "/tasks/\(taskUUID)/comments/\(commentId)",
            method: .delete
        )
    }
}

// MARK: - Request/Response Types

/// Comments response
struct CommentsResponse: Decodable {
    let comments: [TaskComment]
}

/// Single comment response
struct CommentResponse: Decodable {
    let comment: TaskComment
}

/// Create comment response
struct CreateCommentResponse: Decodable {
    let success: Bool
    let comment: TaskComment
    let meta: CreateCommentMeta
}

/// Create comment metadata
struct CreateCommentMeta: Decodable {
    let request_id: String
    let created: Bool
}

/// Create comment request
struct CreateCommentRequest: Encodable {
    let comment_text: String
    let attachment_ids: [Int]?
    let parent_comment_id: Int?
}

/// Update comment request
struct UpdateCommentRequest: Encodable {
    let comment_text: String
    let attachment_ids: [Int]?
}