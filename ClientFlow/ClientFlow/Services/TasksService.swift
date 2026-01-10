//
//  TasksService.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Service for managing tasks via the Agent API
class TasksService {
    private let apiClient: APIClient

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    // MARK: - Task CRUD Operations

    /// Get tasks with optional filters
    func getTasks(filters: TaskFilters? = nil) async throws -> [Task] {
        var queryItems: [URLQueryItem] = []

        if let projectId = filters?.project_id {
            queryItems.append(URLQueryItem(name: "project_id", value: String(projectId)))
        }

        if let listId = filters?.list_id {
            queryItems.append(URLQueryItem(name: "list_id", value: String(listId)))
        }

        if let status = filters?.status {
            queryItems.append(URLQueryItem(name: "status", value: status))
        }

        if let priority = filters?.priority {
            queryItems.append(URLQueryItem(name: "priority", value: priority))
        }

        let response: TasksResponse = try await apiClient.request(
            endpoint: "/tasks",
            queryItems: queryItems.isEmpty ? nil : queryItems
        )

        return response.tasks
    }

    /// Get single task by UUID
    func getTask(uuid: String) async throws -> TaskWithComments {
        let response: TaskWithCommentsResponse = try await apiClient.request(
            endpoint: "/tasks/\(uuid)"
        )

        return response.task
    }

    /// Create new task
    func createTask(request: CreateTaskRequest) async throws -> Task {
        let response: CreateTaskResponse = try await apiClient.request(
            endpoint: "/tasks",
            method: .post,
            body: request,
            idempotencyKey: UUID().uuidString
        )

        return response.task
    }

    /// Update task
    func updateTask(uuid: String, request: UpdateTaskRequest) async throws -> Task {
        let response: TaskResponse = try await apiClient.request(
            endpoint: "/tasks/\(uuid)",
            method: .patch,
            body: request
        )

        return response.task
    }

    /// Delete task
    func deleteTask(uuid: String) async throws {
        try await apiClient.request(
            endpoint: "/tasks/\(uuid)",
            method: .delete
        )
    }

    /// Move task between lists/statuses
    func moveTask(uuid: String, listId: Int? = nil, status: TaskStatus? = nil, position: Int? = nil) async throws -> Task {
        let request = MoveTaskRequest(
            list_id: listId,
            status: status,
            position: position
        )

        let response: TaskResponse = try await apiClient.request(
            endpoint: "/tasks/\(uuid)/move",
            method: .post,
            body: request
        )

        return response.task
    }
}

// MARK: - Request/Response Types

/// Task with comments response
struct TaskWithCommentsResponse: Decodable {
    let task: TaskWithComments
}

/// Task with comments (extends Task)
struct TaskWithComments: Decodable {
    let id: Int?
    let uuid: String
    let user_id: String
    let client_id: Int?
    let title: String
    let description: String?
    let metadata_json: String?
    let metadata: [String: AnyCodable]?
    let created_date: String
    let task_date: String?
    let due_date: String?
    let due_date_end: String?
    let completed_date: String?
    let status: TaskStatus
    let position: Int?
    let priority: TaskPriority
    let project_id: Int?
    let project_name: String?
    let list_id: Int?
    let parent_id: Int?
    let subtasks: [Task]?
    let media_url: String?
    let media_type: String?
    let original_filename: String?
    let service_category_id: Int?
    let time_spent_hours: Double?
    let invoice_id: Int?
    let is_billable: Bool?
    let is_archived: Bool?
    let source: TaskSource?
    let source_reference: String?
    let awaiting_response_from: AwaitingResponseFrom?
    let labels: [TaskLabelAssignment]?
    let created_at: String?
    let updated_at: String?
    let client_name: String?
    let client_short_name: String?
    let client_company_name: String?
    let client_first_name: String?
    let client_last_name: String?
    let client_logo_url: String?
    let client_type: ClientType?
    let service_category_name: String?
    let service_category_short_name: String?
    let service_rate_per_hour: Double?
    let service_currency: String?
    let invoice_number: String?

    // Additional comments field
    let comments: [TaskComment]

    var task: Task {
        Task(
            taskId: id,
            uuid: uuid,
            user_id: user_id,
            title: title,
            description: description,
            client_id: client_id,
            created_date: created_date,
            task_date: task_date,
            due_date: due_date,
            due_date_end: due_date_end,
            completed_date: completed_date,
            created_at: created_at,
            updated_at: updated_at,
            status: status,
            position: position,
            priority: priority,
            project_id: project_id,
            project_name: project_name,
            list_id: list_id,
            parent_id: parent_id,
            subtasks: subtasks,
            media_url: media_url,
            media_type: media_type,
            original_filename: original_filename,
            service_category_id: service_category_id,
            time_spent_hours: time_spent_hours,
            invoice_id: invoice_id,
            is_billable: is_billable,
            is_archived: is_archived,
            source: source,
            source_reference: source_reference,
            awaiting_response_from: awaiting_response_from,
            labels: labels,
            metadata_json: metadata_json,
            metadata: metadata,
            client_name: client_name,
            client_short_name: client_short_name,
            client_company_name: client_company_name,
            client_first_name: client_first_name,
            client_last_name: client_last_name,
            client_logo_url: client_logo_url,
            client_type: client_type,
            service_category_name: service_category_name,
            service_category_short_name: service_category_short_name,
            service_rate_per_hour: service_rate_per_hour,
            service_currency: service_currency,
            invoice_number: invoice_number
        )
    }
}

/// Create task response
struct CreateTaskResponse: Decodable {
    let success: Bool
    let task: Task
    let meta: CreateTaskMeta
}

/// Create task metadata
struct CreateTaskMeta: Decodable {
    let request_id: String
    let created: Bool
}

/// Task response
struct TaskResponse: Decodable {
    let task: Task
}

/// Create task request (matches API contract)
struct CreateTaskRequest: Encodable {
    let client_id: Int?
    let title: String
    let description: String?
    let task_date: String?
    let due_date: String?
    let due_date_end: String?
    let priority: TaskPriority?
    let status: TaskStatus?
    let metadata: [String: AnyCodable]?
    let media_url: String?
    let media_type: String?
    let original_filename: String?
    let service_category_id: Int?
    let time_spent_hours: Double?
    let invoice_id: Int?
    let is_billable: Bool?
    let source: TaskSource?
    let source_reference: String?
    let project_id: Int?
    let list_id: Int?
    let parent_id: Int?
    let label_ids: [Int]?
}

/// Update task request (matches API contract)
struct UpdateTaskRequest: Encodable {
    let title: String?
    let description: String?
    let client_id: Int?
    let task_date: String?
    let due_date: String?
    let due_date_end: String?
    let completed_date: String?
    let status: TaskStatus?
    let priority: TaskPriority?
    let metadata: [String: AnyCodable]?
    let service_category_id: Int?
    let time_spent_hours: Double?
    let invoice_id: Int?
    let is_billable: Bool?
    let label_ids: [Int]?
    let project_id: Int?
    let list_id: Int?
    let parent_id: Int?
}

/// Move task request
struct MoveTaskRequest: Encodable {
    let list_id: Int?
    let status: TaskStatus?
    let position: Int?
}

/// Task filters (matches API contract)
struct TaskFilters {
    let project_id: Int?
    let list_id: Int?
    let status: String?
    let priority: String?
}