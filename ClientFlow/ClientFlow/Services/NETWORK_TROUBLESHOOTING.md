# Network Connection Troubleshooting

## Quick Fix Steps

### 1. Check Your Entitlements File

The most common issue is **missing network entitlements**. 

1. Open your project in Xcode
2. Select your app target
3. Go to "Signing & Capabilities"
4. Make sure you have **App Sandbox** enabled with these checkboxes:
   - ✅ **Outgoing Connections (Client)**
   - ✅ **Incoming Connections (Server)** (optional, but doesn't hurt)

Or edit your `.entitlements` file directly:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <true/>
    <key>com.apple.security.network.client</key>
    <true/>
</dict>
</plist>
```

### 2. Run the Diagnostics Tool

I've added a comprehensive diagnostics tool that will tell us exactly what's wrong:

1. Build and run your app
2. Go to **Settings** (⌘,)
3. Scroll down to **"Diagnostics"** section
4. Click **"Run Network Diagnostics"**
5. Click **"View Logs"**
6. Share the log file with me

The diagnostics will check:
- ✅ Internet connectivity
- ✅ DNS resolution
- ✅ Network reachability
- ✅ TCP socket connections
- ✅ URLSession connectivity
- ✅ App Sandbox status and entitlements
- ✅ Proxy settings

### 3. Check the Log Output

After running diagnostics, look for these key indicators:

**Good signs:**
```
✅ Internet is available
✅ DNS resolved app.noteware.dev to X address(es)
✅ TCP connection established successfully
✅ Network Client Entitlement: PRESENT
```

**Bad signs:**
```
❌ Network Client Entitlement: MISSING
   → This is likely the problem!
   → Add 'com.apple.security.network.client = true' to your entitlements
```

## Common Issues and Solutions

### Issue 1: Missing Network Entitlement
**Symptom**: "Cannot find host" or "DNS lookup failed"
**Solution**: Add `com.apple.security.network.client` entitlement (see step 1 above)

### Issue 2: Keychain Password Prompts
**Symptom**: macOS asks for password every time app launches
**Solutions**:
1. **One-time fix**: Grant access in Keychain Access app
   - Open Keychain Access
   - Search for "com.clientflow.api"
   - Right-click → Get Info
   - Go to "Access Control" tab
   - Select "Allow all applications to access this item"
   
2. **Code fix** (already applied): The updated `AuthManager` should prevent this
   
3. **Nuclear option**: Use UserDefaults instead of Keychain for development
   - Less secure but no password prompts
   - Let me know if you want this version

### Issue 3: Firewall or VPN Blocking
**Symptom**: DNS works but TCP connection fails
**Solution**: 
- Check System Settings → Network → Firewall
- Temporarily disable VPN if you're using one
- Add ClientFlow to firewall exceptions

### Issue 4: Proxy Configuration
**Symptom**: Connection hangs or times out
**Solution**: Check System Settings → Network → Advanced → Proxies

## Testing Without the Server

If you want to test that networking works in general:

```swift
// Add this to your SettingsView or create a test button
Task {
    let url = URL(string: "https://api.github.com")!
    let (data, _) = try await URLSession.shared.data(from: url)
    print("✅ Networking works! Got \(data.count) bytes from GitHub")
}
```

If this works but your API doesn't, the issue is specific to your API host.
If this doesn't work, networking is completely blocked.

## Next Steps

1. **Run diagnostics** and share the logs with me
2. **Check your entitlements file** - this is the most likely culprit
3. **Try the GitHub test** to verify networking works at all
4. **Check Keychain Access** if still getting password prompts

## Debugging Commands

You can also test from Terminal:

```bash
# Test DNS
nslookup app.noteware.dev

# Test connection
curl -v https://app.noteware.dev

# Test with specific DNS
curl -v https://app.noteware.dev --dns-servers 8.8.8.8

# Check if port is accessible
nc -zv app.noteware.dev 443
```

If these work in Terminal but not in your app, it's definitely an entitlements/sandbox issue.
