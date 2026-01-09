# ClientFlow macOS App Development Plan

## Overview

Create a native macOS application using Swift + SwiftUI that provides full access to the Tasks and Projects API. The app will support both menu bar and full window modes, with desktop notifications and offline caching.

**Source of truth:** The Agent API contracts live in the invoi web app repo (read-only reference). Inspect `invoices-nextjs/app/api/agent/*`, `invoices-nextjs/lib/types/*`, and `docs/AGENT_API_*` before implementing services or models.

**Platform target:** macOS 13+ default. Gate any macOS 12 fallbacks explicitly in code and documentation.

**Repo usage:** ClientFlow code stays in this repo. The invoi web app repo is reference-only (remote `webapp`); do not modify it from here. Copy contract snippets locally as docs if needed.

**Shared state:** Menu bar and main window must share a single store/view model layer to avoid duplicate fetches and divergence.

## UI Design Principles

**Native Components Only:**

- Use **only** SwiftUI and AppKit components provided by Apple
- No third-party UI libraries or frameworks
- Follow macOS Human Interface Guidelines
- Use SF Symbols for all icons
- Leverage system colors and typography
- Native drag-and-drop, menus, toolbars, and dialogs

**Key Native Components:**

- SwiftUI: `List`, `Form`, `TextField`, `Picker`, `Button`, `NavigationSplitView`, `Table`
- AppKit: `NSStatusItem`, `NSPopover` (for menu bar)
- System: SF Symbols, system colors, native fonts

## Architecture

```
ClientFlow/
├── ClientFlow/                    # Main app target
│   ├── App/
│   │   ├── ClientFlowApp.swift    # App entry point
│   │   └── AppDelegate.swift      # App lifecycle & menu bar
│   ├── Models/                    # Data models matching API
│   │   ├── Task.swift
│   │   ├── Project.swift
│   │   ├── TaskList.swift
│   │   ├── TaskComment.swift
│   │   └── TaskAttachment.swift
│   ├── Services/
│   │   ├── APIClient.swift         # HTTP client for Agent API
│   │   ├── AuthManager.swift       # API key & user ID management
│   │   ├── CacheManager.swift      # CoreData for offline storage
│   │   └── NotificationManager.swift # Desktop notifications
│   ├── ViewModels/
│   │   ├── TaskListViewModel.swift
│   │   ├── ProjectListViewModel.swift
│   │   ├── TaskDetailViewModel.swift
│   │   └── ProjectDetailViewModel.swift
│   ├── Views/
│   │   ├── MenuBar/
│   │   │   ├── MenuBarView.swift
│   │   │   └── MenuBarPopover.swift
│   │   ├── MainWindow/
│   │   │   ├── ContentView.swift
│   │   │   ├── ProjectListView.swift
│   │   │   ├── TaskListView.swift
│   │   │   ├── TaskDetailView.swift
│   │   │   └── ProjectDetailView.swift
│   │   └── Settings/
│   │       └── SettingsView.swift
│   └── Utilities/
│       ├── Extensions/
│       └── Constants.swift
└── ClientFlow.xcodeproj
```

## UI Structure & Layout

### Main Window Layout (NavigationSplitView - macOS 13+)

```
┌─────────────────────────────────────────────────────────────┐
│ File  Edit  View  Window  Help                    [Search]   │ Toolbar
├──────────┬──────────────────────────┬──────────────────────┤
│          │                          │                       │
│ Projects │        Tasks             │     Task Detail      │
│          │                          │                       │
│ ┌──────┐ │  ┌────┐  ┌────┐  ┌────┐ │  Title: Task Name    │
│ │ Proj │ │  │ To  │  │ In  │  │ Co │ │  Status: [Picker]   │
│ │  1   │ │  │ Do  │  │ Pr  │  │ mp │ │  Priority: [Picker] │
│ └──────┘ │  └────┘  └────┘  └────┘ │  Description:        │
│          │                          │  [TextEditor]        │
│ ┌──────┐ │  (Kanban Board)          │  Comments:           │
│ │ Proj │ │                          │  [List]             │
│ │  2   │ │                          │  Attachments:       │
│ └──────┘ │                          │  [List]             │
│          │                          │                       │
│ [Create] │                          │  [Save] [Cancel]     │
│          │                          │                       │
└──────────┴──────────────────────────┴──────────────────────┘
  Sidebar      Content View            Detail View
  (List)       (Kanban/Table)          (Form)
```

