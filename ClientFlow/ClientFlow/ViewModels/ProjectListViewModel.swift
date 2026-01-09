//
//  ProjectListViewModel.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation
import Combine

/// ViewModel for managing project lists and operations
class ProjectListViewModel: ObservableObject {
    // MARK: - Published Properties

    @Published var projects: [Project] = []
    @Published var selectedProject: Project?
    @Published var isLoading = false
    @Published var error: Error?

    // MARK: - Private Properties

    private let projectsService: ProjectsService
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    init(projectsService: ProjectsService = ProjectsService()) {
        self.projectsService = projectsService
    }

    // MARK: - Public Methods

    /// Fetch all projects
    func fetchProjects() async {
        print("[ProjectListViewModel] fetchProjects() called")
        await MainActor.run { 
            isLoading = true
            error = nil
            print("[ProjectListViewModel] Set isLoading = true")
        }

        do {
            print("[ProjectListViewModel] About to call projectsService.getProjects()...")
            let fetchedProjects = try await projectsService.getProjects()
            print("[ProjectListViewModel] Successfully fetched \(fetchedProjects.count) projects")
            for project in fetchedProjects {
                print("[ProjectListViewModel] - Project: \(project.name) (ID: \(project.id))")
            }

            await MainActor.run {
                print("[ProjectListViewModel] Updating UI with \(fetchedProjects.count) projects")
                self.projects = fetchedProjects
                self.error = nil
                self.isLoading = false
                print("[ProjectListViewModel] Set isLoading = false, projects count: \(self.projects.count)")
            }
        } catch {
            print("[ProjectListViewModel] ❌ ERROR fetching projects: \(error)")
            print("[ProjectListViewModel] Error type: \(type(of: error))")
            if let apiError = error as? APIError {
                print("[ProjectListViewModel] API Error details: \(apiError.localizedDescription)")
            }
            if let urlError = error as? URLError {
                print("[ProjectListViewModel] URL Error code: \(urlError.code.rawValue)")
                print("[ProjectListViewModel] URL Error description: \(urlError.localizedDescription)")
            }
            await MainActor.run {
                self.error = error
                self.isLoading = false
                print("[ProjectListViewModel] Set error and isLoading = false")
            }
        }
    }

    /// Get project summaries with task counts
    func fetchProjectSummaries() async {
        await MainActor.run { isLoading = true }

        do {
            let summaries = try await projectsService.getProjectSummaries()

            await MainActor.run {
                self.projects = summaries.map { $0.project }
                self.error = nil
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.error = error
                self.isLoading = false
            }
        }
    }

    /// Create a new project
    func createProject(clientId: Int, name: String, description: String? = nil) async -> Project? {
        do {
            let project = try await projectsService.createProject(
                clientId: clientId,
                name: name,
                description: description
            )

            // Add to local list
            await MainActor.run {
                self.projects.insert(project, at: 0)
            }

            return project
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Update a project
    func updateProject(_ project: Project, name: String? = nil, description: String? = nil) async -> Project? {
        do {
            let updatedProject = try await projectsService.updateProject(
                id: project.id,
                name: name,
                description: description
            )

            // Update local list
            await MainActor.run {
                if let index = self.projects.firstIndex(where: { $0.id == project.id }) {
                    self.projects[index] = updatedProject
                }
            }

            return updatedProject
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Delete a project
    func deleteProject(_ project: Project) async -> Bool {
        do {
            try await projectsService.deleteProject(id: project.id)

            // Remove from local list
            await MainActor.run {
                self.projects.removeAll { $0.id == project.id }
                if self.selectedProject?.id == project.id {
                    self.selectedProject = nil
                }
            }

            return true
        } catch {
            await MainActor.run {
                self.error = error
            }
            return false
        }
    }

    /// Select a project
    func selectProject(_ project: Project?) {
        selectedProject = project
    }

    /// Get task lists for selected project
    func getTaskListsForSelectedProject() async -> [TaskList]? {
        guard let projectId = selectedProject?.id else { return nil }

        do {
            return try await projectsService.getProjectLists(projectId: projectId)
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Get tasks for selected project
    func getTasksForSelectedProject() async -> [Task]? {
        guard let projectId = selectedProject?.id else { return nil }

        do {
            return try await projectsService.getProjectTasks(projectId: projectId)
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
}