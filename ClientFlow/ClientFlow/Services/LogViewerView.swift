//
//  LogViewerView.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import SwiftUI

/// View for displaying and sharing app logs
struct LogViewerView: View {
    @State private var logContent: String = "Loading logs..."
    @State private var isRefreshing = false
    @State private var showShareSheet = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with actions
            HStack {
                Text("App Logs")
                    .font(.headline)
                
                Spacer()
                
                Button(action: refresh) {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(isRefreshing)
                
                Button(action: { showShareSheet = true }) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                
                Button(action: clearLogs) {
                    Label("Clear", systemImage: "trash")
                }
            }
            .padding()
            
            Divider()
            
            // Log content
            ScrollView {
                Text(logContent)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
        }
        .onAppear {
            loadLogs()
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [Logger.shared.getCurrentLogFileURL()])
        }
    }
    
    private func loadLogs() {
        if let content = Logger.shared.getLogContents() {
            logContent = content
        } else {
            logContent = "No logs available"
        }
    }
    
    private func refresh() {
        isRefreshing = true
        loadLogs()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isRefreshing = false
        }
    }
    
    private func clearLogs() {
        Logger.shared.clearOldLogs(keepRecent: 1)
        loadLogs()
    }
}

// MARK: - Share Sheet

#if os(iOS)
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#elseif os(macOS)
struct ShareSheet: View {
    let items: [Any]
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Log File Location")
                .font(.headline)
            
            if let url = items.first as? URL {
                Text(url.path)
                    .font(.caption)
                    .textSelection(.enabled)
                    .padding()
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(8)
                
                Button("Open in Finder") {
                    NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: url.deletingLastPathComponent().path)
                }
                .buttonStyle(.borderedProminent)
                
                Button("Copy Path") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(url.path, forType: .string)
                }
            }
        }
        .padding(40)
        .frame(minWidth: 400)
    }
}
#endif

#Preview {
    LogViewerView()
}
