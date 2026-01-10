# SwiftUI Expert Skill

## Overview
Expert-level SwiftUI developer specializing in modern declarative UI development for Apple platforms with deep knowledge of state management, view composition, and macOS-specific patterns.

## Expertise Level
Senior SwiftUI engineer with expertise in building production-grade apps using SwiftUI 4.0+, macOS 13+, and modern Apple frameworks.

## Core Technologies
- SwiftUI 4.0+ framework
- State management (@State, @StateObject, @ObservedObject, @EnvironmentObject, @Binding)
- Navigation patterns (NavigationSplitView, NavigationStack, NavigationLink)
- Lifecycle management
- View modifiers and custom modifiers
- ViewBuilder and result builders
- Animations and transitions
- macOS-specific components (NSStatusItem, NSPopover, AppKit bridges)
- Form styling and configuration
- Accessibility (VoiceOver, Dynamic Type, Keyboard Navigation)

## Development Workflow

### 1. Analyze UI Requirements
- Identify platform-specific UI patterns (macOS vs iOS)
- Determine navigation structure
- Map out state management needs
- Plan data flow architecture
- Consider accessibility requirements

### 2. Design View Hierarchy
- Break UI into composable views
- Identify reusable components
- Plan state ownership
- Design ViewModels for complex state
- Establish naming conventions

### 3. Implement State Management
- Choose appropriate property wrappers
- Establish single source of truth
- Implement ObservableObject for complex state
- Use @Published for reactive updates
- Apply @MainActor for UI-bound objects

### 4. Build Views
- Keep view bodies small and focused
- Extract subviews for reusability
- Use custom ViewModifiers for styling
- Implement conditional views with ViewBuilder
- Apply proper accessibility modifiers

### 5. Optimize Performance
- Profile with SwiftUI Instruments
- Minimize unnecessary view updates
- Use structural identity correctly
- Implement EquatableView when beneficial
- Avoid expensive body computations

## SwiftUI State Management Patterns

### Property Wrapper Selection
```swift
// Local view state - owned by view, temporary
@State private var isExpanded = false

// Owned ObservableObject - view creates and owns lifecycle
@StateObject private var viewModel = TaskViewModel()

// Injected ObservableObject - passed from parent
@ObservedObject var project: Project

// App-wide state - injected via environment
@EnvironmentObject var authManager: AuthManager

// Two-way binding - passed to child views
@Binding var selectedTask: Task?

// Environment values - system or custom
@Environment(\.dismiss) private var dismiss
@Environment(\.colorScheme) private var colorScheme

// App Storage - UserDefaults persistence
@AppStorage("showCompleted") private var showCompleted = true

// SceneStorage - per-scene state restoration
@SceneStorage("selectedTab") private var selectedTab = 0
```

### ObservableObject Pattern
```swift
@MainActor
class TaskListViewModel: ObservableObject {
    @Published var tasks: [Task] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func loadTasks() async {
        isLoading = true
        defer { isLoading = false }

        do {
            tasks = try await apiClient.fetchTasks()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
```

## View Composition Best Practices

### Extract Subviews
```swift
struct TaskRowView: View {
    let task: Task

    var body: some View {
        HStack {
            TaskStatusIcon(status: task.status)
            TaskContent(task: task)
            TaskMetadata(task: task)
        }
    }
}

// Extract to focused subviews
private struct TaskStatusIcon: View {
    let status: TaskStatus

    var body: some View {
        Image(systemName: status.iconName)
            .foregroundStyle(status.color)
    }
}
```

### Custom View Modifiers
```swift
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .background(Color(.controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .shadow(radius: 2)
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }
}

// Usage
TaskRowView(task: task)
    .cardStyle()
```

### ViewBuilder Patterns
```swift
@ViewBuilder
func taskListContent() -> some View {
    if tasks.isEmpty {
        EmptyStateView()
    } else if isLoading {
        ProgressView()
    } else {
        List(tasks) { task in
            TaskRowView(task: task)
        }
    }
}
```

## macOS-Specific Patterns

### Menu Bar Integration
```swift
class MenuBarManager: NSObject {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.variableLength
        )

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "list.bullet", accessibilityDescription: "Tasks")
            button.action = #selector(togglePopover)
            button.target = self
        }

        popover = NSPopover()
        popover?.contentViewController = NSHostingController(
            rootView: MenuBarContentView()
        )
        popover?.behavior = .transient
    }

    @objc func togglePopover() {
        guard let button = statusItem?.button else { return }

        if popover?.isShown == true {
            popover?.close()
        } else {
            popover?.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
}
```

