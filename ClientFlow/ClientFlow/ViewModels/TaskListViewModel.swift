//
//  TaskListViewModel.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation
import Combine
import _Concurrency

/// ViewModel for managing task lists and operations
class TaskListViewModel: ObservableObject {
    // MARK: - Published Properties

    @Published var tasks: [Task] = []
    @Published var isLoading = false
    @Published var error: Error?

    // Filter state
    @Published var selectedProject: Project?
    @Published var selectedStatus: TaskStatus?
    @Published var selectedPriority: TaskPriority?
    @Published var searchText = ""

    // MARK: - Private Properties

    private let tasksService: TasksService
    private let projectsService: ProjectsService
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    init(tasksService: TasksService = TasksService(),
         projectsService: ProjectsService = ProjectsService()) {
        self.tasksService = tasksService
        self.projectsService = projectsService

        setupBindings()
    }

    // MARK: - Public Methods

    /// Fetch tasks with current filters
    func fetchTasks() async {
        print("🔍 [TaskListViewModel] fetchTasks called for project: \(selectedProject?.displayName ?? "nil")")
        await MainActor.run { isLoading = true }

        do {
            let filters = TaskFilters(
                project_id: selectedProject?.id,
                list_id: nil, // TODO: Add list filtering when implemented
                status: selectedStatus?.rawValue,
                priority: selectedPriority?.rawValue
            )

            print("🌐 [TaskListViewModel] Fetching tasks with filters - project_id: \(filters.project_id ?? 0)")
            let fetchedTasks = try await tasksService.getTasks(filters: filters)

            print("✅ [TaskListViewModel] Fetched \(fetchedTasks.count) tasks")
            await MainActor.run {
                self.tasks = fetchedTasks
                self.error = nil
                self.isLoading = false
            }
        } catch {
            print("❌ [TaskListViewModel] Error fetching tasks: \(error)")
            await MainActor.run {
                self.error = error
                self.isLoading = false
            }
        }
    }

    /// Create a new task
    func createTask(title: String,
                    description: String? = nil,
                    priority: TaskPriority = .medium,
                    dueDate: Date? = nil) async -> Task? {
        let request = CreateTaskRequest(
            client_id: nil, // TODO: Get from selected client
            title: title,
            description: description,
            task_date: nil,
            due_date: dueDate?.ISO8601Format(),
            due_date_end: nil,
            priority: priority,
            status: nil,
            metadata: nil,
            media_url: nil,
            media_type: nil,
            original_filename: nil,
            service_category_id: nil,
            time_spent_hours: nil,
            invoice_id: nil,
            is_billable: nil,
            source: nil,
            source_reference: nil,
            project_id: selectedProject?.id,
            list_id: nil,
            parent_id: nil,
            label_ids: nil
        )

        do {
            let task = try await tasksService.createTask(request: request)

            // Optimistically add to local list
            await MainActor.run {
                self.tasks.insert(task, at: 0)
            }

            return task
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Update an existing task
    func updateTask(_ task: Task,
                    title: String? = nil,
                    description: String? = nil,
                    status: TaskStatus? = nil,
                    priority: TaskPriority? = nil,
                    dueDate: Date? = nil) async -> Task? {
        let request = UpdateTaskRequest(
            title: title,
            description: description,
            client_id: nil,
            task_date: nil,
            due_date: dueDate?.ISO8601Format(),
            due_date_end: nil,
            completed_date: nil,
            status: status,
            priority: priority,
            metadata: nil,
            service_category_id: nil,
            time_spent_hours: nil,
            invoice_id: nil,
            is_billable: nil,
            label_ids: nil,
            project_id: nil,
            list_id: nil,
            parent_id: nil
        )

        do {
            let updatedTask = try await tasksService.updateTask(uuid: task.uuid, request: request)

            // Update local list
            await MainActor.run {
                if let index = self.tasks.firstIndex(where: { $0.uuid == task.uuid }) {
                    self.tasks[index] = updatedTask
                }
            }

            return updatedTask
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Delete a task
    func deleteTask(_ task: Task) async -> Bool {
        do {
            try await tasksService.deleteTask(uuid: task.uuid)

            // Remove from local list
            await MainActor.run {
                self.tasks.removeAll { $0.uuid == task.uuid }
            }

            return true
        } catch {
            await MainActor.run {
                self.error = error
            }
            return false
        }
    }

    /// Move a task to a different status
    func moveTask(_ task: Task, to status: TaskStatus) async -> Task? {
        do {
            let updatedTask = try await tasksService.moveTask(uuid: task.uuid, status: status)

            // Update local list
            await MainActor.run {
                if let index = self.tasks.firstIndex(where: { $0.uuid == task.uuid }) {
                    self.tasks[index] = updatedTask
                }
            }

            return updatedTask
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Clear current error
    func clearError() {
        error = nil
    }

    // MARK: - Private Methods

    private func setupBindings() {
        // Refetch tasks when filters change
        Publishers.CombineLatest4(
            $selectedProject,
            $selectedStatus,
            $selectedPriority,
            $searchText
        )
        .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
        .sink(receiveCompletion: { _ in
            // Handle completion if needed
        }, receiveValue: { [weak self] _ in
            _Concurrency.Task {
                await self?.fetchTasks()
            }
        })
        .store(in: &cancellables)
    }
}

