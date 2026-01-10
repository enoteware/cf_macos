//
//  TaskListView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct TaskListView: View {
    @ObservedObject var viewModel: TaskListViewModel
    @ObservedObject private var dateFormatter = DateFormattingUtility.shared
    let project: Project
    @Binding var selectedTask: Task?

    var body: some View {
        Group {
            if viewModel.isLoading {
                VStack {
                    ProgressView("Loading tasks...")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                VStack {
                    Text("Error loading tasks")
                        .font(.headline)
                    Text(error.localizedDescription)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else if viewModel.tasks.isEmpty {
                VStack {
                    Text("No tasks found")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(viewModel.tasks, selection: $selectedTask) { task in
                    HStack(spacing: 10) {
                        Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(task.isCompleted ? .green : .secondary)
                            .font(.body)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(task.title)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .strikethrough(task.isCompleted)
                                .lineLimit(2)

                            HStack(spacing: 8) {
                                Text(task.displayPriority)
                                    .font(.caption2)
                                if let dueDate = task.due_date {
                                    Text("•")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Text("Due: \(DateFormattingUtility.shared.friendlyDate(from: dueDate))")
                                        .font(.caption2)
                                }
                            }
                            .foregroundColor(.secondary)
                        }

                        Spacer()

                        if task.isOverdue {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                                .font(.caption)
                        }
                    }
                    .padding(.vertical, 6)
                    .tag(task)
                }
            }
        }
        .onAppear {
            print("📋 [TaskListView] View appeared for project: \(project.displayName)")
            print("📋 [TaskListView] Current tasks count: \(viewModel.tasks.count)")
        }
        .onChange(of: viewModel.tasks) { newTasks in
            print("🔄 [TaskListView] Tasks updated: \(newTasks.count) tasks")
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

}

// MARK: - Preview

#Preview {
    TaskListView(
        viewModel: TaskListViewModel(),
        project: Project(id: 1, client_id: 1, name: "Sample Project", description: nil, status: .active, created_at: "", updated_at: "", stats: nil),
        selectedTask: .constant(nil)
    )
}