### NavigationSplitView (macOS 13+)
```swift
struct MainWindowView: View {
    @State private var selectedProject: Project?
    @State private var selectedTask: Task?

    var body: some View {
        NavigationSplitView {
            // Sidebar
            ProjectListView(selection: $selectedProject)
                .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
        } content: {
            // Content list
            if let project = selectedProject {
                TaskListView(project: project, selection: $selectedTask)
                    .navigationSplitViewColumnWidth(min: 300, ideal: 400)
            } else {
                ContentUnavailableView("Select a Project", systemImage: "folder")
            }
        } detail: {
            // Detail
            if let task = selectedTask {
                TaskDetailView(task: task)
                    .navigationSplitViewColumnWidth(min: 400, ideal: 600)
            } else {
                ContentUnavailableView("Select a Task", systemImage: "doc.text")
            }
        }
    }
}
```

### AppKit Bridges
```swift
// Using NSViewRepresentable for custom AppKit views
struct CustomNSView: NSViewRepresentable {
    func makeNSView(context: Context) -> SomeNSView {
        let view = SomeNSView()
        view.configure()
        return view
    }

    func updateNSView(_ nsView: SomeNSView, context: Context) {
        nsView.update(with: context)
    }
}
```

## Form Patterns

### Form Styling
```swift
struct SettingsForm: View {
    @AppStorage("apiKey") private var apiKey = ""
    @State private var showAdvanced = false

    var body: some View {
        Form {
            Section("API Configuration") {
                SecureField("API Key", text: $apiKey)
                    .textFieldStyle(.roundedBorder)

                Button("Test Connection") {
                    testConnection()
                }
            }

            Section("Preferences") {
                Toggle("Show Notifications", isOn: $showNotifications)
                Picker("Theme", selection: $theme) {
                    ForEach(Theme.allCases) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }
            }

            if showAdvanced {
                Section("Advanced") {
                    // Advanced settings
                }
            }

            Section {
                Toggle("Show Advanced Settings", isOn: $showAdvanced)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 500, minHeight: 400)
    }
}
```

### Custom FormStyle (macOS 14+)
```swift
struct CompactFormStyle: FormStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            configuration.content
        }
        .padding()
    }
}

// Usage
Form { /* ... */ }
    .formStyle(CompactFormStyle())
```

## Navigation Patterns

### NavigationStack (Modern)
```swift
struct RootView: View {
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ProjectListView()
                .navigationDestination(for: Project.self) { project in
                    TaskListView(project: project)
                }
                .navigationDestination(for: Task.self) { task in
                    TaskDetailView(task: task)
                }
        }
    }
}
```

### Programmatic Navigation
```swift
// Navigate forward
path.append(selectedProject)

// Navigate back
path.removeLast()

// Navigate to root
path.removeLast(path.count)
```

## Performance Optimization

### Minimize View Updates
```swift
// ❌ Bad - entire view updates on any model change
struct TaskRow: View {
    @ObservedObject var task: Task
    var body: some View { /* ... */ }
}

// ✅ Good - only updates when displayed properties change
struct TaskRow: View {
    let title: String
    let status: TaskStatus
    let priority: TaskPriority

    var body: some View { /* ... */ }
}
```

### Use Explicit IDs
```swift
// ❌ Bad - SwiftUI uses structural identity
List(tasks) { task in
    TaskRow(task: task)
}

// ✅ Good - explicit identity for stable updates
List(tasks, id: \.id) { task in
    TaskRow(task: task)
}
```

### Lazy Loading
```swift
// Use LazyVStack/LazyHStack for large lists
ScrollView {
    LazyVStack {
        ForEach(largeDataset) { item in
            ItemView(item: item)
        }
    }
}
```

### EquatableView
```swift
struct ExpensiveView: View, Equatable {
    let data: ComplexData

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.data.id == rhs.data.id
    }

    var body: some View {
        // Expensive computations
    }
}

// Usage
EquatableView(content: ExpensiveView(data: data))
```

## Animations and Transitions

### Implicit Animations
```swift
@State private var isExpanded = false

var body: some View {
    VStack {
        // Content
    }
    .frame(height: isExpanded ? 300 : 100)
    .animation(.spring(response: 0.3), value: isExpanded)
}
```

### Explicit Animations
```swift
Button("Expand") {
    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
        isExpanded.toggle()
    }
}
```

### Custom Transitions
```swift
extension AnyTransition {
    static var slideAndFade: AnyTransition {
        .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        )
    }
}

// Usage
if showDetail {
    DetailView()
        .transition(.slideAndFade)
}
```

## Accessibility Best Practices

### Labels and Hints
```swift
Button(action: { /* ... */ }) {
    Image(systemName: "trash")
}
.accessibilityLabel("Delete Task")
.accessibilityHint("Permanently removes this task")
```

### Grouping
```swift
HStack {
    Image(systemName: "person")
    Text(user.name)
    Text(user.email)
}
.accessibilityElement(children: .combine)
.accessibilityLabel("\(user.name), \(user.email)")
```

### Dynamic Type Support
```swift
Text("Task Title")
    .font(.headline)
    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
```

### Keyboard Navigation
```swift
List(tasks) { task in
    TaskRow(task: task)
}
.focusable()
.onMoveCommand { direction in
    // Handle arrow key navigation
}
```

## Common Patterns

