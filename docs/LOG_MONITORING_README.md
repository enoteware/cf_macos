# ClientFlow Log Monitoring

This guide explains how to wire the ClientFlow app's logging system to provide real-time visibility into runtime errors, network issues, and debugging information.

## 🔍 Overview

ClientFlow has a comprehensive logging system that writes to both console and persistent files. This monitoring setup allows you to see logs in real-time during development and debugging.

## 📁 Log System Architecture

- **Console Output**: Real-time logs in Xcode's debug console
- **File Storage**: Persistent logs in `~/Library/Application Support/ClientFlow/Logs/`
- **Log Levels**: DEBUG, INFO, WARNING, ERROR with emoji indicators
- **Categories**: Organized by component (APIClient, AuthManager, etc.)
- **Built-in Viewer**: LogViewerView accessible from Settings → Diagnostics

## 🛠️ Monitoring Options

### Option 1: Real-time Log Monitoring (Recommended)

Use the provided monitoring script to stream logs in real-time:

```bash
# From the ClientFlow directory
./monitor_logs.sh

# Or specify commands
./monitor_logs.sh monitor    # Start monitoring (default)
./monitor_logs.sh current    # Show current logs
./monitor_logs.sh info       # Show log directory info
./monitor_logs.sh help       # Show all options
```

**What you'll see:**
```
📄 Monitoring log file: /Users/.../app-2025-01-09T16:30:45Z.log
═══════════════════════════════════════════════════════════════

[2025-01-09 16:30:45.123] [ℹ️ INFO] [Logger] 📝 Log file created at: ...
[2025-01-09 16:30:45.124] [ℹ️ INFO] [Logger] 📱 App version: 1.0.0
[2025-01-09 16:30:45.125] [ℹ️ INFO] [Logger] 💻 Device: MacBookPro18,2
[2025-01-09 16:30:46.001] [ℹ️ INFO] [AuthManager] Set development API keys for testing
```

### Option 2: Xcode Console Monitoring

1. **Open Xcode Console**:
   - View → Debug Area → Show Debug Area (⌘+Shift+Y)
   - Make sure the Console tab is selected

2. **Run the App**:
   - Build and run ClientFlow in Xcode
   - All logs will appear in the console in real-time

3. **Filter Logs** (Optional):
   - Use the search bar to filter by category: `APIClient`, `AuthManager`, etc.
   - Filter by log level: `ERROR`, `WARNING`, etc.

### Option 3: In-App Log Viewer

Access logs directly within the ClientFlow app:

1. **Open Settings**: Click the gear icon or Cmd+, (⌘,)
2. **Go to Diagnostics**: Scroll to the bottom
3. **Click "View Logs"**: Opens the LogViewerView
4. **Actions Available**:
   - **Refresh**: Reload current logs
   - **Share**: Export log files (opens Finder with log location)
   - **Clear**: Remove old log files (keeps most recent)

## 📊 Log Categories & What They Show

| Category | What It Logs |
|----------|-------------|
| **Logger** | System startup, file operations, cleanup |
| **APIClient** | Network requests, responses, errors, DNS resolution |
| **AuthManager** | Authentication, Keychain operations, API key validation |
| **App** | General application events |
| **NetworkDiagnostics** | Connectivity tests, DNS lookups, SSL validation |

## 🚨 Key Error Patterns to Watch For

### Network Issues
```
❌ DNS Resolution: FAILED for app.noteware.dev
❌ Cannot find host - DNS resolution failed
⏱ Request timed out
❌ Network connection lost
```

### Authentication Issues
```
❌ Unauthorized - check API key and User ID
❌ Keychain operation failed
⚠️ These are test keys - register them in your backend to use
```

### API Errors
```
Response status: 401 (Unauthorized)
Response status: 429 (Rate limited)
❌ Decoding error: keyNotFound
```

## 🔧 Advanced Monitoring

### Monitor Specific Log Types

```bash
# Monitor only errors
tail -f "$(./monitor_logs.sh info | grep "Current log file" | cut -d: -f2- | xargs)" | grep "ERROR"

# Monitor API requests
tail -f "$(./monitor_logs.sh info | grep "Current log file" | cut -d: -f2- | xargs)" | grep "APIClient"
```

### Automated Log Analysis

```bash
# Count errors in current session
./monitor_logs.sh current | grep "ERROR" | wc -l

# Find recent network issues
./monitor_logs.sh current | grep -E "(DNS|network|timeout)" | tail -10
```

### Log File Management

```bash
# View all log files
ls -la ~/Library/Application\ Support/ClientFlow/Logs/

# Check log file sizes
du -sh ~/Library/Application\ Support/ClientFlow/Logs/*.log

# Archive old logs
tar -czf logs_backup_$(date +%Y%m%d).tar.gz ~/Library/Application\ Support/ClientFlow/Logs/
```

## 🎯 Debugging Workflow

1. **Start Monitoring**: Run `./monitor_logs.sh` in a terminal
2. **Reproduce Issue**: Perform the action that's causing problems
3. **Check Logs**: Look for error patterns in the monitoring output
4. **Gather Context**: Note timestamps, error codes, and related log entries
5. **Share Logs**: Use the in-app "Share" button to export logs for analysis

## 🔒 Privacy & Security

- **No Sensitive Data**: Logs don't contain passwords, API keys, or personal data
- **Local Only**: Logs are stored locally and never transmitted
- **Cleanup**: Old logs are automatically cleaned up (keeps 5 most recent by default)

## 📱 Runtime Error Visibility

The monitoring system provides visibility into:

- **App Startup**: Initialization, configuration loading, service setup
- **Network Issues**: DNS resolution, SSL errors, connection timeouts
- **API Failures**: Authentication errors, malformed responses, rate limits
- **Data Issues**: Decoding errors, validation failures, storage problems
- **User Actions**: Form submissions, navigation, error recovery attempts

## 🚀 Quick Start

```bash
# Navigate to ClientFlow directory
cd ClientFlow

# Start monitoring (leave this running in a terminal)
./monitor_logs.sh

# In another terminal, run the app
open ClientFlow.xcodeproj  # or use Xcode GUI

# Watch logs flow in real-time as you use the app!
```

This monitoring setup ensures you have complete visibility into the ClientFlow app's runtime behavior, making debugging and development much more efficient.