### Menu Bar Popover Layout

```
┌─────────────────────────┐
│  ClientFlow             │
├─────────────────────────┤
│  [Search Tasks...]      │ TextField
├─────────────────────────┤
│  Project: [All ▼]       │ Picker
├─────────────────────────┤
│  • Task 1               │ List
│  • Task 2               │   with
│  • Task 3               │   ForEach
├─────────────────────────┤
│  [New Task]             │ Button
│  [Open Window]          │ Button
│  [Settings]             │ Button
└─────────────────────────┘
```

### Task Detail Form Structure

```
┌─────────────────────────────────────┐
│ Task Detail                         │
├─────────────────────────────────────┤
│ Title: [TextField]                  │
│ Description: [TextEditor]           │
│ Status: [Picker - Segmented]        │
│ Priority: [Picker - Menu]           │
│ Due Date: [DatePicker]              │
│ Billable: [Toggle]                  │
├─────────────────────────────────────┤
│ Comments                            │
│ ┌─────────────────────────────────┐ │
│ │ [TextEditor]                    │ │
│ │ [Post Comment]                  │ │
│ └─────────────────────────────────┘ │
│ • Comment 1 (2 hours ago)           │
│ • Comment 2 (1 day ago)             │
├─────────────────────────────────────┤
│ Attachments                         │
│ • file.pdf [Download] [Delete]      │
│ [Upload File]                       │
└─────────────────────────────────────┘
```

## Implementation Steps

### Phase 1: Project Setup & Core Infrastructure

1. **Create Xcode Project**
  - New macOS App project with SwiftUI
  - Minimum deployment: macOS 13.0 (Ventura)
  - Enable App Sandbox with network access
  - Add menu bar capability
2. **API Client Layer** (`Services/APIClient.swift`)
  - Base URL: `https://app.noteware.dev/api/agent`
  - Headers: `x-agent-key`, `x-user-id`, `x-request-id`, `x-idempotency-key`
  - Generic request method with error handling
  - Support for GET, POST, PATCH, DELETE
  - JSON encoding/decoding with Codable
  - Contract check: mirror request/response bodies from `invoices-nextjs/lib/types/task.ts` and related agent endpoints; include error shape handling
3. **Data Models** (`Models/`)
  - Mirror TypeScript interfaces from `invoices-nextjs/lib/types/task.ts`
  - Use Codable for JSON serialization
  - Include all fields: Task, Project, TaskList, TaskComment, TaskAttachment
  - Enums for status, priority, TaskSource
  - Keep in sync with web app types; add a short local reference doc if needed
4. **Authentication Manager** (`Services/AuthManager.swift`)
  - Store API key and user ID in Keychain
  - Settings UI for configuration
  - Validation on app launch
  - Add “Test Connection” action to validate credentials on launch/settings save

### Phase 2: Core API Integration

1. **Projects API** (`Services/ProjectsService.swift`)
  - `GET /projects/summary` - Get projects with task counts
  - `GET /projects` - List all projects
  - `GET /projects/{id}` - Get project details
  - `POST /projects` - Create project
  - `PATCH /projects/{id}` - Update project
  - `DELETE /projects/{id}` - Delete project
  - `GET /projects/{id}/lists` - Get project lists
  - `POST /projects/{id}/lists` - Create list
  - `GET /projects/{id}/tasks` - Get project tasks
  - Contract note: ensure header injection, pagination/filter parity, and error decoding match web app
2. **Tasks API** (`Services/TasksService.swift`)
  - `GET /tasks` - List tasks (with filters)
  - `GET /tasks/{uuid}` - Get task with comments
  - `POST /tasks` - Create task
  - `PATCH /tasks/{uuid}` - Update task
  - `DELETE /tasks/{uuid}` - Delete task
  - `POST /tasks/{uuid}/move` - Move task (status/list/position)
  - Contract note: align payload with web app move semantics (list/status/position fields)
