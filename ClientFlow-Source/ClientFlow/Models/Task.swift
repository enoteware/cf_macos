//
//  Task.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Task model matching the Agent API contract
struct Task: Codable, Identifiable, Hashable {
    // Primary identifiers
    let id: Int?
    let uuid: String
    let user_id: String  // Can be number or string in API

    // Basic info
    let title: String
    let description: String?

    // Client association
    let client_id: Int?

    // Dates
    let created_date: String
    let task_date: String?  // Date when the task started/occurred
    let due_date: String?
    let due_date_end: String?
    let completed_date: String?
    let created_at: String?
    let updated_at: String?

    // Status and workflow
    let status: TaskStatus
    let position: Int?
    let priority: TaskPriority

    // Project organization
    let project_id: Int?
    let project_name: String?
    let list_id: Int?
    let parent_id: Int?

    // Hierarchical tasks
    let subtasks: [Task]?

    // Media attachments
    let media_url: String?
    let media_type: String?
    let original_filename: String?

    // Service and billing
    let service_category_id: Int?
    let time_spent_hours: Double?
    let invoice_id: Int?
    let is_billable: Bool?

    // Archival
    let is_archived: Bool?

    // Source tracking
    let source: TaskSource?
    let source_reference: String?

    // Workflow state
    let awaiting_response_from: AwaitingResponseFrom?

    // Labels
    let labels: [TaskLabelAssignment]?

    // Flexible metadata
    let metadata_json: String?
    let metadata: [String: AnyCodable]?

    // Client information (populated from JOINs)
    let client_name: String?
    let client_short_name: String?
    let client_company_name: String?
    let client_first_name: String?
    let client_last_name: String?
    let client_logo_url: String?
    let client_type: ClientType?

    // Service category information
    let service_category_name: String?
    let service_category_short_name: String?
    let service_rate_per_hour: Double?
    let service_currency: String?

    // Invoice information
    let invoice_number: String?

    // Identifiable conformance
    var stableId: String { uuid }

    // Computed properties for UI
    var isCompleted: Bool {
        status == .completed || status == .cancelled || status == .billed
    }

    var isOverdue: Bool {
        guard let dueDate = due_date, !isCompleted else { return false }
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: dueDate) else { return false }
        return date < Date()
    }

    var displayStatus: String {
        status.displayName
    }

    var displayPriority: String {
        priority.displayName
    }

    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(uuid)
    }

    static func == (lhs: Task, rhs: Task) -> Bool {
        lhs.uuid == rhs.uuid
    }
}

/// Awaiting response enum
enum AwaitingResponseFrom: String, Codable {
    case admin = "admin"
    case client = "client"

    var displayName: String {
        switch self {
        case .admin:
            return "Waiting for Admin"
        case .client:
            return "Waiting for Client"
        }
    }
}

/// Client type enum
enum ClientType: String, Codable {
    case individual = "individual"
    case organization = "organization"

    var displayName: String {
        switch self {
        case .individual:
            return "Individual"
        case .organization:
            return "Organization"
        }
    }
}

/// Task label assignment
struct TaskLabelAssignment: Codable, Identifiable, Hashable {
    let id: Int?
    let task_id: Int
    let label_id: Int
    let label: TaskLabel?
    let created_at: String?

    var stableId: String { "\(task_id)_\(label_id)" }
}

/// Task label
struct TaskLabel: Codable, Identifiable, Hashable {
    let id: Int?
    let user_id: String
    let name: String
    let color: String
    let description: String?
    let created_at: String?
    let updated_at: String?

    var stableId: String { "\(user_id)_\(name)" }
}