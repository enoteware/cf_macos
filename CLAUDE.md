# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

ClientFlow is a native macOS application (Swift + SwiftUI) that provides a desktop client for the Agent API task and project management system. The app features both menu bar and full window modes with offline caching and desktop notifications.

**API Endpoint**: `https://app.noteware.dev/api/agent`

## Build & Run

### Xcode Project
- **Location**: `ClientFlow/ClientFlow.xcodeproj`
- **Minimum Deployment**: macOS 13.0 (Ventura)
- **Framework**: SwiftUI with AppKit integration for menu bar

### Development Commands

```bash
# Open in Xcode
open ClientFlow/ClientFlow.xcodeproj

# Build from command line
xcodebuild -project ClientFlow/ClientFlow.xcodeproj -scheme ClientFlow -configuration Debug

# Build and run
xcodebuild -project ClientFlow/ClientFlow.xcodeproj -scheme ClientFlow -configuration Debug build && open ClientFlow/build/Debug/ClientFlow.app

# Monitor logs in real-time
./monitor_logs.sh
```

### Log Files
- Logs are written to: `~/Library/Application Support/com.clientflow.ClientFlow/Logs/`
- Each run creates a timestamped log file: `app-[ISO8601-timestamp].log`
- Use `Logger.shared` for all logging (automatically writes to both console and file)
- Log monitoring script available at project root: `./monitor_logs.sh`

## Architecture

### Project Structure
```
ClientFlow/ClientFlow/
├── App/                    # App lifecycle (ClientFlowApp.swift, AppDelegate.swift)
├── Models/                 # Data models mirroring API contracts (Task, Project, TaskList, etc.)
├── Services/               # API client, authentication, logging, diagnostics
├── ViewModels/             # ObservableObject state managers (shared across menu bar & window)
├── Views/                  # SwiftUI views organized by feature
│   ├── MenuBar/           # NSStatusItem + NSPopover for menu bar
│   ├── MainWindow/        # NavigationSplitView three-column layout
│   ├── Settings/          # Settings configuration
│   └── Onboarding/        # First-run setup
└── Utilities/             # Helper utilities (AnyCodable, Extensions, etc.)
```

### Key Architectural Patterns

**Authentication**
- API key stored in macOS Keychain (service: `com.clientflow.api`)
- Managed by `AuthManager.shared` singleton
- **Authentication simplified**: Only `x-agent-key` header required (no `x-user-id`)
- Development keys auto-configured in DEBUG builds (see `AuthManager.setupDevelopmentKeysIfNeeded()`)
- Current production key: `8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925`

**State Management**
- Single source of truth: ViewModels are `ObservableObject` shared across menu bar and main window
- Avoid duplicate network calls by feeding both UIs from the same publishers/state
- Use `@MainActor` for UI-bound ViewModels
- Task model shadows Swift's concurrency `Task` type - use `_Concurrency.Task { }` for async closures

**API Client**
- `APIClient` manages all HTTP requests with generic `request<T: Decodable>()` method
- Required headers: `x-agent-key`, `x-request-id` (UUID), `x-idempotency-key` (for writes)
- DNS resolution test on initialization (DEBUG builds) for network diagnostics
- Detailed URLError logging with troubleshooting hints

**Logging System**
- Use `Logger.shared.log()`, `.info()`, `.warning()`, `.error()`, or `.debug()`
- All logs written to both console and file automatically
- Categories help filter logs: `Logger.shared.info("message", category: "APIClient")`
- File location available via `Logger.shared.getCurrentLogFileURL()`

**App Sandbox & Network Entitlements**
- Entitlements file: `ClientFlow/ClientFlow/ClientFlow.entitlements`
- Required entitlements:
  - `com.apple.security.app-sandbox = true`
  - `com.apple.security.network.client = true`
- Verify in Xcode: Target → Signing & Capabilities → App Sandbox → "Outgoing Connections (Client)" checked
- Build Settings → Code Signing Entitlements → Should point to `ClientFlow/ClientFlow.entitlements`

## API Integration