3. **Task Comments API** (`Services/TaskCommentsService.swift`)
  - `GET /tasks/{uuid}/comments` - Get comments
  - `POST /tasks/{uuid}/comments` - Add comment
  - `PATCH /tasks/{uuid}/comments/{id}` - Update comment
  - `DELETE /tasks/{uuid}/comments/{id}` - Delete comment
4. **Task Attachments API** (`Services/TaskAttachmentsService.swift`)
  - `GET /tasks/{uuid}/attachments` - List attachments
  - `POST /tasks/{uuid}/attachments` - Upload attachment
  - `DELETE /tasks/{uuid}/attachments/{id}` - Delete attachment
  - Contract note: multipart/form-data for upload; confirm limits

### Phase 3: UI - Menu Bar Interface (Native Apple Components Only)

1. **Menu Bar App** (`Views/MenuBar/`)

**AppKit Components:**

- `NSStatusItem` - Menu bar status item
- `NSStatusBarButton` - Custom button with icon
- `NSPopover` - Popover container (macOS 10.7+)
- `NSImage` - App icon (22x22pt for menu bar)

**SwiftUI Components (inside NSPopover):**

- `VStack` - Vertical layout
- `List` - Task list with `.sidebar` style
- `TextField` - Search bar with `.searchField` style
- `Button` - Action buttons
- `Picker` - Project selector (`.menu` style)
- `Text` - Labels and content
- `Divider` - Separators

**Features:**

- Quick task list (recent/pending) using `List` with `ForEach`
- Project selector using `Picker` with menu style
- Create task button using native `Button`
- Settings link using `Button` with `.link` style
- Click to open full window
- Badge count using `Text` overlay on status item

1. **Menu Bar Popover** (`MenuBarPopover.swift`)

**SwiftUI Components:**

```
- `List` - Compact task list (`.sidebar` style, `.compact` size)
- `TextField` - Search with `.searchField` modifier
- `Picker` - Project filter (`.menu` style)
- `Button` - Quick actions (mark complete, open in window)
- `HStack`/`VStack` - Layout containers
- `Image(systemName:)` - SF Symbols for icons
- `Label` - Icon + text combinations
```

### Phase 4: UI - Full Window Interface (Native Apple Components Only)

1. **Main Window** (`Views/MainWindow/`)

**SwiftUI Layout Components:**

```
- `NavigationSplitView` (macOS 13+) - Three-column layout
  - Sidebar: Projects list
  - Content: Tasks view
  - Detail: Task/Project detail
- Alternative for macOS 12: `NavigationView` with `List` sidebar + `HSplitView` for content/detail
```

**Window Configuration:**

```
- `WindowGroup` - Main window scene
- `.defaultSize(width: 1200, height: 800)` - Initial size
- `.commands` - Menu bar commands
- `.toolbar` - Window toolbar
```

1. **Project List View** (`ProjectListView.swift`)

**SwiftUI Components:**

```
- `List` - Project list (`.sidebar` style)
- `NavigationLink` - Project selection
- `Label` - Project name + icon
- `Text` - Task count badges
- `Button` - Create/edit/delete actions
- `TextField` - Search/filter
- `Picker` - Client filter (`.menu` style)
- `ForEach` - Iterate projects
- `Section` - Group projects by client (optional)
```

**Native Patterns:**

```
- Use `List` selection binding for active project
- Context menu with `contextMenu` modifier for actions
- Toolbar with `ToolbarItem` for create button
```

1. **Task List View** (`TaskListView.swift`)

**SwiftUI Components:**

```
- `List` - Task list (`.insetGrouped` or `.sidebar` style)
- `Table` (macOS 12+) - Table view option
- `LazyVGrid` - Kanban board columns
- `ScrollView` - Horizontal scroll for Kanban
- `TextField` - Search with `.searchField`
- `Picker` - Status/priority filters (`.menu` style)
- `Toggle` - Filter toggles
- `Button` - View mode toggle
- `ForEach` - Iterate tasks
```

**Drag & Drop:**

```
- `onDrag` modifier - Start drag
- `onDrop` modifier - Handle drop
- `DropDelegate` protocol - Custom drop handling
```

**Kanban Columns:**

