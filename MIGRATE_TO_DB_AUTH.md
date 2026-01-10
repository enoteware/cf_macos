# Migrating API Keys from Vercel Env Vars to Neon Database

## ✅ What We've Done

1. **Updated `validateAgentRequest()` function** in `../invoi/invoices-nextjs/app/api/agent/utils.ts`:
   - Now queries Neon `api_keys` table instead of `process.env.AGENT_API_KEY`
   - Falls back to env var for backward compatibility during migration
   - Validates that keys are active (`is_active = true`)

2. **Updated all API route handlers** to use `await validateAgentRequest(req)` (async)

## 📋 Next Steps

### Step 1: Create `api_keys` Table in Neon

Run this SQL in your Neon database:

```sql
-- Create api_keys table
CREATE TABLE IF NOT EXISTS api_keys (
  id SERIAL PRIMARY KEY,
  key VARCHAR(255) NOT NULL UNIQUE,
  user_id VARCHAR(255),
  description TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create index for faster lookups
CREATE INDEX IF NOT EXISTS idx_api_keys_key ON api_keys(key);
CREATE INDEX IF NOT EXISTS idx_api_keys_user_id ON api_keys(user_id);
CREATE INDEX IF NOT EXISTS idx_api_keys_active ON api_keys(is_active) WHERE is_active = true;
```

### Step 2: Insert Current API Key

Insert your current API key into the database:

```sql
INSERT INTO api_keys (key, user_id, description, is_active)
VALUES (
  '8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925',
  '504E672A-71C6-4383-AC96-6787DB0F930E',
  'ClientFlow macOS App - Production Key',
  true
)
ON CONFLICT (key) DO UPDATE
SET user_id = EXCLUDED.user_id,
    description = EXCLUDED.description,
    updated_at = CURRENT_TIMESTAMP;
```

### Step 3: Verify the Migration

Test the API to ensure database-backed auth works:

```bash
curl -H "x-agent-key: 8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925" \
     -H "x-user-id: 504E672A-71C6-4383-AC96-6787DB0F930E" \
     "https://app.noteware.dev/api/agent/health"
```

Should return `{"success": true, ...}`

### Step 4: (Optional) Remove Vercel Env Var

Once you've verified database auth works, you can:
1. Remove `AGENT_API_KEY` from Vercel environment variables
2. The system will now rely entirely on the database

## 🔄 How It Works Now

**New Flow:**
```
ClientFlow App → API Request
                ↓
         Backend checks Neon api_keys table
         ↓
         Validates: key exists AND is_active = true
         ↓
         Returns: authorized or unauthorized
```

**Fallback (during migration):**
- If database query fails (table doesn't exist), falls back to `process.env.AGENT_API_KEY`
- This allows zero-downtime migration

## 🎯 Benefits

1. **Per-user keys** - Each user can have multiple API keys
2. **Key rotation** - Revoke/regenerate keys without redeploying
3. **Audit trail** - Track when keys were created, last used, etc.
4. **Better security** - Keys stored in database with proper indexing
5. **StackAuth integration** - Keys linked to user_id from StackAuth

## 📝 Future Enhancements

- Add `last_used_at` timestamp to track key usage
- Add `expires_at` for temporary keys
- Add `rate_limit_profile` per key
- Add key scopes/permissions
- Web UI for key management
