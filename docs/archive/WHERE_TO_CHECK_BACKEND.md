# Where to Check Backend Code for API Key Validation

## Backend Location

Based on your PRD, the backend code is at:
- **Path:** `invoices-nextjs/app/api/agent/` (or `../invoi/app/api/agent/` if that's your repo name)

## Files to Check

### 1. Middleware/Auth Files

Look for these files in your backend:

```
invoices-nextjs/
├── app/
│   └── api/
│       └── agent/
│           ├── route.ts (or route.js)
│           ├── middleware.ts
│           └── [endpoint]/
│               └── route.ts
├── lib/
│   ├── auth.ts (or auth.js)
│   └── middleware.ts
└── middleware.ts (root level)
```

### 2. Search for These Patterns

In your backend codebase, search for:

```bash
# From your backend repo root
grep -r "x-agent-key" .
grep -r "AGENT_API_KEY" .
grep -r "agent.*key" . -i
```

### 3. Common Locations

**Next.js API Routes:**
- `app/api/agent/route.ts` - Main agent API route
- `app/api/agent/[endpoint]/route.ts` - Individual endpoints
- `middleware.ts` - Global middleware (if using Next.js middleware)

**Auth/Middleware Files:**
- `lib/auth.ts` or `lib/middleware.ts` - Authentication logic
- `lib/api-auth.ts` - API-specific auth
- `utils/auth.ts` - Auth utilities

### 4. What to Look For

The validation code will likely look like:

```typescript
// Example: Environment variable check
const apiKey = req.headers['x-agent-key'];
if (apiKey !== process.env.AGENT_API_KEY) {
  return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
}

// OR: Database check
const validKey = await db.query(
  'SELECT * FROM api_keys WHERE key = $1 AND is_active = true',
  [apiKey]
);
if (!validKey) {
  return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
}
```

## Quick Check Commands

```bash
# Navigate to your backend repo
cd ../invoi  # or wherever your backend is

# Find files that validate API keys
grep -r "x-agent-key" app/ lib/ middleware.ts 2>/dev/null
grep -r "AGENT_API_KEY" . 2>/dev/null

# Check environment variable usage
grep -r "process.env.AGENT_API_KEY" . 2>/dev/null

# Check database queries for API keys
grep -r "api_keys\|apiKeys" . -i 2>/dev/null
```

## If Using Environment Variables

If your backend only checks `process.env.AGENT_API_KEY`, you need to add it to:

1. **Vercel (Production):**
   - Go to: https://vercel.com/your-project/settings/environment-variables
   - Add: `AGENT_API_KEY` = `fb1e8a1f028cecf6e9d26cb0a379572b813faa99958701affa1bad4bc5298786`
   - Redeploy

2. **Local Development (.env.local):**
   ```bash
   echo "AGENT_API_KEY=fb1e8a1f028cecf6e9d26cb0a379572b813faa99958701affa1bad4bc5298786" >> .env.local
   ```

## If Using Database

If your backend queries the `api_keys` table (which we just created), you're all set! The keys are already in Neon.

## Next Steps

1. Find the validation code in your backend
2. Check if it uses environment variables or database
3. Add the key accordingly (env var or it's already in DB)
4. Test the connection