```
- `VStack` - Column container
- `Text` - Column header
- `ForEach` - Tasks in column
- `RoundedRectangle` - Task cards
- `DragGesture` - Drag detection
```

1. **Task Detail View** (`TaskDetailView.swift`)

**SwiftUI Form Components:**

```
- `Form` - Main form container
- `TextField` - Title input
- `TextEditor` - Description (multiline)
- `Picker` - Status selector (`.menu` or `.segmented` style)
- `Picker` - Priority selector (`.menu` style)
- `DatePicker` - Due date (`.compact` or `.field` style)
- `Toggle` - Billable toggle
- `Section` - Group related fields
```

**Comments Section:**

```
- `List` - Comments list
- `TextEditor` - Comment input
- `Button` - Submit comment
- `HStack`/`VStack` - Comment layout
- `Text` - Comment content, author, timestamp
- `Image` - User avatar (if available)
- `Divider` - Comment separators
```

**Attachments:**

```
- `List` - Attachments list
- `Button` - Upload/delete actions
- `FileImporter` - File picker (`.fileImporter` modifier)
- `AsyncImage` - Image previews
- `Link` - Download links
- `ProgressView` - Upload progress
```

**Labels:**

```
- `FlowLayout` (custom) or `LazyVGrid` - Label chips
- `Button` - Label buttons with `.bordered` style
- `ColorPicker` - Label color selection
```

1. **Project Detail View** (`ProjectDetailView.swift`)

**SwiftUI Components:**

```
- `Form` - Project information
- `TextField` - Project name
- `TextEditor` - Description
- `Picker` - Status (`.segmented` style)
- `List` - Task lists (Kanban columns)
- `LazyVGrid` or `ScrollView` + `HStack` - Kanban board
- `Button` - Create task/list actions
- `NavigationLink` - Task navigation
```

### Phase 5: ViewModels & State Management

1. **ViewModels** (`ViewModels/`)
  - ObservableObject classes using Combine
    - State management for loading, error, data
    - API calls via Services
    - Local state updates (optimistic UI) shared across menu bar and main window
    - Sync with API
2. **TaskListViewModel**
  - Fetch tasks with filters
    - Create/update/delete tasks
    - Move tasks between lists
    - Real-time updates
3. **ProjectListViewModel**
  - Fetch projects
    - Create/update/delete projects
    - Project selection state
4. **TaskDetailViewModel**
  - Fetch task details with comments
    - Add/update/delete comments
    - Upload/delete attachments
    - Update task properties

### Phase 6: Offline Support & Caching

1. **CoreData Model** (`CacheManager.swift`)
  - Entity: CachedTask, CachedProject, CachedComment
    - Sync timestamps
    - Conflict resolution strategy (see policy below)
2. **Cache Manager**
  - Save API responses to CoreData
    - Load from cache when offline
    - Queue mutations when offline (persisted queue with idempotency keys)
    - Sync queue on reconnect with retry/backoff and conflict rules
    - Last sync timestamp tracking; surface sync state in UI
3. **Offline Indicators**
  - UI badge when offline
    - Show cached data with indicator
    - Queue pending operations
    - Sync status in settings

### Phase 7: Notifications

1. **Notification Manager** (`Services/NotificationManager.swift`)
  - Request notification permissions
    - Background polling for new tasks/comments
    - Local notifications for:
      - New tasks assigned
      - New comments on watched tasks
      - Task due date reminders
      - Status changes (if configured)
    - Define polling cadence, quiet hours, and scoping before enabling
2. **Notification Preferences**
  - Settings for notification types
    - Quiet hours
    - Sound preferences
    - Badge count updates

### Phase 8: Polish & Features

1. **Settings View** (`Views/Settings/SettingsView.swift`)

**SwiftUI Components:**

```
- `Form` - Settings form container
- `Section` - Group settings (API, Notifications, Sync, etc.)
- `TextField` - API key, user ID, base URL inputs
- `SecureField` - Password-style API key (optional)
- `Toggle` - Notification preferences, sync settings
- `Picker` - Notification types (`.menu` style)
- `DatePicker` - Quiet hours (`.compact` style)
- `Button` - Cache management actions
- `Text` - About section, version info
- `Link` - Documentation links
- `Divider` - Section separators
- `Label` - Setting labels with icons
```

