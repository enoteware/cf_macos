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
    @ObservedObject private var dateFormatter = DateFormattingUtility.shared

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
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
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
            print("🔄 [ContentView] Project selection changed to: \(newProject?.displayName ?? "nil")")
            taskListViewModel.selectedProject = newProject
            selectedTask = nil // Clear task selection when project changes

            _Concurrency.Task {
                print("📥 [ContentView] Triggering task fetch for project: \(newProject?.displayName ?? "nil")")
                await taskListViewModel.fetchTasks()
            }
        }
        .onChange(of: selectedTask) { newTask in
            print("🔄 [ContentView] Task selection changed to: \(newTask?.title ?? "nil")")
            // Load task details when a task is selected
            // Only load if it's a different task to prevent duplicate loads
            if let task = newTask, taskDetailViewModel.task?.uuid != task.uuid {
                _Concurrency.Task {
                    await taskDetailViewModel.loadTask(uuid: task.uuid)
                }
            }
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

#Preview("Full App Preview") {
    ContentViewPreview()
        .frame(width: 1200, height: 800)
        .previewLayout(.fixed(width: 1200, height: 800))
}

// Preview version with mock data for instant UI updates
struct ContentViewPreview: View {
    // Use @State instead of @StateObject to avoid ViewModel initialization delays
    @State private var projects: [Project] = []
    @State private var tasks: [Task] = []
    @State private var selectedProject: Project?
    @State private var selectedTask: Task?
    @State private var searchText = ""
    