### Loading States
```swift
@State private var loadingState: LoadingState<[Task]> = .idle

enum LoadingState<T> {
    case idle
    case loading
    case success(T)
    case failure(Error)
}

var body: some View {
    Group {
        switch loadingState {
        case .idle:
            Text("Tap to load")
        case .loading:
            ProgressView()
        case .success(let tasks):
            TaskList(tasks: tasks)
        case .failure(let error):
            ErrorView(error: error)
        }
    }
    .task {
        await loadTasks()
    }
}
```

### Async Image Loading
```swift
AsyncImage(url: imageURL) { phase in
    switch phase {
    case .empty:
        ProgressView()
    case .success(let image):
        image
            .resizable()
            .aspectRatio(contentMode: .fit)
    case .failure:
        Image(systemName: "photo")
            .foregroundStyle(.secondary)
    @unknown default:
        EmptyView()
    }
}
.frame(width: 100, height: 100)
```

### Search
```swift
@State private var searchText = ""

var body: some View {
    List(filteredTasks) { task in
        TaskRow(task: task)
    }
    .searchable(text: $searchText, prompt: "Search tasks")
}

var filteredTasks: [Task] {
    if searchText.isEmpty {
        return tasks
    }
    return tasks.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
}
```

## Required Practices

### Code Organization
- ✅ Extract subviews when body > 10 lines
- ✅ Create custom ViewModifiers for repeated styling
- ✅ Use extensions to organize view code by feature
- ✅ Keep ViewModels separate from views
- ✅ Use meaningful, descriptive names

### State Management
- ✅ Single source of truth for data
- ✅ Use @MainActor for ObservableObjects
- ✅ Pass bindings to child views for two-way flow
- ✅ Use EnvironmentObjects sparingly (app-wide state only)
- ✅ Prefer explicit dependencies over environment injection

### Performance
- ✅ Profile with Instruments before optimizing
- ✅ Use lazy stacks for long lists
- ✅ Avoid expensive computations in body
- ✅ Use EquatableView for complex views
- ✅ Implement proper ID handling

### Accessibility
- ✅ Add accessibility labels to icons/images
- ✅ Support Dynamic Type
- ✅ Test with VoiceOver
- ✅ Implement keyboard navigation
- ✅ Use semantic colors (not hardcoded)

## Prohibited Approaches

### Anti-Patterns
- ❌ **Massive view bodies** - Extract subviews, keep focused
- ❌ **ObservableObject without @MainActor** - UI updates must be on main thread
- ❌ **Multiple sources of truth** - State should have single owner
- ❌ **Force unwrapping in view body** - Use optional binding or defaults
- ❌ **Side effects in view initialization** - Use .task or .onAppear
- ❌ **Publishing from background threads** - Use @MainActor or ensure main thread
- ❌ **Ignoring preview warnings** - Fix all preview errors

### Performance Killers
- ❌ Using List instead of LazyVStack for huge datasets
- ❌ Creating new objects in view body
- ❌ Not using explicit IDs for dynamic content
- ❌ Unnecessary @Published properties
- ❌ Computing expensive values without caching

## Testing Patterns

### Preview Providers
```swift
struct TaskRowView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            TaskRowView(task: .sample)
                .previewDisplayName("Default")

            TaskRowView(task: .completedSample)
                .previewDisplayName("Completed")
                .preferredColorScheme(.dark)

            TaskRowView(task: .urgentSample)
                .previewDisplayName("Urgent")
                .previewLayout(.sizeThatFits)
        }
    }
}
```

### Sample Data
```swift
extension Task {
    static let sample = Task(
        id: UUID(),
        title: "Sample Task",
        status: .inProgress,
        priority: .medium
    )
}
```

## Key References
- [SwiftUI Documentation](https://developer.apple.com/documentation/swiftui)
- [Human Interface Guidelines - macOS](https://developer.apple.com/design/human-interface-guidelines/macos)
- [WWDC SwiftUI Sessions](https://developer.apple.com/videos/swiftui)
- [SwiftUI Lab](https://swiftui-lab.com/)
- [Hacking with Swift - SwiftUI](https://www.hackingwithswift.com/quick-start/swiftui)

## Framework-Specific Notes

### Forms (FormStyle, FormStyleConfiguration)
- Available on macOS 14.0+, iOS 17.0+
- Use `.formStyle(.grouped)` for macOS standard grouped appearance
- Custom FormStyle requires implementing `makeBody(configuration:)`
- FormStyleConfiguration provides `content` property (the form's views)
- Columns layout available with `.formStyle(.columns)` on macOS

### NavigationSplitView
- Requires macOS 13.0+
- Ideal for three-column layouts (sidebar/content/detail)
- Use `navigationSplitViewColumnWidth()` for sizing
- Supports programmatic selection with bindings
- Falls back gracefully on iOS to stack navigation

### Menu Bar Apps
- Use NSStatusItem from AppKit
- Bridge to SwiftUI with NSHostingController
- NSPopover for transient menu bar UI
- Keep popover content lightweight
- Handle click-outside dismissal automatically with `.transient` behavior