**Native Patterns:**

```
- Use `@AppStorage` for user preferences
- Keychain integration for secure storage
- `NSOpenPanel` for file selection (if needed)
```

1. **Error Handling & Dialogs**

**SwiftUI Components:**

```
- `.alert()` - Error alerts with title, message, buttons
- `.confirmationDialog()` - Confirmation dialogs (delete, etc.)
- `.sheet()` - Modal sheets for forms
- `GroupBox` - Error container
- `Label` - Error icon + message
- `Button` - Retry actions
- `Text` - Error messages with `.foregroundColor(.red)`
- `Image(systemName: "exclamationmark.triangle")` - Error icon
```

**Error Display Patterns:**

```
- Use `@State` for error state
- Present alerts with `.alert(isPresented:content:)`
- Show inline errors with `GroupBox` or `Section`
- Retry buttons with action handlers
- Network error detection with `NWPathMonitor`
```

1. **Loading States**

**SwiftUI Components:**

```
- `ProgressView` - Loading indicators (`.circular` or `.linear` style)
- `ProgressView(value:)` - Progress bars
- `Skeleton` - Custom skeleton using `Rectangle` with `.redacted(reason: .placeholder)`
- `List` with `.refreshable` - Pull-to-refresh (macOS 12+)
- `Text` - Loading messages
- `Image(systemName: "arrow.clockwise")` - Refresh icon
- `Button` with `.disabled()` - Disable during loading
- `overlay` modifier - Overlay loading on content
```

1. **Keyboard Shortcuts**
  - Cmd+N: New task
    - Cmd+F: Search
    - Cmd+,: Settings
    - Cmd+K: Quick switcher
    - Arrow keys for navigation

## Technical Details

### API Endpoints to Implement

**Projects:**

- `GET /api/agent/projects/summary`
- `GET /api/agent/projects`
- `GET /api/agent/projects/{id}`
- `POST /api/agent/projects`
- `PATCH /api/agent/projects/{id}`
- `DELETE /api/agent/projects/{id}`
- `GET /api/agent/projects/{id}/lists`
- `POST /api/agent/projects/{id}/lists`
- `GET /api/agent/projects/{id}/tasks`

**Tasks:**

- `GET /api/agent/tasks` (with query params: project_id, list_id, status, priority)
- `GET /api/agent/tasks/{uuid}`
- `POST /api/agent/tasks`
- `PATCH /api/agent/tasks/{uuid}`
- `DELETE /api/agent/tasks/{uuid}`
- `POST /api/agent/tasks/{uuid}/move`

**Comments:**

- `GET /api/agent/tasks/{uuid}/comments`
- `POST /api/agent/tasks/{uuid}/comments`
- `PATCH /api/agent/tasks/{uuid}/comments/{commentId}`
- `DELETE /api/agent/tasks/{uuid}/comments/{commentId}`

**Attachments:**

- `GET /api/agent/tasks/{uuid}/attachments`
- `POST /api/agent/tasks/{uuid}/attachments` (multipart/form-data)
- `DELETE /api/agent/tasks/{uuid}/attachments/{id}`

### Key Files to Reference

- API routes: `invoices-nextjs/app/api/agent/`
- Type definitions: `invoices-nextjs/lib/types/task.ts`
- API documentation: `invoices-nextjs/docs/AGENT_API_GUIDE.md`
- API usage: `invoices-nextjs/docs/AGENT_API_USAGE.md`
- Endpoint list: `invoices-nextjs/AGENT_API_ENDPOINTS.md`

### Authentication

- Store `AGENT_API_KEY` and `x-user-id` in macOS Keychain
- Include in all API requests as headers
- Validate on app launch
- Settings UI for configuration

### Data Flow

```
User Action → ViewModel → Service → APIClient → API
                ↓
            CacheManager (CoreData)
                ↓
            NotificationManager (if applicable)
```

## Testing Strategy

1. **Unit Tests**
  - API client request/response parsing and header injection (x-agent-key, x-user-id, x-request-id, x-idempotency-key)
  - Model decoding against fixtures derived from web app types
  - Keychain persistence tests
  - Cache queue serialization/deserialization
