# Logging System Guide

## Overview

The app now has a comprehensive logging system that writes to both the console and persistent log files. This makes it much easier to debug issues, especially those that are difficult to reproduce.

## Features

- ✅ Logs to both console and file simultaneously
- ✅ Automatic log file creation with timestamps
- ✅ Four log levels: DEBUG, INFO, WARNING, ERROR
- ✅ Categorized logging (APIClient, Auth, etc.)
- ✅ Thread-safe logging with async file writing
- ✅ Built-in log viewer UI
- ✅ Share/export log files
- ✅ Automatic cleanup of old logs

## Log File Location

Logs are stored in:
```
~/Library/Application Support/[YourAppName]/Logs/
```

Each log file is named with a timestamp:
```
app-2025-01-09T10:30:45Z.log
```

## Using the Logger

### In Code

```swift
// Get the shared logger instance
let logger = Logger.shared

// Log at different levels
logger.debug("Detailed debugging info", category: "MyFeature")
logger.info("General information", category: "MyFeature")
logger.warning("Warning message", category: "MyFeature")
logger.error("Error occurred", category: "MyFeature")
```

### In the UI

Add the `LogViewerView` to your app:

```swift
// In a navigation link or sheet
NavigationLink("View Logs") {
    LogViewerView()
}

// Or in a sheet
.sheet(isPresented: $showLogs) {
    LogViewerView()
}
```

### Getting Log Files

**Option 1: From the UI**
1. Open the Log Viewer
2. Tap "Share" button
3. Save or send the log file

**Option 2: Programmatically**
```swift
// Get current log file URL
let logURL = Logger.shared.getCurrentLogFileURL()

// Get log contents as string
if let contents = Logger.shared.getLogContents() {
    print(contents)
}

// Get all log files (sorted by date, newest first)
let allLogs = Logger.shared.getAllLogFiles()
```

## APIClient Integration

The `APIClient` now automatically logs:
- Request details (method, endpoint)
- Network errors with detailed diagnostics
- HTTP response codes
- Response data (truncated for large responses)
- Decoding errors with context

All APIClient logs use the category "APIClient" for easy filtering.

## Log Format

Each log entry includes:
```
[2025-01-09 10:30:45.123] [ℹ️ INFO] [APIClient] Making GET request to: /projects
```

Format breakdown:
- Timestamp with milliseconds
- Log level with emoji
- Category
- Message

## Viewing Logs in Xcode

You can view logs in Xcode's console or from the files:

1. **Console Output**: All logs appear in Xcode's console as they occur

2. **Log Files**: 
   - Run the app
   - Get the log file path from the first log entry
   - Open in any text editor

## Best Practices

1. **Use appropriate log levels**:
   - `debug`: Detailed info for debugging (only in development)
   - `info`: General informational messages
   - `warning`: Potentially problematic situations
   - `error`: Error conditions

2. **Add meaningful categories**:
   ```swift
   logger.info("User logged in", category: "Authentication")
   logger.error("Failed to save", category: "DataStore")
   ```

3. **Include context in messages**:
   ```swift
   logger.error("Failed to decode response: \(error)", category: "APIClient")
   ```

4. **Clean up old logs periodically**:
   ```swift
   // Keep only the 5 most recent log files
   Logger.shared.clearOldLogs(keepRecent: 5)
   ```

## Debugging Network Issues

When debugging network issues, look for these log entries:

1. **DNS Resolution** (DEBUG builds only):
   ```
   ✅ DNS Resolution: app.noteware.dev resolved to 2 address(es)
   ```

2. **Request Start**:
   ```
   Making GET request to: /projects
   ```

3. **Network Errors**:
   ```
   ❌ Cannot find host - DNS resolution failed
   ❌ DNS lookup failed - check network/DNS settings
   ⏱ Request timed out
   ```

4. **Response Status**:
   ```
   Response status: 200
   ```

## Sharing Logs for Support

When reporting issues:

1. Open the Log Viewer in the app
2. Tap "Share" 
3. Save the log file
4. Attach to your bug report or support email

The log file contains all the diagnostic information needed to debug the issue.

## Privacy Considerations

**Important**: Log files may contain sensitive information like:
- API endpoints
- User IDs (but not passwords or API keys)
- Request/response data

When sharing logs:
- Review them first if dealing with sensitive data
- Only share with trusted parties
- Consider redacting sensitive information if needed

## Performance

The logging system is designed to have minimal performance impact:
- Console logging is synchronous
- File writing is asynchronous (happens on a background queue)
- Old logs are automatically cleaned up to prevent disk space issues
