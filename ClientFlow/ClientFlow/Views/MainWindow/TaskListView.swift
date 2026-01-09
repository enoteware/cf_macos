//
//  TaskListView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct TaskListView: View {
    @ObservedObject var viewModel: TaskListViewModel
    let project: Project
    @Binding var selectedTask: Task?

    var body: some View {
        List(viewModel.tasks, selection: $selectedTask) { task in
            HStack {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(task.isCompleted ? .green : .secondary)

                VStack(alignment: .leading) {
                    Text(task.title)
                        .strikethrough(task.isCompleted)

                    HStack {
                        Text(task.displayPriority)
                        if let dueDate = task.due_date {
                            Text("Due: \(formattedDate(dueDate))")
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }

                Spacer()

                if task.isOverdue {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                }
            }
            .padding(.vertical, 4)
        }
        .navigationTitle(project.displayName)
        .toolbar {
            ToolbarItem {
                Button {
                    // TODO: Create new task
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }

    private func formattedDate(_ dateString: String) -> String {
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: dateString) else { return dateString }

        let displayFormatter = DateFormatter()
        displayFormatter.dateStyle = .short
        return displayFormatter.string(from: date)
    }
}

// MARK: - Preview

#Preview {
    TaskListView(
        viewModel: TaskListViewModel(),
        project: Project(id: 1, client_id: 1, name: "Sample Project", description: nil, status: .active, created_at: "", updated_at: "", stats: nil),
        selectedTask: .constant(nil)
    )
}