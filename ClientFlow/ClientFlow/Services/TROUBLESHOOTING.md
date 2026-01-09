# ClientFlow – Troubleshooting Summary

## What’s Working
- Build is clean — BUILD SUCCEEDED.
- Authentication system implemented:
  - `AuthManager` stores API key and user ID in macOS Keychain.
  - Development credentials auto-populate in DEBUG builds if missing.
  - Keychain access uses `kSecAttrAccessibleAfterFirstUnlock` to reduce prompts.
- API stack in place:
  - `APIClient` with auth headers (`x-agent-key`, `x-user-id`).
  - Services for projects, tasks, comments, attachments.
  - View models with robust debug logging.
- UI:
  - Main NavigationSplitView (Projects → Tasks → Detail).
  - Menu bar popover and Settings window.
  - Error and loading states.

## The Problem
- App shows “Failed to load projects” with error “A server with the specified hostname could not be found.”
- Root cause suspected: App Sandbox network entitlement not applied at runtime.

## Actions Taken
1. Created entitlements file:
   - `ClientFlow/ClientFlow/ClientFlow.entitlements`
   - Contains:
     - `com.apple.security.app-sandbox = true`
     - `com.apple.security.network.client = true`

2. Added runtime entitlement diagnostic:
   - On app launch (Debug), logs entitlements from code signature
   - Located in `ClientFlowApp.swift` init() method
   - Checks for `com.apple.security.app-sandbox` and `com.apple.security.network.client`

## Current Status
- ✅ Entitlements file exists at `ClientFlow/ClientFlow/ClientFlow.entitlements`
- ✅ Runtime entitlement diagnostic code added
- ⚠️ **CRITICAL**: Entitlements file may not be linked in Xcode project
- ⚠️ Error: "A server with the specified hostname could not be found" (DNS resolution failure)

## Next Steps to Fix

### 1. Verify Entitlements are Linked in Xcode
**Manual Check Required:**
1. Open Xcode project
2. Select the `ClientFlow` target
3. Go to "Signing & Capabilities" tab
4. Verify "App Sandbox" capability is enabled
5. Under App Sandbox, verify "Outgoing Connections (Client)" is checked
6. In "Build Settings", search for "Code Signing Entitlements"
7. Verify it points to: `ClientFlow/ClientFlow.entitlements`

**If entitlements are NOT linked:**
- In Xcode: Target → Build Settings → Search "Code Signing Entitlements"
- Set value to: `ClientFlow/ClientFlow.entitlements`
- Or add manually in project.pbxproj (complex, not recommended)

### 2. Additional Diagnostic Steps

#### A. Test DNS Resolution
Add this diagnostic to `APIClient.swift` init():
```swift
#if DEBUG
// Test DNS resolution
let host = "app.noteware.dev"
let hostRef = CFHostCreateWithName(nil, host as CFString).takeRetainedValue()
CFHostStartInfoResolution(hostRef, .addresses, nil)
var resolved = false
if let addresses = CFHostGetAddressing(hostRef, &resolved)?.takeUnretainedValue() as? [Data] {
    print("[APIClient] DNS Resolution: \(host) resolved to \(addresses.count) addresses")
} else {
    print("[APIClient] DNS Resolution: FAILED for \(host)")
}
#endif
```

#### B. Test Basic Network Connectivity
Add a simple connectivity test before making API calls:
```swift
// In APIClient init or first request
let testURL = URL(string: "https://www.apple.com")!
let testTask = session.dataTask(with: URLRequest(url: testURL)) { data, response, error in
    if let error = error {
        print("[APIClient] Basic connectivity test FAILED: \(error)")
    } else {
        print("[APIClient] Basic connectivity test PASSED")
    }
}
testTask.resume()
```

#### C. Check URLSession Configuration
Current config uses `URLSessionConfiguration.default` which should work, but try:
- Using `URLSessionConfiguration.ephemeral` (no caching)
- Explicitly setting `allowsCellularAccess = true`
- Setting `httpShouldUsePipelining = false`

### 3. Alternative: Temporary Workaround (Development Only)
If sandbox is causing issues during development:
1. **Temporarily disable App Sandbox** (NOT for production):
   - Set `com.apple.security.app-sandbox = false` in entitlements
   - Test if network works
   - If it works, the issue is definitely sandbox-related
   - **Remember to re-enable before release!**

### 4. Check System-Level Issues
- Firewall settings (System Settings → Network → Firewall)
- VPN or proxy interference
- DNS server issues (try `nslookup app.noteware.dev` in Terminal)
- Corporate network restrictions

### 5. Enhanced Error Logging
The current error handling in `APIClient.swift` logs URLError codes. Check console for:
- `URLError.cannotFindHost` (-1003)
- `URLError.cannotConnectToHost` (-1004)
- `URLError.dnsLookupFailed` (-1006)
- `URLError.notConnectedToInternet` (-1009)

### 6. Verify Code Signing
Even in Debug builds, entitlements must be properly signed:
- Check Xcode console for code signing warnings
- Verify the app is signed (even with ad-hoc signing)
- Try cleaning build folder (Cmd+Shift+K) and rebuilding

## Expected Console Output (When Working)
When entitlements are properly configured, you should see:
```
[Entitlements] App Sandbox: true, Network Client: true
[APIClient] Making GET request to: /projects
[APIClient] Starting network request...
[APIClient] Network request completed
[APIClient] Response status: 200
```

## If Still Not Working
1. Check Xcode console for entitlement-related errors
2. Verify the built app's entitlements: `codesign -d --entitlements - /path/to/ClientFlow.app`
3. Test with a simple curl command: `curl https://app.noteware.dev/api/agent/health`
4. Consider using Network Link Conditioner to test network scenarios
5. Check if Little Snitch or similar firewall software is blocking connections
