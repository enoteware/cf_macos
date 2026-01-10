# Backend Auth Simplification - Remove x-user-id Header Requirement

## Current State

The Agent API currently requires both headers:
- `x-agent-key`: API key (64-char hex string)
- `x-user-id`: StackAuth user ID

## Problem

This is redundant because:
- The `api_keys` table already links each API key to a `user_id`
- When we validate the API key, we can get the `user_id` from the database
- Requiring both makes the macOS app UX worse (users must copy two values)
- It's error-prone (users could send mismatched key/user_id pairs)

## Solution: API Key Only Authentication

**Change the backend to only require `x-agent-key` header.**

The backend should:
1. Look up the API key in the `api_keys` table
2. Get the `user_id` from that database row
3. Use that `user_id` for all operations (rate limiting, data filtering, etc.)
4. Make `x-user-id` header optional (or remove it entirely)

## What Needs to Change

### File: `app/api/agent/utils.ts` (or wherever `validateAgentRequest()` is)

**Current behavior:**
- Reads `x-agent-key` and `x-user-id` from headers
- Validates key exists in database
- Uses header `user_id` for operations

**New behavior:**
- Only reads `x-agent-key` from headers
- Validates key exists in database AND is active
- Returns the `user_id` from the database row
- Uses database `user_id` for all operations

**Example implementation:**

```typescript
// Before
export async function validateAgentRequest(req: Request) {
  const apiKey = req.headers.get('x-agent-key');
  const userId = req.headers.get('x-user-id');
  
  if (!apiKey || !userId) {
    return { valid: false, error: 'Missing headers' };
  }
  
  const keyRecord = await db.query(
    'SELECT * FROM api_keys WHERE key = $1 AND is_active = true',
    [apiKey]
  );
  
  if (!keyRecord) {
    return { valid: false, error: 'Invalid key' };
  }
  
  // Uses userId from header
  return { valid: true, userId, apiKey };
}

// After
export async function validateAgentRequest(req: Request) {
  const apiKey = req.headers.get('x-agent-key');
  
  if (!apiKey) {
    return { valid: false, error: 'Missing x-agent-key header' };
  }
  
  const keyRecord = await db.query(
    'SELECT user_id, key, is_active FROM api_keys WHERE key = $1 AND is_active = true',
    [apiKey]
  );
  
  if (!keyRecord || !keyRecord.rows[0]) {
    return { valid: false, error: 'Invalid or inactive API key' };
  }
  
  const { user_id, key } = keyRecord.rows[0];
  
  // Uses userId from database, not header
  return { valid: true, userId: user_id, apiKey: key };
}
```

### Update All Route Handlers

All route handlers that use `validateAgentRequest()` will automatically get the correct `user_id` from the database. No changes needed to individual routes - they'll just use the returned `userId` from validation.

### Optional: Make x-user-id Header Optional (Backward Compatibility)

If you want to support both old and new clients during a transition period:

```typescript
export async function validateAgentRequest(req: Request) {
  const apiKey = req.headers.get('x-agent-key');
  const headerUserId = req.headers.get('x-user-id'); // Optional, for backward compat
  
  if (!apiKey) {
    return { valid: false, error: 'Missing x-agent-key header' };
  }
  
  const keyRecord = await db.query(
    'SELECT user_id, key, is_active FROM api_keys WHERE key = $1 AND is_active = true',
    [apiKey]
  );
  
  if (!keyRecord || !keyRecord.rows[0]) {
    return { valid: false, error: 'Invalid or inactive API key' };
  }
  
  const { user_id } = keyRecord.rows[0];
  
  // If header user_id is provided, validate it matches database
  if (headerUserId && headerUserId !== user_id) {
    return { valid: false, error: 'User ID mismatch' };
  }
  
  // Always use database user_id
  return { valid: true, userId: user_id, apiKey };
}
```

## Benefits

1. **Simpler UX**: Users only need to copy one value (API key)
2. **More Secure**: Can't send mismatched key/user_id pairs
3. **Less Error-Prone**: One less value to manage
4. **Cleaner Code**: Simpler authentication flow
5. **Single Source of Truth**: User ID comes from database, not user input

## Testing

After implementation, test:

```bash
# Should work (only API key)
curl -H "x-agent-key: <your-key>" \
     "https://app.noteware.dev/api/agent/health"

# Should also work (backward compat if you keep header optional)
curl -H "x-agent-key: <your-key>" \
     -H "x-user-id: <user-id>" \
     "https://app.noteware.dev/api/agent/health"

# Should fail (no API key)
curl "https://app.noteware.dev/api/agent/health"
```

## macOS App Impact

Once this is done, the macOS app will:
- Only ask for API key (remove User ID field)
- Only store API key in Keychain
- Only send `x-agent-key` header
- Much simpler onboarding flow

## Files to Update

1. `app/api/agent/utils.ts` - Update `validateAgentRequest()` function
2. Any middleware that validates these headers
3. Update API documentation to reflect new requirements

## Questions?

- Should we keep `x-user-id` as optional for backward compatibility?
- Do any rate limiting or logging systems depend on the header?
- Any other places that read `x-user-id` header that need updating?

Let me know when this is done and I'll update the macOS app to match! 🚀
