# How to Add API Keys to Neon Database

## Generated Keys

**API Key:** `8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925`  
**User ID:** `504E672A-71C6-4383-AC96-6787DB0F930E`

## Step 1: Find Your Neon Project

```bash
neonctl projects list
```

Note your project ID (looks like `ep-xxxxx-xxxxx`)

## Step 2: Find Your Database Schema

First, let's see what tables exist and how API keys are stored:

```bash
# Replace <project-id> and <db-name> with your values
neonctl sql <project-id> --database-name <db-name> --query "
SELECT table_name, column_name, data_type 
FROM information_schema.columns 
WHERE table_schema = 'public' 
AND (column_name LIKE '%key%' OR column_name LIKE '%api%' OR table_name LIKE '%config%' OR table_name LIKE '%setting%')
ORDER BY table_name, column_name;
"
```

This will show you tables/columns related to keys/config.

## Step 3: Add the Keys

Based on your schema, use one of these SQL commands:

### If you have an `api_keys` table:

```bash
neonctl sql <project-id> --database-name <db-name> --query "
INSERT INTO api_keys (key, user_id, created_at, is_active)
VALUES (
  'fb1e8a1f028cecf6e9d26cb0a379572b813faa99958701affa1bad4bc5298786',
  '504E672A-71C6-4383-AC96-6787DB0F930E',
  NOW(),
  true
);
"
```

### If keys are in a `config` or `settings` table:

```bash
neonctl sql <project-id> --database-name <db-name> --query "
INSERT INTO config (key, value, updated_at)
VALUES ('AGENT_API_KEY', 'fb1e8a1f028cecf6e9d26cb0a379572b813faa99958701affa1bad4bc5298786', NOW())
ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value, updated_at = NOW();
"
```

### If keys are stored with users:

```bash
neonctl sql <project-id> --database-name <db-name> --query "
UPDATE users 
SET api_key = 'fb1e8a1f028cecf6e9d26cb0a379572b813faa99958701affa1bad4bc5298786'
WHERE id = '504E672A-71C6-4383-AC96-6787DB0F930E' 
   OR user_id = '504E672A-71C6-4383-AC96-6787DB0F930E';
"
```

## Step 4: Test the Connection

After adding keys, test:

```bash
curl -H "x-agent-key: fb1e8a1f028cecf6e9d26cb0a379572b813faa99958701affa1bad4bc5298786" \
     -H "x-user-id: 504E672A-71C6-4383-AC96-6787DB0F930E" \
     https://app.noteware.dev/api/agent/health
```

## Alternative: Use Neon Console

1. Go to https://console.neon.tech
2. Select your project
3. Open SQL Editor
4. Run the appropriate SQL query from above

## Need Help Finding Your Schema?

Run this to see all tables:

```bash
neonctl sql <project-id> --database-name <db-name> --query "
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
ORDER BY table_name;
"
```
