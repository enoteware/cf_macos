//
//  TaskDetailView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct TaskDetailView: View {
    @ObservedObject var viewModel: TaskDetailViewModel
    let task: Task

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Title
                Text(task.title)
                    .font(.title)

                // Status and Priority
                HStack {
                    Text("Status: \(task.displayStatus)")
                    Text("Priority: \(task.displayPriority)")
                }
                .font(.subheadline)
                .foregroundColor(.secondary)

                // Due Date
                if let dueDate = task.due_date {
                    Text("Due: \(formattedDate(dueDate))")
                        .font(.subheadline)
                        .foregroundColor(task.isOverdue ? .red : .secondary)
                }

                // Description
                if let description = task.description {
                    Text("Description")
                        .font(.headline)
                    Text(description)
                        .font(.body)
                }

                // Comments section
                Text("Comments")
                    .font(.headline)

                if viewModel.comments.isEmpty {
                    Text("No comments yet")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(viewModel.comments) { comment in
                        VStack(alignment: .leading) {
                            Text(comment.displayAuthor)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(comment.displayText)
                                .font(.body)
                        }
                        .padding()
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(8)
                    }
                }

                // Attachments section
                Text("Attachments")
                    .font(.headline)

                if viewModel.attachments.isEmpty {
                    Text("No attachments")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(viewModel.attachments) { attachment in
                        HStack {
                            Image(systemName: attachment.symbolName)
                            Text(attachment.displayName)
                            Spacer()
                            Text(attachment.displaySize)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Task Details")
        .onAppear {
            _Concurrency.Task {
                await viewModel.loadTask(uuid: task.uuid)
            }
        }
    }

    private func formattedDate(_ dateString: String) -> String {
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: dateString) else { return dateString }

        let displayFormatter = DateFormatter()
        displayFormatter.dateStyle = .medium
        displayFormatter.timeStyle = .short
        return displayFormatter.string(from: date)
    }
}

// MARK: - Preview

#Preview {
    // Create a mock task using JSON decoding
    let mockTaskJSON = """
    {
        "uuid": "test-uuid",
        "user_id": "user_123",
        "title": "Sample Task",
        "description": "This is a sample task for preview",
        "created_date": "2025-01-09T10:00:00Z",
        "status": "in_progress",
        "priority": "medium"
    }
    """
    let mockTaskData = mockTaskJSON.data(using: .utf8)!
    let mockTask = try! JSONDecoder().decode(Task.self, from: mockTaskData)
    
    return TaskDetailView(
        viewModel: TaskDetailViewModel(),
        task: mockTask
    )
}
