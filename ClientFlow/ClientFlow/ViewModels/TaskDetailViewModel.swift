//
//  TaskDetailViewModel.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation
import Combine

/// ViewModel for managing task details, comments, and attachments
class TaskDetailViewModel: ObservableObject {
    // MARK: - Published Properties

    @Published var task: Task?
    @Published var comments: [TaskComment] = []
    @Published var attachments: [TaskAttachment] = []
    @Published var isLoading = false
    @Published var error: Error?

    // MARK: - Private Properties

    private let tasksService: TasksService
    private let commentsService: TaskCommentsService
    private let attachmentsService: TaskAttachmentsService
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    init(tasksService: TasksService = TasksService(),
         commentsService: TaskCommentsService = TaskCommentsService(),
         attachmentsService: TaskAttachmentsService = TaskAttachmentsService()) {
        self.tasksService = tasksService
        self.commentsService = commentsService
        self.attachmentsService = attachmentsService
    }

    // MARK: - Public Methods

    /// Load task details with comments
    func loadTask(uuid: String) async {
        await MainActor.run { isLoading = true }

        do {
            let taskWithComments = try await tasksService.getTask(uuid: uuid)

            await MainActor.run {
                self.task = taskWithComments.task
                self.comments = taskWithComments.comments
                self.error = nil
                self.isLoading = false
            }

            // Load attachments separately
            await loadAttachments(for: uuid)
        } catch {
            await MainActor.run {
                self.error = error
                self.isLoading = false
            }
        }
    }

    /// Update task
    func updateTask(title: String? = nil,
                    description: String? = nil,
                    status: TaskStatus? = nil,
                    priority: TaskPriority? = nil,
                    dueDate: Date? = nil) async -> Task? {
        guard let taskUUID = task?.uuid else { return nil }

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
            let updatedTask = try await tasksService.updateTask(uuid: taskUUID, request: request)

            await MainActor.run {
                self.task = updatedTask
            }

            return updatedTask
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Add comment to task
    func addComment(text: String, userName: String? = nil) async -> TaskComment? {
        guard let taskUUID = task?.uuid else { return nil }

        do {
            let comment = try await commentsService.addComment(
                taskUUID: taskUUID,
                text: text,
                userName: userName,
                userRole: .client  // TODO: Get from auth context
            )

            await MainActor.run {
                self.comments.insert(comment, at: 0)
            }

            return comment
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Update comment
    func updateComment(_ comment: TaskComment, text: String) async -> TaskComment? {
        guard let taskUUID = task?.uuid else { return nil }

        do {
            let updatedComment = try await commentsService.updateComment(
                taskUUID: taskUUID,
                commentId: comment.id,
                text: text
            )

            await MainActor.run {
                if let index = self.comments.firstIndex(where: { $0.id == comment.id }) {
                    self.comments[index] = updatedComment
                }
            }

            return updatedComment
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Delete comment
    func deleteComment(_ comment: TaskComment) async -> Bool {
        guard let taskUUID = task?.uuid else { return false }

        do {
            try await commentsService.deleteComment(taskUUID: taskUUID, commentId: comment.id)

            await MainActor.run {
                self.comments.removeAll { $0.id == comment.id }
            }

            return true
        } catch {
            await MainActor.run {
                self.error = error
            }
            return false
        }
    }

    /// Upload attachment
    func uploadAttachment(fileURL: URL) async -> TaskAttachment? {
        guard let taskUUID = task?.uuid else { return nil }

        do {
            let attachment = try await attachmentsService.uploadAttachment(
                taskUUID: taskUUID,
                fileURL: fileURL
            )

            await MainActor.run {
                self.attachments.insert(attachment, at: 0)
            }

            return attachment
        } catch {
            await MainActor.run {
                self.error = error
            }
            return nil
        }
    }

    /// Delete attachment
    func deleteAttachment(_ attachment: TaskAttachment) async -> Bool {
        guard let taskUUID = task?.uuid else { return false }

        do {
            try await attachmentsService.deleteAttachment(
                taskUUID: taskUUID,
                attachmentId: attachment.id
            )

            await MainActor.run {
                self.attachments.removeAll { $0.id == attachment.id }
            }

            return true
        } catch {
            await MainActor.run {
                self.error = error
            }
            return false
        }
    }

    /// Clear current error
    func clearError() {
        error = nil
    }

    /// Refresh task data
    func refresh() async {
        guard let uuid = task?.uuid else { return }
        await loadTask(uuid: uuid)
    }

    // MARK: - Private Methods

    private func loadAttachments(for taskUUID: String) async {
        do {
            let attachments = try await attachmentsService.getAttachments(taskUUID: taskUUID)

            await MainActor.run {
                self.attachments = attachments
            }
        } catch {
            // Don't overwrite existing error, just log
            print("Failed to load attachments: \(error)")
        }
    }
}