    var body: some View {
        NavigationSplitView {
            // Sidebar: Projects
            List(projects, selection: $selectedProject) { project in
                HStack {
                    Image(systemName: project.status.symbolName)
                        .foregroundColor(project.isActive ? .blue : .secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(project.displayName)
                            .font(.headline)
                        if let description = project.description {
                            Text(description)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer()
                    if let stats = project.stats, let total = stats.total_tasks {
                        Text("\(total)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.vertical, 4)
                .tag(project)
            }
            .navigationTitle("Projects")
            .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
        } content: {
            // Content: Tasks
            if let project = selectedProject {
                List(filteredTasks, selection: $selectedTask) { task in
                    HStack {
                        Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(task.isCompleted ? .green : .secondary)
                        
                        VStack(alignment: .leading) {
                            Text(task.title)
                                .strikethrough(task.isCompleted)
                            
                            HStack {
                                Text(task.displayPriority)
                                if let dueDate = task.due_date {
                                    Text("Due: \(DateFormattingUtility.shared.friendlyDate(from: dueDate))")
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
                    .tag(task)
                }
                .navigationTitle(project.displayName)
            } else {
                VStack {
                    Text("Select a project to view tasks")
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } detail: {
            // Detail: Task Details - Use real TaskDetailView with mock ViewModel
            if let task = selectedTask {
                TaskDetailView(
                    viewModel: createMockTaskDetailViewModel(for: task),
                    task: task
                )
            } else {
                VStack {
                    Text("Select a task to view details")
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .searchable(text: $searchText, prompt: "Search tasks...")
        .onAppear {
            // Pre-populate with mock data synchronously
            projects = generateMockProjects()
            if let firstProject = projects.first {
                selectedProject = firstProject
                tasks = generateMockTasks(for: firstProject)
                selectedTask = tasks.first
            }
        }
        .onChange(of: selectedProject) { newProject in
            selectedTask = nil
            if let project = newProject {
                tasks = generateMockTasks(for: project)
            }
        }
    }
    
    private var filteredTasks: [Task] {
        if searchText.isEmpty {
            return tasks
        }
        return tasks.filter { task in
            task.title.localizedCaseInsensitiveContains(searchText) ||
            task.description?.localizedCaseInsensitiveContains(searchText) == true
        }
    }
    
    
    private func generateMockProjects() -> [Project] {
        [
            Project(
                id: 1,
                client_id: 1,
                name: "Website Redesign",
                description: "Complete redesign of company website",
                status: .active,
                created_at: "2025-01-01T00:00:00Z",
                updated_at: "2025-01-09T00:00:00Z",
                stats: ProjectStats(
                    total_tasks: 12,
                    tasks_by_status: TasksByStatus(
                        not_started: 2,
                        in_progress: 5,
                        needing_review: 3,
                        completed: 2,
                        cancelled: 0,
                        billed: nil
                    ),
                    last_activity: "2025-01-09T10:00:00Z"
                )
            ),
            Project(
                id: 2,
                client_id: 1,
                name: "Mobile App Development",
                description: "iOS and Android app development",
                status: .active,
                created_at: "2025-01-05T00:00:00Z",
                updated_at: "2025-01-09T00:00:00Z",
                stats: ProjectStats(
                    total_tasks: 8,
                    tasks_by_status: TasksByStatus(
                        not_started: 1,
                        in_progress: 4,
                        needing_review: 2,
                        completed: 1,
                        cancelled: 0,
                        billed: nil
                    ),
                    last_activity: "2025-01-09T09:00:00Z"
                )
            ),
            Project(
                id: 3,
                client_id: 2,
                name: "Marketing Campaign",
                description: "Q1 marketing campaign planning",
                status: .active,
                created_at: "2025-01-08T00:00:00Z",
                updated_at: "2025-01-09T00:00:00Z",
                stats: nil
            )
        ]
    }
    
    private func createMockTaskDetailViewModel(for task: Task) -> TaskDetailViewModel {
        let viewModel = TaskDetailViewModel()
        // Pre-populate with mock data synchronously for preview
        // @Published properties are accessible, so we can set them directly
        viewModel.comments = generateMockComments(for: task)
        viewModel.attachments = generateMockAttachments(for: task)
        viewModel.task = task
        return viewModel
    }
    
    private func generateMockComments(for task: Task) -> [TaskComment] {
        let baseDate = ISO8601DateFormatter().string(from: Date())
        let comment1JSON = """
        {
            "id": 1,
            "task_id": \(task.taskId ?? 1),
            "user_id": "user-123",
            "user_name": "John Doe",
            "user_role": "admin",
            "comment_text": "Great progress on this! The wireframes look solid. Let's make sure we include mobile responsiveness in the next iteration.",
            "created_at": "\(baseDate)",
            "edited_at": null,
            "is_edited": false,
            "attachments": [],
            "can_edit": true,
            "can_delete": true,
            "parent_comment_id": null,
            "replies": null,
            "awaiting_response_from": null
        }
        """
        
        let comment2JSON = """
        {
            "id": 2,
            "task_id": \(task.taskId ?? 1),
            "user_id": "client-456",
            "user_name": "Jane Client",
            "user_role": "client",
            "comment_text": "Thanks! I have a few questions about the color scheme. Can we discuss this in our next meeting?",
            "created_at": "\(baseDate)",
            "edited_at": null,
            "is_edited": false,
            "attachments": [],
            "can_edit": false,
            "can_delete": false,
            "parent_comment_id": null,
            "replies": null,
            "awaiting_response_from": null
        }
        """
        
        let decoder = JSONDecoder()
        return [
            try! decoder.decode(TaskComment.self, from: comment1JSON.data(using: .utf8)!),
            try! decoder.decode(TaskComment.self, from: comment2JSON.data(using: .utf8)!)
        ]
    }
    
    private func generateMockAttachments(for task: Task) -> [TaskAttachment] {
        let baseDate = ISO8601DateFormatter().string(from: Date())
        let attachment1JSON = """
        {
            "id": 1,
            "task_uuid": "\(task.uuid)",
            "file_url": "https://example.com/files/wireframe.pdf",
            "file_name": "homepage_wireframe.pdf",
            "file_type": "application/pdf",
            "file_size": 245760,
            "uploaded_by": "user-123",
            "created_at": "\(baseDate)"
        }
        """
        
        let attachment2JSON = """
        {
            "id": 2,
            "task_uuid": "\(task.uuid)",
            "file_url": "https://example.com/files/mockup.png",
            "file_name": "design_mockup.png",
            "file_type": "image/png",
            "file_size": 1024000,
            "uploaded_by": "user-123",
            "created_at": "\(baseDate)"
        }
        """
        
        let decoder = JSONDecoder()
        return [
            try! decoder.decode(TaskAttachment.self, from: attachment1JSON.data(using: .utf8)!),
            try! decoder.decode(TaskAttachment.self, from: attachment2JSON.data(using: .utf8)!)
        ]
    }
    
    private func generateMockTasks(for project: Project) -> [Task] {
        let baseDate = ISO8601DateFormatter().string(from: Date())
        let dueDate1 = ISO8601DateFormatter().string(from: Calendar.current.date(byAdding: .day, value: 3, to: Date())!)
        let dueDate2 = ISO8601DateFormatter().string(from: Calendar.current.date(byAdding: .day, value: 5, to: Date())!)
        let dueDate3 = ISO8601DateFormatter().string(from: Calendar.current.date(byAdding: .day, value: 1, to: Date())!)
        let completedDate = ISO8601DateFormatter().string(from: Date())
        
        // Task 1: Comprehensive task with all fields
        let task1JSON = """
        {
            "id": 1,
            "uuid": "task-uuid-1",
            "user_id": "user-123",
            "title": "Design homepage layout",
            "description": "Create wireframes and mockups for the new homepage design. Focus on user experience and modern design principles. Include responsive breakpoints for mobile, tablet, and desktop views.",
            "client_id": \(project.client_id),
            "created_date": "\(baseDate)",
            "task_date": "\(baseDate)",
            "due_date": "\(dueDate1)",
            "status": "in_progress",
            "position": 1,
            "priority": "high",
            "project_id": \(project.id),
            "project_name": "\(project.name)",
            "client_name": "Acme Corporation",
            "client_company_name": "Acme Corp",
            "time_spent_hours": 2.5,
            "is_billable": true,
            "source": "manual",
            "service_category_id": 1,
            "service_category_name": "Web Design",
            "service_rate_per_hour": 150.0,
            "service_currency": "USD",
            "media_url": "https://example.com/media/wireframe.jpg",
            "media_type": "image/jpeg",
            "original_filename": "homepage_wireframe.jpg",
            "labels": [
                {
                    "id": 1,
                    "task_id": 1,
                    "label_id": 1,
                    "label": {
                        "id": 1,
                        "user_id": "user-123",
                        "name": "Design",
                        "color": "#FF6B6B",
                        "description": "Design-related tasks"
                    },
                    "created_at": "\(baseDate)"
                },
                {
                    "id": 2,
                    "task_id": 1,
                    "label_id": 2,
                    "label": {
                        "id": 2,
                        "user_id": "user-123",
                        "name": "Frontend",
                        "color": "#4ECDC4",
                        "description": "Frontend development"
                    },
                    "created_at": "\(baseDate)"
                }
            ]
        }
        """
        
        // Task 2: Medium priority task
        let task2JSON = """
        {
            "id": 2,
            "uuid": "task-uuid-2",
            "user_id": "user-123",
            "title": "Implement responsive navigation",
            "description": "Build the responsive navigation menu for mobile and desktop. Ensure smooth transitions and accessibility compliance.",
            "client_id": \(project.client_id),
            "created_date": "\(baseDate)",
            "task_date": "\(baseDate)",
            "due_date": "\(dueDate2)",
            "status": "not_started",
            "position": 2,
            "priority": "medium",
            "project_id": \(project.id),
            "project_name": "\(project.name)",
            "client_name": "Acme Corporation",
            "client_company_name": "Acme Corp",
            "is_billable": true,
            "source": "manual",
            "service_category_name": "Frontend Development"
        }
        """
        
        // Task 3: Completed task
        let task3JSON = """
        {
            "id": 3,
            "uuid": "task-uuid-3",
            "user_id": "user-123",
            "title": "Review design mockups",
            "description": "Review and provide feedback on the initial design mockups. Check for consistency with brand guidelines.",
            "client_id": \(project.client_id),
            "created_date": "\(baseDate)",
            "task_date": "\(baseDate)",
            "due_date": "\(dueDate3)",
            "completed_date": "\(completedDate)",
            "status": "completed",
            "position": 3,
            "priority": "high",
            "project_id": \(project.id),
            "project_name": "\(project.name)",
            "client_name": "Acme Corporation",
            "client_company_name": "Acme Corp",
            "time_spent_hours": 1.0,
            "is_billable": true,
            "source": "manual",
            "service_category_name": "Design Review"
        }
        """
        
        let decoder = JSONDecoder()
        return [
            try! decoder.decode(Task.self, from: task1JSON.data(using: .utf8)!),
            try! decoder.decode(Task.self, from: task2JSON.data(using: .utf8)!),
            try! decoder.decode(Task.self, from: task3JSON.data(using: .utf8)!)
        ]
    }
}
