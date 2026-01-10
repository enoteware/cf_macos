//
//  TaskDetailView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct TaskDetailView: View {
    @ObservedObject var viewModel: TaskDetailViewModel
    @ObservedObject private var dateFormatter = DateFormattingUtility.shared
    let task: Task

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header with Title and Badges - Always visible, stable
                VStack(alignment: .leading, spacing: 10) {
                    Text(task.title)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        statusBadge(task.displayStatus, color: statusColor(task.status))
                        statusBadge(task.displayPriority, color: priorityColor(task.priority))
                    }
                }
                .padding(.bottom, 4)
                .frame(maxWidth: .infinity, alignment: .leading)

                // Details Section
                GroupBox(label: Label("Details", systemImage: "list.bullet.rectangle")) {
                    VStack(alignment: .leading, spacing: 10) {
                        // Description
                        if let description = task.description {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Description")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(description)
                                    .font(.body)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.bottom, 4)
                        }

                        // Client
                        if let clientName = task.client_name ?? task.client_company_name {
                            detailRow(label: "Client", value: clientName, icon: "person.circle")
                        }

                        // Project
                        if let projectName = task.project_name {
                            detailRow(label: "Project", value: projectName, icon: "folder")
                        }
                    }
                    .padding(.vertical, 6)
                }

                // Time & Billing Section
                if task.service_category_name != nil || task.time_spent_hours != nil {
                    GroupBox(label: Label("Time & Billing", systemImage: "clock")) {
                        VStack(alignment: .leading, spacing: 10) {
                            if let serviceName = task.service_category_name {
                                detailRow(label: "Service", value: serviceName, icon: "briefcase")
                            }

                            if let hours = task.time_spent_hours {
                                detailRow(label: "Time Spent", value: String(format: "%.2f hours", hours), icon: "timer")
                            }

                            if let hours = task.time_spent_hours,
                               let rate = task.service_rate_per_hour {
                                let cost = hours * rate
                                detailRow(
                                    label: "Estimated Cost",
                                    value: String(format: "$%.2f", cost),
                                    icon: "dollarsign.circle"
                                )
                            }

                            if task.is_billable == true {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                        .font(.caption)
                                    Text("Billable")
                                        .font(.caption)
                                }
                                .padding(.top, 2)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }

                // Dates Section
                GroupBox(label: Label("Dates", systemImage: "calendar")) {
                    VStack(alignment: .leading, spacing: 10) {
                        detailRow(label: "Created", value: DateFormattingUtility.shared.fullDateTime(from: task.created_date), icon: "calendar.badge.plus")

                        if let taskDate = task.task_date {
                            detailRow(label: "Task Date", value: DateFormattingUtility.shared.friendlyDate(from: taskDate), icon: "calendar")
                        }

                        if let dueDate = task.due_date {
                            detailRow(
                                label: "Due Date",
                                value: DateFormattingUtility.shared.friendlyDate(from: dueDate),
                                icon: "calendar.badge.exclamationmark",
                                valueColor: task.isOverdue ? .red : nil
                            )
                        }

                        if let completedDate = task.completed_date {
                            detailRow(label: "Completed", value: DateFormattingUtility.shared.fullDateTime(from: completedDate), icon: "checkmark.circle")
                        }
                    }
                    .padding(.vertical, 6)
                }

                // Media Section
                if let _ = task.media_url, let filename = task.original_filename {
                    GroupBox(label: Label("Attached Media", systemImage: "paperclip")) {
                        HStack(spacing: 8) {
                            Image(systemName: mediaIcon(for: task.media_type))
                                .foregroundColor(.blue)
                                .font(.body)
                            Text(filename)
                                .font(.body)
                                .lineLimit(1)
                            Spacer()
                        }
                        .padding(.vertical, 6)
                    }
                }

                // Labels Section
                if let labels = task.labels, !labels.isEmpty {
                    GroupBox(label: Label("Labels", systemImage: "tag")) {
                        FlowLayout(spacing: 6) {
                            ForEach(labels) { label in
                                if let labelInfo = label.label {
                                    labelBadge(labelInfo.name, color: labelInfo.color)
                                }
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }

                // Comments Section - Stable height to prevent jumping
                GroupBox(label: Label("Comments (\(viewModel.comments.count))", systemImage: "message")) {
                    if viewModel.isLoading {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.7)
                            Text("Loading comments...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else if viewModel.comments.isEmpty {
                        Text("No comments yet")
                            .foregroundColor(.secondary)
                            .font(.caption)
                            .padding(.vertical, 6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(viewModel.comments) { comment in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(comment.displayAuthor)
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                        Spacer()
                                        Text(DateFormattingUtility.shared.friendlyDate(from: comment.created_at))
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                    Text(comment.displayText)
                                        .font(.body)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(10)
                                .background(Color.secondary.opacity(0.08))
                                .cornerRadius(8)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .navigationTitle("Task Details")
        .animation(.easeInOut(duration: 0.2), value: viewModel.comments.count)
        .animation(.easeInOut(duration: 0.2), value: viewModel.isLoading)
        .onAppear {
            // Only load if we don't already have this task's data
            if viewModel.task?.uuid != task.uuid || viewModel.comments.isEmpty {
                _Concurrency.Task {
                    await viewModel.loadTask(uuid: task.uuid)
                }
            }
        }
    }


    // MARK: - Helper Views

    @ViewBuilder
    private func detailRow(label: String, value: String, icon: String, valueColor: Color? = nil) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .font(.caption)
                .frame(width: 18)
            
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.subheadline)
                    .foregroundColor(valueColor ?? .primary)
            }
        }
    }

    @ViewBuilder
    private func statusBadge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.2))
            .foregroundColor(color)
            .cornerRadius(4)
    }

    @ViewBuilder
    private func labelBadge(_ text: String, color: String) -> some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(hex: color).opacity(0.2))
            .foregroundColor(Color(hex: color))
            .cornerRadius(12)
    }

    private func statusColor(_ status: TaskStatus) -> Color {
        switch status {
        case .not_started, .pending: return .gray
        case .in_progress: return .blue
        case .needing_review, .review: return .orange
        case .completed: return .green
        case .cancelled: return .red
        case .billed: return .purple
        }
    }

    private func priorityColor(_ priority: TaskPriority) -> Color {
        switch priority {
        case .low: return .green
        case .medium: return .yellow
        case .high: return .red
        }
    }

    private func mediaIcon(for mediaType: String?) -> String {
        guard let type = mediaType?.lowercased() else { return "doc" }
        if type.contains("image") { return "photo" }
        if type.contains("video") { return "video" }
        if type.contains("audio") { return "speaker.wave.2" }
        if type.contains("pdf") { return "doc.richtext" }
        return "doc"
    }
}

// MARK: - FlowLayout Helper

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowLayoutHelper.layout(
            proposal: proposal,
            subviews: subviews,
            spacing: spacing
        )
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowLayoutHelper.layout(
            proposal: proposal,
            subviews: subviews,
            spacing: spacing
        )
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }
}

struct FlowLayoutHelper {
    struct Result {
        var size: CGSize
        var positions: [CGPoint]
    }

    static func layout(proposal: ProposedViewSize, subviews: LayoutSubviews, spacing: CGFloat) -> Result {
        let containerWidth = proposal.replacingUnspecifiedDimensions().width
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        var positions: [CGPoint] = []

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if x + size.width > containerWidth && x > 0 {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }

            positions.append(CGPoint(x: x, y: y))
            lineHeight = max(lineHeight, size.height)
            x += size.width + spacing
        }

        return Result(
            size: CGSize(width: containerWidth, height: y + lineHeight),
            positions: positions
        )
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (r, g, b) = ((int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (r, g, b) = (int >> 16, int >> 8 & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (128, 128, 128)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: 1)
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
