//
//  ContentView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct ContentView: View {
    // MARK: - Properties

    @ObservedObject var authManager = AuthManager.shared

    @StateObject private var projectListViewModel = ProjectListViewModel()
    @StateObject private var taskListViewModel = TaskListViewModel()
    @StateObject private var taskDetailViewModel = TaskDetailViewModel()

    @State private var selectedProject: Project?
    @State private var selectedTask: Task?
    @State private var showOnboarding = false

    // MARK: - Body

    var body: some View {
        NavigationSplitView {
            // Sidebar: Projects
            ProjectListView(viewModel: projectListViewModel, selectedProject: $selectedProject)
                .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
        } content: {
            // Content: Tasks
            if let project = selectedProject {
                TaskListView(
                    viewModel: taskListViewModel,
                    project: project,
                    selectedTask: $selectedTask
                )
            } else {
                VStack {
                    Text("Select a project to view tasks")
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } detail: {
            // Detail: Task Details
            if let task = selectedTask {
                TaskDetailView(viewModel: taskDetailViewModel, task: task)
            } else {
                VStack {
                    Text("Select a task to view details")
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            _Concurrency.Task {
                await projectListViewModel.fetchProjects()
            }

            // Show onboarding if not authenticated
            if !authManager.isAuthenticated {
                showOnboarding = true
            }
        }
        .onChange(of: selectedProject) { newProject in
            taskListViewModel.selectedProject = newProject
            selectedTask = nil // Clear task selection when project changes
        }
        .searchable(text: $taskListViewModel.searchText, prompt: "Search tasks...")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    // Create new task
                    NotificationCenter.default.post(name: .createNewTask, object: nil)
                } label: {
                    Label("New Task", systemImage: "plus")
                }
                .keyboardShortcut("n", modifiers: [.command])
            }
        }
        .sheet(isPresented: $showOnboarding) {
            OnboardingView()
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