2. **Integration Tests**
  - API endpoint integration (staging) for CRUD + move + attachments (multipart)
  - Offline/online sync with queued mutations and conflict handling
  - Notification trigger logic (polling decisions, quiet hours)
  - Drag/drop move semantics
3. **UI Tests**
  - Menu bar interactions and quick actions
  - Window navigation and CRUD flows
  - Settings validation (Test Connection)

## Deployment

1. **App Signing**
  - Developer ID certificate
  - Notarization for distribution
2. **Distribution**
  - Direct download
  - Sparkle for auto-updates (optional; decide in distribution-plan)
3. **Version Management**
  - Semantic versioning
  - Changelog

## UI Component Reference (Native Apple Components Only)

### SwiftUI Layout Components

- **NavigationSplitView** (macOS 13+) - Three-column layout (sidebar, content, detail)
- **NavigationView** (macOS 11-12) - Two-column layout with sidebar
- **HSplitView** - Horizontal split container
- **VSplitView** - Vertical split container
- **VStack** - Vertical stack
- **HStack** - Horizontal stack
- **ZStack** - Overlay stack
- **LazyVStack** - Lazy vertical stack
- **LazyHStack** - Lazy horizontal stack
- **LazyVGrid** - Lazy vertical grid
- **LazyHGrid** - Lazy horizontal grid
- **ScrollView** - Scrollable container
- **List** - Native list view (`.sidebar`, `.insetGrouped`, `.bordered` styles)
- **Form** - Form container with native styling
- **Section** - Grouped sections in forms/lists

### SwiftUI Input Components

- **TextField** - Single-line text input
  - `.searchField` style for search bars
  - `.textFieldStyle(.roundedBorder)` for bordered style
- **SecureField** - Password input
- **TextEditor** - Multi-line text input
- **Picker** - Selection control
  - `.menu` style for dropdowns
  - `.segmented` style for segmented control
  - `.radioGroup` style for radio buttons
- **Toggle** - Switch/checkbox
- **Slider** - Value slider
- **Stepper** - Increment/decrement control
- **DatePicker** - Date/time picker
  - `.compact` style for compact display
  - `.field` style for text field
  - `.graphical` style for calendar
- **ColorPicker** - Color selection
- **FileImporter** - File picker (`.fileImporter` modifier)

### SwiftUI Display Components

- **Text** - Text display
- **Label** - Icon + text combination
- **Image** - Image display
  - `Image(systemName:)` for SF Symbols
- **AsyncImage** - Async image loading
- **Link** - Hyperlink
- **ProgressView** - Progress indicator
  - `.circular` style
  - `.linear` style
  - `ProgressView(value:)` for progress bars
- **Divider** - Separator line
- **Spacer** - Flexible space
- **Group** - Container for grouping views

### SwiftUI Interactive Components

- **Button** - Button control
  - `.bordered` style
  - `.borderedProminent` style
  - `.link` style
  - `.plain` style
- **NavigationLink** - Navigation link
- **Menu** - Context menu
- **Button** with `.menu` - Menu button

### SwiftUI Data Components

- **Table** (macOS 12+) - Table view
  - `TableColumn` for columns
  - Sorting support
- **ForEach** - Iterate over collections
- **GroupBox** - Grouped box container
- **DisclosureGroup** - Expandable section

### SwiftUI Modifiers

- `**.toolbar**` - Toolbar configuration
- `**.toolbarItem**` - Toolbar item placement
- `**.contextMenu**` - Context menu
- `**.refreshable**` - Pull-to-refresh (macOS 12+)
- `**.searchable**` - Search functionality (macOS 12+)
- `**.redacted(reason:)**` - Redaction for loading states
- `**.disabled()**` - Disable interaction
- `**.overlay()**` - Overlay modifier
- `**.sheet()**` - Present sheet
- `**.alert()**` - Present alert
- `**.confirmationDialog()**` - Present confirmation
- `**.fileImporter()**` - Present file picker
- `**.onDrag()**` - Drag gesture
- `**.onDrop()**` - Drop gesture

### AppKit Components (for Menu Bar)

