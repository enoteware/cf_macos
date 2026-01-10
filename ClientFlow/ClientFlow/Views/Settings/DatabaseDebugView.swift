//
//  DatabaseDebugView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct DatabaseDebugView: View {
    @State private var showAPIKey = false
    @State private var copiedMessage: String?
    @ObservedObject private var dateFormatter = DateFormattingUtility.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // API Connection Info
                GroupBox(label: Label("API Connection", systemImage: "network")) {
                    VStack(alignment: .leading, spacing: 12) {
                        infoRow(label: "Base URL", value: "https://app.noteware.dev/api/agent")
                        infoRow(label: "Database", value: "Neon PostgreSQL (Invoi project)")
                        infoRow(label: "Project ID", value: "weathered-bread-97688648")
                        
                        if let apiKey = try? AuthManager.shared.getAPIKey() {
                            HStack {
                                Text("API Key:")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                if showAPIKey {
                                    Text(apiKey)
                                        .font(.system(.caption, design: .monospaced))
                                        .textSelection(.enabled)
                                } else {
                                    Text(String(repeating: "•", count: 20))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Button(showAPIKey ? "Hide" : "Show") {
                                    showAPIKey.toggle()
                                }
                                .buttonStyle(.borderless)
                                .font(.caption)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                // API Endpoints
                GroupBox(label: Label("API Endpoints", systemImage: "list.bullet.rectangle")) {
                    VStack(alignment: .leading, spacing: 8) {
                        endpointRow(method: "GET", path: "/health", description: "Health check")
                        endpointRow(method: "GET", path: "/projects", description: "List all projects")
                        endpointRow(method: "GET", path: "/tasks", description: "List tasks (with filters)")
                        endpointRow(method: "GET", path: "/tasks/{uuid}", description: "Get task details with comments")
                        endpointRow(method: "POST", path: "/tasks", description: "Create new task")
                        endpointRow(method: "PATCH", path: "/tasks/{uuid}", description: "Update task")
                        endpointRow(method: "GET", path: "/tasks/{uuid}/comments", description: "Get task comments")
                        endpointRow(method: "GET", path: "/tasks/{uuid}/attachments", description: "Get task attachments")
                    }
                    .padding(.vertical, 8)
                }
                
                // Database Tables
                GroupBox(label: Label("Database Tables", systemImage: "tablecells")) {
                    VStack(alignment: .leading, spacing: 8) {
                        tableRow(name: "projects", description: "Project records")
                        tableRow(name: "tasks", description: "Task records (main table)")
                        tableRow(name: "task_comments", description: "Task comments")
                        tableRow(name: "task_attachments", description: "File attachments")
                        tableRow(name: "task_labels", description: "Label definitions")
                        tableRow(name: "task_label_assignments", description: "Task-label relationships")
                        tableRow(name: "clients", description: "Client records")
                        tableRow(name: "service_categories", description: "Service/billing categories")
                    }
                    .padding(.vertical, 8)
                }
                
                // Data Models (Swift Structs)
                GroupBox(label: Label("Data Models (Swift)", systemImage: "cube")) {
                    VStack(alignment: .leading, spacing: 8) {
                        modelRow(name: "Project", fields: ["id", "client_id", "name", "description", "status", "created_at", "updated_at"])
                        modelRow(name: "Task", fields: ["uuid", "title", "description", "status", "priority", "project_id", "client_id", "due_date", "time_spent_hours", "is_billable"])
                        modelRow(name: "TaskComment", fields: ["id", "task_id", "user_id", "comment_text", "created_at"])
                        modelRow(name: "TaskAttachment", fields: ["id", "task_uuid", "file_url", "file_name", "file_type", "file_size"])
                        modelRow(name: "TaskLabel", fields: ["id", "name", "color", "user_id"])
                    }
                    .padding(.vertical, 8)
                }
                
                // Copy All Button
                Button {
                    copyAllInfo()
                } label: {
                    HStack {
                        Image(systemName: "doc.on.doc")
                        Text("Copy All Debug Info")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 8)
                
                if let message = copiedMessage {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text(message)
                            .font(.caption)
                    }
                    .padding(.top, 4)
                }
            }
            .padding()
        }
        .navigationTitle("Database & API Debug")
        .frame(minWidth: 600, minHeight: 500)
    }
    
    private func infoRow(label: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(label + ":")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 100, alignment: .leading)
            Text(value)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private func endpointRow(method: String, path: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(method)
                .font(.system(.caption2, design: .monospaced))
                .fontWeight(.semibold)
                .foregroundColor(methodColor(method))
                .frame(width: 50, alignment: .leading)
            Text(path)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .frame(width: 200, alignment: .leading)
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private func tableRow(name: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(name)
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.medium)
                .textSelection(.enabled)
                .frame(width: 180, alignment: .leading)
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private func modelRow(name: String, fields: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.semibold)
            Text("  \(fields.joined(separator: ", "))")
                .font(.system(.caption2, design: .monospaced))
                .foregroundColor(.secondary)
                .textSelection(.enabled)
        }
    }
    
    private func methodColor(_ method: String) -> Color {
        switch method {
        case "GET": return .blue
        case "POST": return .green
        case "PATCH": return .orange
        case "DELETE": return .red
        default: return .primary
        }
    }
    
    private func copyAllInfo() {
        var info = """
        === ClientFlow Debug Info ===
        
        API Connection:
        - Base URL: https://app.noteware.dev/api/agent
        - Database: Neon PostgreSQL (Invoi project)
        - Project ID: weathered-bread-97688648
        
        """
        
        if let apiKey = try? AuthManager.shared.getAPIKey() {
            info += "API Key: \(apiKey)\n"
        }
        
        info += """
        
        API Endpoints:
        - GET  /health - Health check
        - GET  /projects - List all projects
        - GET  /tasks - List tasks (with filters)
        - GET  /tasks/{uuid} - Get task details with comments
        - POST /tasks - Create new task
        - PATCH /tasks/{uuid} - Update task
        - GET  /tasks/{uuid}/comments - Get task comments
        - GET  /tasks/{uuid}/attachments - Get task attachments
        
        Database Tables:
        - projects - Project records
        - tasks - Task records (main table)
        - task_comments - Task comments
        - task_attachments - File attachments
        - task_labels - Label definitions
        - task_label_assignments - Task-label relationships
        - clients - Client records
        - service_categories - Service/billing categories
        
        Data Models (Swift):
        - Project: id, client_id, name, description, status, created_at, updated_at
        - Task: uuid, title, description, status, priority, project_id, client_id, due_date, time_spent_hours, is_billable
        - TaskComment: id, task_id, user_id, comment_text, created_at
        - TaskAttachment: id, task_uuid, file_url, file_name, file_type, file_size
        - TaskLabel: id, name, color, user_id
        
        Generated: \(DateFormattingUtility.shared.fullDateTime(Date()))
        """
        
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(info, forType: .string)
        
        copiedMessage = "Debug info copied to clipboard!"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            copiedMessage = nil
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        DatabaseDebugView()
    }
}
