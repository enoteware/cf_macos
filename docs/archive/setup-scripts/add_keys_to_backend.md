# How to Add API Keys to Backend

## Generated Keys

**API Key:** `8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925`  
**User ID:** `504E672A-71C6-4383-AC96-6787DB0F930E`

## Option 1: Add to Environment Variables (Recommended for Development)

If your backend uses environment variables to validate API keys:

1. **Find your backend deployment** (likely Vercel, Railway, or similar)
   - Go to your project settings
   - Find "Environment Variables" or "Secrets"
   - Add or update:
     - `AGENT_API_KEY` = `fb1e8a1f028cecf6e9d26cb0a379572b813faa99958701affa1bad4bc5298786`

2. **For local development:**
   ```bash
   # In your backend project (.env.local or .env)
   AGENT_API_KEY=8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925
   ```

3. **Restart your backend server** after adding the environment variable

## Option 2: Add to Database

If your backend stores API keys in a database table:

### Using Neon CLI (if using Neon database):

```bash
# First, find your project
neonctl projects list

# Get connection string
neonctl connection-string <project-id> --database-name <db-name>

# Then connect and run SQL:
psql "<connection-string>"
```

### SQL to add keys (example - adjust table/column names):

```sql
-- Example: If you have an api_keys table
INSERT INTO api_keys (key, user_id, created_at, is_active)
VALUES (
  'fb1e8a1f028cecf6e9d26cb0a379572b813faa99958701affa1bad4bc5298786',
  '504E672A-71C6-4383-AC96-6787DB0F930E',
  NOW(),
  true
);

-- Or if keys are stored in environment/config table:
INSERT INTO config (key, value)
VALUES ('AGENT_API_KEY', 'fb1e8a1f028cecf6e9d26cb0a379572b813faa99958701affa1bad4bc5298786');
```

## Option 3: Check Backend Code

The backend is likely at `invoices-nextjs/app/api/agent/` based on the PRD.

Look for:
- Middleware that validates `x-agent-key` header
- Environment variable `AGENT_API_KEY` usage
- Database tables storing API keys
- Configuration files

## Testing

After adding keys, test the connection:

```bash
curl -H "x-agent-key: 8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925" \
     -H "x-user-id: 504E672A-71C6-4383-AC96-6787DB0F930E" \
     https://app.noteware.dev/api/agent/health
```

You should get a successful response instead of "Unauthorized".
