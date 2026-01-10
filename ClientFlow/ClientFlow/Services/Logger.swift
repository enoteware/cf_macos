//
//  Logger.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// Centralized logging system that writes to both console and file
class Logger {
    static let shared = Logger()
    
    private let logFileURL: URL
    private let queue = DispatchQueue(label: "com.clientflow.logger", qos: .utility)
    private let dateFormatter: DateFormatter
    
    private init() {
        // Create logs directory in app support
        // Note: applicationSupportDirectory already includes the bundle identifier on macOS
        let fileManager = FileManager.default
        let appSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let logsDirectory = appSupportURL.appendingPathComponent("Logs", isDirectory: true)
        
        // Create logs directory if needed
        try? fileManager.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
        
        // Create log file with timestamp
        let timestamp = ISO8601DateFormatter().string(from: Date())
        self.logFileURL = logsDirectory.appendingPathComponent("app-\(timestamp).log")
        
        // Setup date formatter for log entries
        self.dateFormatter = DateFormatter()
        self.dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        
        // Write initial log entry
        log("📝 Log file created at: \(logFileURL.path)", category: "Logger")
        log("📱 App version: \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown")", category: "Logger")
        log("💻 Device: \(Self.deviceInfo())", category: "Logger")
    }
    
    /// Log a message to both console and file
    func log(_ message: String, category: String = "App", level: LogLevel = .info) {
        let timestamp = dateFormatter.string(from: Date())
        let logEntry = "[\(timestamp)] [\(level.emoji) \(level.rawValue)] [\(category)] \(message)"
        
        // Print to console
        print(logEntry)
        
        // Write to file asynchronously
        queue.async { [weak self] in
            guard let self = self else { return }
            
            if let data = (logEntry + "\n").data(using: .utf8) {
                if FileManager.default.fileExists(atPath: self.logFileURL.path) {
                    // Append to existing file
                    if let fileHandle = try? FileHandle(forWritingTo: self.logFileURL) {
                        fileHandle.seekToEndOfFile()
                        fileHandle.write(data)
                        try? fileHandle.close()
                    }
                } else {
                    // Create new file
                    try? data.write(to: self.logFileURL)
                }
            }
        }
    }
    
    /// Get the current log file URL
    func getCurrentLogFileURL() -> URL {
        return logFileURL
    }
    
    /// Get the contents of the current log file
    func getLogContents() -> String? {
        return try? String(contentsOf: logFileURL, encoding: .utf8)
    }
    
    /// Get all log files
    func getAllLogFiles() -> [URL] {
        let fileManager = FileManager.default
        let logsDirectory = logFileURL.deletingLastPathComponent()
        
        guard let files = try? fileManager.contentsOfDirectory(
            at: logsDirectory,
            includingPropertiesForKeys: [.creationDateKey],
            options: .skipsHiddenFiles
        ) else {
            return []
        }
        
        return files.filter { $0.pathExtension == "log" }
            .sorted { (url1, url2) -> Bool in
                let date1 = (try? url1.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantPast
                let date2 = (try? url2.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantPast
                return date1 > date2
            }
    }
    
    /// Clear old log files (keep only the most recent N files)
    func clearOldLogs(keepRecent: Int = 5) {
        let allLogs = getAllLogFiles()
        let logsToDelete = allLogs.dropFirst(keepRecent)
        
        for logURL in logsToDelete {
            try? FileManager.default.removeItem(at: logURL)
            log("🗑️ Deleted old log file: \(logURL.lastPathComponent)", category: "Logger")
        }
    }
    
    private static func deviceInfo() -> String {
        #if os(macOS)
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        var model = [CChar](repeating: 0, count: size)
        sysctlbyname("hw.model", &model, &size, nil, 0)
        return String(cString: model)
        #else
        return "\(UIDevice.current.model) - iOS \(UIDevice.current.systemVersion)"
        #endif
    }
}

/// Log levels
enum LogLevel: String {
    case debug = "DEBUG"
    case info = "INFO"
    case warning = "WARNING"
    case error = "ERROR"
    
    var emoji: String {
        switch self {
        case .debug: return "🔍"
        case .info: return "ℹ️"
        case .warning: return "⚠️"
        case .error: return "❌"
        }
    }
}

/// Convenience functions for logging
extension Logger {
    func debug(_ message: String, category: String = "App") {
        log(message, category: category, level: .debug)
    }
    
    func info(_ message: String, category: String = "App") {
        log(message, category: category, level: .info)
    }
    
    func warning(_ message: String, category: String = "App") {
        log(message, category: category, level: .warning)
    }
    
    func error(_ message: String, category: String = "App") {
        log(message, category: category, level: .error)
    }
}
