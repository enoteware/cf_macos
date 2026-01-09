//
//  TaskList.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Task list model matching the Agent API contract
struct TaskList: Codable, Identifiable, Hashable {
    let id: Int
    let project_id: Int
    let name: String
    let position: Int
    let created_at: String
    let updated_at: String

    // Identifiable conformance
    var stableId: String { "\(id)" }

    // Computed properties for UI
    var displayName: String { name }

    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: TaskList, rhs: TaskList) -> Bool {
        lhs.id == rhs.id
    }
}