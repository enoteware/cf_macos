//
//  ProjectsService.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Service for managing projects via the Agent API
class ProjectsService {
    private let apiClient: APIClient

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    // MARK: - Project Operations

    /// Get projects with optional client filter
    func getProjects(clientId: Int? = nil) async throws -> [Project] {
        print("[ProjectsService] getProjects() called, clientId: \(clientId?.description ?? "nil")")
        let queryItems: [URLQueryItem]? = clientId.map {
            [URLQueryItem(name: "client_id", value: String($0))]
        }

        print("[ProjectsService] Making API request to /projects...")
        let response: ProjectsResponse = try await apiClient.request(
            endpoint: "/projects",
            queryItems: queryItems
        )
        print("[ProjectsService] Got response with \(response.projects.count) projects")

        return response.projects
    }

    /// Get project summary with task counts
    func getProjectSummaries(clientId: Int? = nil) async throws -> [ProjectWithTaskCount] {
        let queryItems: [URLQueryItem]? = clientId.map {
            [URLQueryItem(name: "client_id", value: String($0))]
        }

        let response: ProjectSummariesResponse = try await apiClient.request(
            endpoint: "/projects/summary",
            queryItems: queryItems
        )

        return response.projects
    }

    /// Get single project by ID
    func getProject(id: Int) async throws -> Project {
        let response: ProjectResponse = try await apiClient.request(
            endpoint: "/projects/\(id)"
        )

        return response.project
    }

    /// Create new project
    func createProject(clientId: Int, name: String, description: String? = nil) async throws -> Project {
        let request = CreateProjectRequest(
            client_id: clientId,
            name: name,
            description: description
        )

        let response: ProjectResponse = try await apiClient.request(
            endpoint: "/projects",
            method: .post,
            body: request
        )

        return response.project
    }

    /// Update project
    func updateProject(id: Int, name: String? = nil, description: String? = nil) async throws -> Project {
        let request = UpdateProjectRequest(
            name: name,
            description: description
        )

        let response: ProjectResponse = try await apiClient.request(
            endpoint: "/projects/\(id)",
            method: .patch,
            body: request
        )

        return response.project
    }

    /// Delete project
    func deleteProject(id: Int) async throws {
        try await apiClient.request(
            endpoint: "/projects/\(id)",
            method: .delete
        )
    }

    // MARK: - Task List Operations

    /// Get task lists for a project
    func getProjectLists(projectId: Int) async throws -> [TaskList] {
        let response: TaskListsResponse = try await apiClient.request(
            endpoint: "/projects/\(projectId)/lists"
        )

        return response.lists
    }

    /// Create task list
    func createTaskList(projectId: Int, name: String) async throws -> TaskList {
        let request = CreateTaskListRequest(name: name)

        let response: TaskListResponse = try await apiClient.request(
            endpoint: "/projects/\(projectId)/lists",
            method: .post,
            body: request
        )

        return response.list
    }

    // MARK: - Project Tasks Operations

    /// Get tasks for a specific project
    func getProjectTasks(projectId: Int) async throws -> [Task] {
        let response: TasksResponse = try await apiClient.request(
            endpoint: "/projects/\(projectId)/tasks"
        )

        return response.tasks
    }
}

// MARK: - Request/Response Types

/// Projects list response
struct ProjectsResponse: Decodable {
    let projects: [Project]
}

/// Project summaries response
struct ProjectSummariesResponse: Decodable {
    let projects: [ProjectWithTaskCount]
}

/// Single project response
struct ProjectResponse: Decodable {
    let project: Project
}

/// Create project request
struct CreateProjectRequest: Encodable {
    let client_id: Int
    let name: String
    let description: String?
}

/// Update project request
struct UpdateProjectRequest: Encodable {
    let name: String?
    let description: String?
}

/// Task lists response
struct TaskListsResponse: Decodable {
    let lists: [TaskList]
}

/// Single task list response
struct TaskListResponse: Decodable {
    let list: TaskList
}

/// Create task list request
struct CreateTaskListRequest: Encodable {
    let name: String
}

/// Tasks response
struct TasksResponse: Decodable {
    let tasks: [Task]
}