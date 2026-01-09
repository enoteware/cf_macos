//
//  ProjectListView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

struct ProjectListView: View {
    @ObservedObject var viewModel: ProjectListViewModel
    @Binding var selectedProject: Project?

    var body: some View {
        List(viewModel.projects, selection: $selectedProject) { project in
            HStack {
                Image(systemName: "folder")
                Text(project.displayName)
                Spacer()
                if project.isActive {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.vertical, 4)
        }
        .listStyle(.sidebar)
        .navigationTitle("Projects")
        .toolbar {
            ToolbarItem {
                Button {
                    // TODO: Create new project
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    ProjectListView(
        viewModel: ProjectListViewModel(),
        selectedProject: .constant(nil)
    )
}