//
//  MenuBarPopover.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct MenuBarPopover: View {
    // MARK: - Properties

    @StateObject private var taskListViewModel = TaskListViewModel()
    @StateObject private var projectListViewModel = ProjectListViewModel()
    @ObservedObject private var dateFormatter = DateFormattingUtility.shared

    @State private var searchText = ""
    @State private var selectedProject: Project?

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("ClientFlow")
                    .font(.headline)
                Spacer()
                Button {
                    // Open main window
                    NSApp.activate(ignoringOtherApps: true)
                    if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
                        window.makeKeyAndOrderFront(nil)
                    }
                } label: {
                    Image(systemName: "arrow.up.forward.square")
                }
                .buttonStyle(.plain)
                .help("Open main window")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider()

            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search tasks...", text: $searchText)
                    .textFieldStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)

            Divider()

            // Project filter
            HStack {
                Text("Project:")
                    .foregroundColor(.secondary)
                    .font(.caption)
                Picker("Project", selection: $selectedProject) {
                    Text("All").tag(Project?.none)
                    ForEach(projectListViewModel.projects) { project in
                        Text(project.displayName).tag(project as Project?)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)

            Divider()

            // Tasks list
            if taskListViewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if taskListViewModel.tasks.isEmpty {
                VStack {
                    Text("No tasks found")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    Spacer()
                }
                .frame(height: 100)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(taskListViewModel.tasks.prefix(10)) { task in
                            TaskRowView(task: task) {
                                // Quick actions
                                await toggleTaskStatus(task)
                            }
                            .contextMenu {
                                Button("Mark Complete") {
                                    _Concurrency.Task {
                                        await toggleTaskStatus(task)
                                    }
                                }
                                Button("Open in Window") {
                                    openTaskInWindow(task)
                                }
                                Divider()
                                Button("Delete", role: .destructive) {
                                    _Concurrency.Task {
                                        await taskListViewModel.deleteTask(task)
                                    }
                                }
                            }

                            if task.id != taskListViewModel.tasks.prefix(10).last?.id {
                                Divider()
                            }
                        }
                    }
                }
                .frame(height: min(CGFloat(taskListViewModel.tasks.prefix(10).count) * 44, 300))
            }

            Divider()

            // Actions
            HStack(spacing: 0) {
                Button {
                    _Concurrency.Task {
                        await createNewTask()
                    }
                } label: {
                    HStack {
                        Image(systemName: "plus.circle")
                        Text("New Task")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .padding(.vertical, 8)

                Button {
                    // Open settings
                    NotificationCenter.default.post(name: .showSettingsWindow, object: nil)
                } label: {
                    HStack {
                        Image(systemName: "gear")
                        Text("Settings")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .padding(.vertical, 8)
            }
        }
        .frame(width: 300)
        .onAppear {
            _Concurrency.Task {
                await projectListViewModel.fetchProjects()
                await taskListViewModel.fetchTasks()
            }
        }
        .onChange(of: selectedProject) { newProject in
            taskListViewModel.selectedProject = newProject
            _Concurrency.Task {
                await taskListViewModel.fetchTasks()
            }
        }
        .onChange(of: searchText) { newSearch in
            taskListViewModel.searchText = newSearch
        }
    }

    // MARK: - Private Methods

    private func toggleTaskStatus(_ task: Task) async {
        let newStatus: TaskStatus = task.status == .completed ? .in_progress : .completed
        await taskListViewModel.moveTask(task, to: newStatus)
    }

    private func openTaskInWindow(_ task: Task) {
        // TODO: Implement opening task in main window
        NSApp.activate(ignoringOtherApps: true)
    }

    private func createNewTask() async {
        // TODO: Show quick task creation UI
        await taskListViewModel.createTask(title: "New Task")
    }
}

// MARK: - Task Row View

struct TaskRowView: View {
    let task: Task
    let onTap: () async -> Void

    var body: some View {
        HStack {
            Button {
                _Concurrency.Task {
                    await onTap()
                }
            } label: {
                HStack {
                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(task.isCompleted ? .green : .secondary)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(task.title)
                            .lineLimit(1)
                            .strikethrough(task.isCompleted)

                        if let dueDate = task.due_date {
                            HStack(spacing: 4) {
                                if task.isOverdue {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.orange)
                                        .font(.caption2)
                                }
                                Text(DateFormattingUtility.shared.friendlyDate(from: dueDate))
                                    .font(.caption2)
                                    .foregroundColor(task.isOverdue ? .red : .secondary)
                            }
                        }

                        if let projectName = task.project_name {
                            Text(projectName)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

// MARK: - Preview

#Preview {
    MenuBarPopover()
}
