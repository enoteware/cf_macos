//
//  TaskAttachmentsService.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Service for managing task attachments via the Agent API
class TaskAttachmentsService {
    private let apiClient: APIClient

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    // MARK: - Attachment Operations

    /// Get attachments for a task
    func getAttachments(taskUUID: String) async throws -> [TaskAttachment] {
        let response: AttachmentsResponse = try await apiClient.request(
            endpoint: "/tasks/\(taskUUID)/attachments"
        )

        return response.attachments
    }

    /// Upload attachment to task
    func uploadAttachment(taskUUID: String, fileURL: URL, fileName: String? = nil) async throws -> TaskAttachment {
        let fileData = try Data(contentsOf: fileURL)
        let finalFileName = fileName ?? fileURL.lastPathComponent

        return try await uploadAttachment(taskUUID: taskUUID, fileData: fileData, fileName: finalFileName)
    }

    /// Upload attachment data to task
    func uploadAttachment(taskUUID: String, fileData: Data, fileName: String) async throws -> TaskAttachment {
        // Create multipart form data
        let boundary = UUID().uuidString
        let multipartData = createMultipartData(fileData: fileData, fileName: fileName, boundary: boundary)

        // Create custom request since APIClient doesn't support multipart yet
        let url = URL(string: "https://app.noteware.dev/api/agent/tasks/\(taskUUID)/attachments")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        // Add authentication headers
        if let authHeaders = try await apiClient.authManager.getAuthHeaders() {
            for (key, value) in authHeaders {
                request.setValue(value, forHTTPHeaderField: key)
            }
        }

        // Add request headers
        request.setValue(UUID().uuidString, forHTTPHeaderField: "x-request-id")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "x-idempotency-key")

        request.httpBody = multipartData

        // Perform request
        let (data, response) = try await URLSession.shared.data(for: request)

        // Check response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(AttachmentResponse.self, from: data).attachment

        case 400:
            if let errorResponse = try? JSONDecoder().decode(APIErrorResponse.self, from: data) {
                throw APIError.badRequest(errorResponse.error)
            }
            throw APIError.badRequest("Bad request")

        case 401:
            throw APIError.unauthorized

        case 413:
            throw APIError.badRequest("File too large")

        default:
            throw APIError.unknown(httpResponse.statusCode)
        }
    }

    /// Delete attachment
    func deleteAttachment(taskUUID: String, attachmentId: Int) async throws {
        try await apiClient.request(
            endpoint: "/tasks/\(taskUUID)/attachments/\(attachmentId)",
            method: .delete
        )
    }

    // MARK: - Private Methods

    private func createMultipartData(fileData: Data, fileName: String, boundary: String) -> Data {
        var data = Data()

        // File field
        data.append("--\(boundary)\r\n".data(using: .utf8)!)
        data.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        data.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
        data.append(fileData)
        data.append("\r\n".data(using: .utf8)!)

        // End boundary
        data.append("--\(boundary)--\r\n".data(using: .utf8)!)

        return data
    }
}

// MARK: - Request/Response Types

/// Attachments response
struct AttachmentsResponse: Decodable {
    let attachments: [TaskAttachment]
}

/// Single attachment response
struct AttachmentResponse: Decodable {
    let attachment: TaskAttachment
}