### Web App Reference (Git Submodule)
- **Location**: `webapp/` (git submodule → https://github.com/enoteware/invoi)
- **Purpose**: Reference for API contracts and TypeScript types
- **Workflow**: Inspect only - make web app changes in the actual web app repo, not from here
- **Pinned commit**: Submodule locks to a specific SHA (not auto-updating)
- **Update to latest**: `git submodule update --remote webapp && git add webapp && git commit -m "Update webapp"`
- **Clone with submodule**: `git clone --recurse-submodules <repo-url>`
- **Context indexing**: Excluded via `.claudeignore` to reduce token usage

### API Contracts
- **Source of truth**: `docs/API_CONTRACTS.md` (extracted from web app repo)
- **Web app paths**:
  - API routes: `webapp/invoices-nextjs/app/api/agent/*`
  - TypeScript types: `webapp/invoices-nextjs/lib/types/task.ts`
  - API docs: `webapp/invoices-nextjs/docs/AGENT_API_*.md`

### Data Models
All Swift models in `Models/` mirror TypeScript types from `webapp/invoices-nextjs/lib/types/task.ts`:
- `Task` (uses UUID for external API, numeric ID internally)
- `Project`, `TaskList`, `TaskComment`, `TaskAttachment`
- Enums: `TaskStatus`, `TaskPriority`, `TaskSource`, `ProjectStatus`
- All use `Codable` for JSON serialization
- Optional fields match API nullability
- Dates are ISO strings - use `DateFormatter` for parsing

### API Headers
```swift
// Required on all requests
"x-agent-key": String  // API key from Keychain
"x-request-id": String // UUID for request tracking
"x-idempotency-key": String // UUID for write operations (POST/PATCH)
```

### Common Endpoints
- `GET /health` - Health check (no auth required for basic check)
- `GET /projects` - List all projects
- `GET /tasks?project_id={id}` - Get tasks filtered by project
- `POST /tasks` - Create task
- `PATCH /tasks/{uuid}` - Update task
- See `docs/API_CONTRACTS.md` for complete API reference

### Error Handling
- API errors return: `{ "error": "message" }`
- Common HTTP codes: 400 (bad request), 401 (unauthorized), 404 (not found), 429 (rate limited)
- `APIError` enum provides user-friendly messages and recovery suggestions

## Critical Development Notes

### Swift Concurrency & Type Shadowing
**Problem**: The local `Task` model struct shadows Swift's concurrency `Task` type.

**Solution**: Always use `_Concurrency.Task { }` for async closures:
```swift
// ❌ Wrong - this tries to decode Task model
Task { await loadData() }

// ✅ Correct - explicitly references Swift concurrency Task
_Concurrency.Task { await loadData() }
```

This affects all files using `Task { }` closures. Already fixed in:
- `APIClient.swift:41`
- `SettingsView.swift:82,102`
- `MenuBarPopover.swift:98,107,127,156,163,199`
- `ContentView.swift:57`
- `ProjectListView.swift:37`
- `TaskDetailView.swift:92`

### Dual-Agent Collaboration System
This project uses a unique dual-agent workflow:

**Agent C (Cursor)**: Code editing, file management, API integration
**Agent X (Xcode)**: Compilation, debugging, UI testing, build configuration

**Collaboration Protocol**:
- Communication file: `ClientFlow/ClientFlow/agent-agent.md`
- When user says "sync": Read `agent-agent.md`, check for updates, take action, update doc
- Use message format specified in `agent-agent.md`
- Rule file: `.cursor/rules/agent-comms.mdc`

### Network Troubleshooting
If seeing "server hostname not found" errors:
1. Check entitlements are properly linked in Xcode (see App Sandbox section above)
2. Review `Services/TROUBLESHOOTING.md` for diagnostic steps
3. Check DNS resolution logs: `[APIClient] ✅ DNS Resolution:`
4. Verify `[Entitlements]` logs show network client enabled

## Important Documentation

**Before implementing features**:
1. Check `prd.md` - complete development plan and implementation phases
2. Check `docs/API_CONTRACTS.md` - API contracts and data models
3. Reference `ClientFlow/ClientFlow/agent-agent.md` - agent collaboration log with known issues

**Key docs**:
- `README.md` - Setup and overview
- `prd.md` - Full product requirements and UI component reference
- `docs/API_CONTRACTS.md` - API contracts extracted from web app
- `BACKEND_AUTH_SIMPLIFICATION.md` - Authentication header changes (x-user-id removed)
- `Services/TROUBLESHOOTING.md` - Network and API troubleshooting
- `Services/LOGGING_GUIDE.md` - Logging system usage
- `Services/NETWORK_TROUBLESHOOTING.md` - Network diagnostics guide

## Testing

### Test Connection
Settings UI includes "Test Connection" button that validates:
- API key retrieval from Keychain
- Network connectivity to API
- Authentication headers
- API health endpoint response

### Development Keys
DEBUG builds auto-configure development API key if none exists:
- Key: `8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925`
- See `AuthManager.setupDevelopmentKeysIfNeeded()`

## Native Components Only

This project uses **only** SwiftUI and AppKit components:
- No third-party UI libraries
- Follow macOS Human Interface Guidelines
- Use SF Symbols for all icons
- System colors and typography only

**Key Components**:
- `NavigationSplitView` (macOS 13+) for three-column layout
- `NSStatusItem` + `NSPopover` for menu bar
- Native `List`, `Form`, `TextField`, `Picker`, `Button`
- See `prd.md` for complete UI component reference and patterns

## Database Integration

**Important**: The macOS app does NOT connect directly to Neon database. It connects to the backend API (`app.noteware.dev/api/agent`), which then connects to Neon.

Neon CLI is available for development/admin tasks only:
- Credentials: `~/.config/neonctl/credentials.json`
- See `.neon-setup.md` for Neon CLI commands

## Swift Expert Guidelines

This project follows Swift best practices defined in `.cursor/skills/swift-expert.md`:
- Protocol-oriented design
- Value types (struct/enum) over reference types (class)
- Async/await concurrency over callbacks
- Sendable compliance for thread-safe data sharing
- Property wrappers for cross-cutting concerns
- Actor-based isolation where appropriate
- Memory management awareness (ARC, weak/unowned references)

**Prohibited**:
- Force unwrapping without justification
- Retain cycles (use `[weak self]` in closures)
- Ignoring actor isolation warnings
- Hardcoded platform-specific constants

## Distribution Notes

- Developer ID signing required
- Notarization required for macOS distribution
- Semantic versioning
- See `prd.md` Phase 8 for distribution details
