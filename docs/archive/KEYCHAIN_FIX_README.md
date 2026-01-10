# Keychain Error -34018 Fix

## Problem
ClientFlow was failing to save API credentials to macOS Keychain with error:
```
Failed to save credentials: Keychain operation failed with status: -34018
```

Error -34018 (`errSecInteractionNotAllowed`) occurs when:
- The app tries to access Keychain items requiring user interaction
- The app is sandboxed but lacks proper Keychain entitlements
- Access control settings are incompatible with sandboxed environment

## Root Cause
The original `AuthManager.storeInKeychain()` method used:
- `SecAccessControlCreateWithFlags()` with `kSecAttrAccessibleAfterFirstUnlock`
- Complex access control that conflicts with sandboxed app restrictions
- Missing Keychain access group entitlements

## Solution Applied

### 1. Simplified Keychain Storage
**File:** `ClientFlow/ClientFlow/Services/AuthManager.swift`

Replaced complex access control with simpler, sandboxed-app-compatible storage:

```swift
// OLD: Complex access control (caused -34018)
let accessControl = SecAccessControlCreateWithFlags(
    kCFAllocatorDefault,
    kSecAttrAccessibleAfterFirstUnlock,  // Problematic for sandboxed apps
    [],
    &accessError
)

// NEW: Simple storage with fallback
let query: [String: Any] = [
    kSecClass: kSecClassGenericPassword,
    kSecAttrService: serviceName,
    kSecAttrAccount: account,
    kSecValueData: data,
    kSecAttrAccessible: kSecAttrAccessibleWhenUnlocked,  // Sandboxed-app friendly
    kSecAttrSynchronizable: false
]
```

### 2. Added Fallback Mechanism
If the primary storage method fails with -34018, the code now falls back to minimal attributes:

```swift
if status == errSecInteractionNotAllowed || status == -34018 {
    let fallbackQuery: [String: Any] = [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: serviceName,
        kSecAttrAccount: account,
        kSecValueData: data,
        kSecAttrSynchronizable: false  // Minimal attributes only
    ]
}
```

### 3. Added Keychain Entitlements
**File:** `ClientFlow/ClientFlow/ClientFlow.entitlements`

Added Keychain access group entitlement:
```xml
<key>keychain-access-groups</key>
<array>
    <string>com.clientflow.api</string>
</array>
```

## Testing the Fix

### Build Verification
```bash
cd ClientFlow
xcodebuild -scheme ClientFlow -configuration Debug build
```
✅ Build succeeds without errors

### Runtime Testing
1. Launch ClientFlow app
2. Open Settings (Cmd+,)
3. Enter API Key and User ID
4. Click "Test Connection"
5. Verify credentials are saved without -34018 error

### Monitoring
Use the log monitoring system to verify:
```bash
./monitor_logs.sh
```
Look for successful Keychain operations:
```
[INFO] [AuthManager] Successfully stored credentials using fallback method
```

## Keychain Accessibility Options

For sandboxed macOS apps, use these accessibility constants:

| Constant | Description | Sandboxed App Compatible |
|----------|-------------|--------------------------|
| `kSecAttrAccessibleWhenUnlocked` | Available when device unlocked | ✅ Recommended |
| `kSecAttrAccessibleAfterFirstUnlock` | Available after first unlock | ⚠️ May cause -34018 |
| `kSecAttrAccessibleAlways` | Always available | ❌ Not recommended |

## Alternative Solutions (If Issues Persist)

### Option 1: UserDefaults with Encryption
Store credentials in UserDefaults with basic encryption:

```swift
// Store encrypted credentials in UserDefaults
let encrypted = try encryptCredentials(apiKey, userId)
UserDefaults.standard.set(encrypted, forKey: "credentials")
```

### Option 2: File-based Storage
Store in app's Application Support directory:

```swift
let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
let credentialsURL = appSupport.appendingPathComponent("credentials.enc")
try encryptedData.write(to: credentialsURL)
```

### Option 3: Keychain Sharing
Request Keychain sharing entitlement from Apple (requires app review).

## Prevention

To avoid similar Keychain issues in the future:

1. **Test on clean macOS install** - Keychain behavior varies
2. **Use minimal attributes** - Only specify what's absolutely needed
3. **Implement fallbacks** - Have backup storage methods
4. **Monitor logs** - Use `./monitor_logs.sh` to catch Keychain errors early
5. **Check entitlements** - Ensure Keychain access groups are properly configured

## Verification Commands

```bash
# Monitor for Keychain operations
./monitor_logs.sh | grep -i keychain

# Check current credentials
./monitor_logs.sh current | grep "AuthManager"

# Test Keychain access
security find-generic-password -s "com.clientflow.api" -a "agent_api_key"
```

This fix ensures ClientFlow can reliably store API credentials in sandboxed environments while maintaining security and compatibility.