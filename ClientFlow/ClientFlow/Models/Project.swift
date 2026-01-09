//
//  Project.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Project model matching the Agent API contract
struct Project: Codable, Identifiable, Hashable {
    let id: Int
    let client_id: Int
    let name: String
    let description: String?
    let status: ProjectStatus
    let created_at: String
    let updated_at: String

    // Identifiable conformance
    var stableId: String { "\(id)" }

    // Computed properties for UI
    var displayName: String { name }
    var displayDescription: String { description ?? "No description" }

    var isActive: Bool { status == .active }

    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Project, rhs: Project) -> Bool {
        lhs.id == rhs.id
    }
}

/// Project status enum
enum ProjectStatus: String, Codable {
    case active = "active"
    case archived = "archived"

    var displayName: String {
        switch self {
        case .active:
            return "Active"
        case .archived:
            return "Archived"
        }
    }

    var symbolName: String {
        switch self {
        case .active:
            return "folder"
        case .archived:
            return "archivebox"
        }
    }
}

/// Project with task count for summary endpoints
struct ProjectWithTaskCount: Codable, Identifiable, Hashable {
    let id: Int
    let client_id: Int
    let name: String
    let description: String?
    let status: ProjectStatus
    let created_at: String
    let updated_at: String
    let task_count: Int

    // Computed property to create Project
    var project: Project {
        Project(
            id: id,
            client_id: client_id,
            name: name,
            description: description,
            status: status,
            created_at: created_at,
            updated_at: updated_at
        )
    }

    // Identifiable conformance
    var stableId: String { "\(id)" }

    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: ProjectWithTaskCount, rhs: ProjectWithTaskCount) -> Bool {
        lhs.id == rhs.id
    }
}