- **NSStatusItem** - Menu bar status item
- **NSStatusBarButton** - Status item button
- **NSPopover** - Popover window
- **NSImage** - Image representation
- **NSMenu** - Menu (if needed for context menus)

### Native macOS Patterns

1. **Sidebar Navigation**
  - Use `List` with `.sidebar` style
  - Selection binding with `@State` or `@Binding`
  - `NavigationLink` for navigation
2. **Three-Column Layout**
  - `NavigationSplitView` (macOS 13+)
  - Or `NavigationView` + `HSplitView` (macOS 12)
3. **Toolbar**
  - `.toolbar` modifier with `ToolbarItem`
  - Use `.principal` placement for title
  - Use `.primaryAction` for main action
4. **Search**
  - `TextField` with `.searchField` style
  - Or `.searchable` modifier on `NavigationView`
5. **Forms**
  - Use `Form` container
  - Group with `Section`
  - Native spacing and styling
6. **Alerts & Dialogs**
  - `.alert()` for alerts
  - `.confirmationDialog()` for confirmations
  - `.sheet()` for modal sheets
7. **Drag & Drop**
  - `onDrag` modifier for drag source
  - `onDrop` modifier for drop target
  - `DropDelegate` protocol for custom handling
8. **Menu Bar Integration**
  - `NSStatusItem` in `AppDelegate`
  - `NSPopover` for popover content
  - SwiftUI view wrapped in `NSHostingView`

### SF Symbols Usage

Use SF Symbols for all icons:

- `Image(systemName: "folder")` - Projects
- `Image(systemName: "checkmark.circle")` - Tasks/Complete
- `Image(systemName: "plus.circle")` - Create
- `Image(systemName: "magnifyingglass")` - Search
- `Image(systemName: "gear")` - Settings
- `Image(systemName: "bell")` - Notifications
- `Image(systemName: "paperclip")` - Attachments
- `Image(systemName: "bubble.left")` - Comments
- `Image(systemName: "tag")` - Labels
- `Image(systemName: "calendar")` - Dates
- `Image(systemName: "exclamationmark.triangle")` - Errors
- `Image(systemName: "arrow.clockwise")` - Refresh/Sync

### Color & Styling

- Use system colors: `.primary`, `.secondary`, `.accentColor`
- Use semantic colors: `.label`, `.secondaryLabel`, `.tertiaryLabel`
- Use `Color(nsColor:)` for AppKit color bridging if needed
- Use `.foregroundColor()`, `.background()`, `.tint()` modifiers

### Typography

- Use system fonts: `.body`, `.headline`, `.subheadline`, `.caption`
- Use `.font()` modifier for sizing
- Use `.fontWeight()` for weight
- Use `.lineLimit()` for truncation

## Future Enhancements

- Widget support (macOS 14+) - `WidgetKit`
- Shortcuts app integration - `Intents` framework
- Spotlight search integration - `Core Spotlight`
- Quick Look previews - `QLPreviewPanel`
- Share extension - `ShareExtension` target
- Today extension (deprecated, use Widgets instead)

## Offline Sync & Conflict Policy (draft)

- States: online → queue empty; online → replaying queue; offline → queueing mutations; conflict → manual resolution path.
- Queue: persisted entries with idempotency keys and retry/backoff; drop or park on unrecoverable errors.
- Conflict: last-write-wins for simple fields; comment/attachment operations replay in order; surface conflicts in UI when server version changed.
- Cache invalidation: refetch entity after successful mutation; periodic refresh when online.

## Notifications Plan (draft)

- Polling cadence: define (e.g., 60–120s) and back off when idle/offline.
- Quiet hours: user-defined window; suppress alerts and badge updates during quiet hours.
- Scoping: only for current user’s tasks/comments; allow per-project/task watch list.
- Permission flow: request on first enable; degrade gracefully if denied.

## Shared Store Notes

- Single source of truth ObservableObject(s) used by both menu bar and main window.
- Avoid duplicate network calls by feeding both UIs from the same publishers/state.

## Repo/Agent Notes

- ClientFlow code lives here; invoi web app repo is reference-only (remote `webapp`).
- Before implementing services/models, inspect contracts in the web app repo; do not mutate that repo from here.

