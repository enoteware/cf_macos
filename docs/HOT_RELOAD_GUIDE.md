# Hot Reload / Fast Development Guide for ClientFlow

## The Reality: No True Hot Reload

Unlike Next.js Turbo mode, Swift/Xcode doesn't have automatic hot reload for running apps. You need to rebuild and relaunch for most changes.

## Options Available

### 1. SwiftUI Previews (Best for UI Development)

**What it does:**
- Live preview of individual views in Xcode canvas
- Updates automatically when you edit the view
- No need to rebuild the full app

**How to use:**
1. Open any view file (e.g., `TaskListView.swift`)
2. Click the canvas button (⛶) or press `⌥⌘↩` (Option+Cmd+Return)
3. Make changes to the view code
4. Preview updates automatically (press `⌥⌘P` to refresh if needed)

**Limitations:**
- Only works for individual views, not the full app flow
- Requires mock data for previews
- Can't test API calls, navigation, or app state
- Some complex views may not preview well

**Example:**
```swift
#Preview {
    TaskListView(
        viewModel: TaskListViewModel(),
        project: Project(...),
        selectedTask: .constant(nil)
    )
}
```

### 2. Fast Rebuild Workflow

**Optimize your rebuild cycle:**

1. **Keep Xcode and app running:**
   - Build once: `⌘B` (or `⌘R` to build and run)
   - Keep the app running
   - Make code changes
   - Press `⌘R` again (stops old app, rebuilds, launches new)

2. **Use incremental builds:**
   - Xcode only rebuilds changed files
   - Usually takes 2-5 seconds for small changes
   - Much faster than full clean build

3. **Keyboard shortcuts:**
   - `⌘B` - Build only
   - `⌘R` - Build and Run
   - `⌘.` - Stop running app
   - `⌘⇧K` - Clean build folder (only when needed)

### 3. Injection for Xcode (Third-Party)

**Tool:** [Injection for Xcode](https://github.com/johnno1962/InjectionIII)

**What it does:**
- Injects code changes into running app
- Similar to hot reload for web frameworks
- Works for SwiftUI views and some logic

**Setup:**
1. Install from Mac App Store or GitHub
2. Add injection code to your app
3. Run app, then Injection monitors file changes
4. Changes inject automatically

**Limitations:**
- Requires setup and configuration
- Doesn't work for all code changes (struct changes, etc.)
- Can be unstable with complex apps
- Not officially supported by Apple

### 4. Development Tips

**For UI changes:**
- Use SwiftUI Previews for rapid iteration
- Test individual components in isolation
- Use preview variants for different states

**For logic/API changes:**
- Use fast rebuild workflow
- Keep app state simple for testing
- Use debug logging to verify changes quickly

**For navigation/flow changes:**
- Must rebuild and run full app
- Use breakpoints and step-through debugging
- Test critical paths frequently

## Recommended Workflow

1. **UI Development:**
   - Use SwiftUI Previews for layout/styling
   - Iterate quickly in canvas
   - Only run full app for integration testing

2. **Feature Development:**
   - Make changes
   - Press `⌘R` to rebuild and run
   - Test the change
   - Repeat (usually 5-10 second cycle)

3. **Debugging:**
   - Use Xcode's debugger
   - Set breakpoints
   - Use `po` command in console for quick checks

## Comparison to Next.js

| Feature | Next.js Turbo | Swift/Xcode |
|---------|---------------|-------------|
| Hot Reload | ✅ Full app | ❌ No (previews only) |
| Fast Refresh | ✅ Automatic | ⚠️ Previews only |
| Rebuild Time | <1s | 2-5s (incremental) |
| Full Restart | Rarely needed | Always needed |
| Best For | Web apps | Native apps |

## Bottom Line

- **For UI:** Use SwiftUI Previews (fastest)
- **For everything else:** Fast rebuild workflow (`⌘R`)
- **Accept the reality:** Native apps require rebuilds, but incremental builds are fast

The good news: Xcode's incremental builds are usually fast enough (2-5 seconds) that the workflow isn't too painful, especially compared to full clean builds.
