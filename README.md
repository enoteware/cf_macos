# ClientFlow macOS App

A native macOS application for managing tasks and projects via the Agent API.

## Setup

1. **Create Xcode Project:**
   - Open Xcode
   - File → New → Project
   - Choose "macOS App"
   - Product Name: "ClientFlow"
   - Organization Identifier: "com.clientflow"
   - Interface: SwiftUI
   - Language: Swift
   - Minimum Deployments: macOS 13.0
   - Enable "App Sandbox" and "Network: Incoming Connections (Server)" and "Network: Outgoing Connections (Client)"
   - Enable "Menu Bar Extra" capability

2. **Project Structure:**
   ```
   ClientFlow/
   ├── App/
   │   ├── ClientFlowApp.swift
   │   └── AppDelegate.swift
   ├── Models/
   │   ├── Task.swift
   │   ├── Project.swift
   │   └── ...
   ├── Services/
   │   ├── APIClient.swift
   │   ├── AuthManager.swift
   │   └── ...
   ├── ViewModels/
   │   ├── TaskListViewModel.swift
   │   └── ...
   └── Views/
       ├── MenuBar/
       │   ├── MenuBarView.swift
       │   └── MenuBarPopover.swift
       ├── MainWindow/
       │   ├── ContentView.swift
       │   └── ...
       └── Settings/
           └── SettingsView.swift
   ```

3. **API Configuration:**
   - Store API key and user ID in macOS Keychain
   - Base URL: `https://app.noteware.dev/api/agent`
   - Required headers: `x-agent-key`, `x-user-id`, `x-request-id`, `x-idempotency-key`

## Development

- Follow the implementation phases in `prd.md`
- Reference API contracts in `docs/API_CONTRACTS.md`
- Web app repo available as git remote: `webapp` (read-only reference)

## Neon Database Access

**Neon CLI is authenticated and ready to use!**

The Neon CLI is set up for development/admin tasks. Your credentials are stored at `~/.config/neonctl/credentials.json`.

### Quick Commands

```bash
# List projects
neonctl projects list

# Get connection string
neonctl connection-string <project-id> --database-name <db-name>

# Run SQL query
neonctl sql <project-id> --database-name <db-name> --query "SELECT * FROM tasks LIMIT 10"
```

**Important:** The macOS app does NOT connect directly to Neon. It connects to your backend API server (`app.noteware.dev/api/agent`), which then connects to Neon. Neon CLI is only for development/admin tasks.

See `.neon-setup.md` for more details.

## Testing

- Unit tests for API client header injection and model decoding
- Integration tests for CRUD operations and offline sync
- UI tests for menu bar and window interactions

## Distribution

- Developer ID signing for distribution
- Notarization required for macOS distribution