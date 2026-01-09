//
//  TaskAttachment.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Task attachment model matching the Agent API contract
struct TaskAttachment: Codable, Identifiable, Hashable {
    let id: Int
    let task_uuid: String
    let file_url: String
    let file_name: String
    let file_type: String
    let file_size: Int
    let uploaded_by: String
    let created_at: String

    // Identifiable conformance
    var stableId: String { "\(id)" }

    // Computed properties for UI
    var displayName: String { file_name }
    var displaySize: String {
        ByteCountFormatter.string(fromByteCount: Int64(file_size), countStyle: .file)
    }

    var fileExtension: String {
        (file_name as NSString).pathExtension.lowercased()
    }

    var isImage: Bool {
        ["jpg", "jpeg", "png", "gif", "webp", "bmp", "tiff"].contains(fileExtension)
    }

    var isPDF: Bool {
        fileExtension == "pdf"
    }

    var symbolName: String {
        if isImage {
            return "photo"
        } else if isPDF {
            return "doc.richtext"
        } else {
            return "doc"
        }
    }

    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: TaskAttachment, rhs: TaskAttachment) -> Bool {
        lhs.id == rhs.id
    }
}