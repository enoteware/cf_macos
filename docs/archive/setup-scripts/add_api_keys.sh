#!/bin/bash

# Script to help add API keys to backend
# Generated keys:
API_KEY="8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925"
USER_ID="504E672A-71C6-4383-AC96-6787DB0F930E"

echo "🔑 API Key Setup Helper"
echo "======================="
echo ""
echo "Generated Keys:"
echo "  API Key: $API_KEY"
echo "  User ID: $USER_ID"
echo ""
echo "Choose how to add keys:"
echo ""
echo "1. Add to Vercel/Railway Environment Variables"
echo "2. Add to local .env file"
echo "3. Add to Neon Database (SQL)"
echo "4. Test connection"
echo ""
read -p "Enter choice (1-4): " choice

case $choice in
  1)
    echo ""
    echo "📝 Add to Vercel:"
    echo "   1. Go to: https://vercel.com/your-project/settings/environment-variables"
    echo "   2. Add variable:"
    echo "      Key: AGENT_API_KEY"
    echo "      Value: $API_KEY"
    echo "   3. Redeploy your app"
    echo ""
    echo "📝 Add to Railway:"
    echo "   1. Go to your project → Variables"
    echo "   2. Add: AGENT_API_KEY=$API_KEY"
    echo "   3. Redeploy"
    ;;
  2)
    echo ""
    read -p "Enter path to .env file (or press Enter for ./backend/.env.local): " env_path
    env_path=${env_path:-./backend/.env.local}
    
    if [ -f "$env_path" ]; then
      if grep -q "AGENT_API_KEY" "$env_path"; then
        echo "⚠️  AGENT_API_KEY already exists. Updating..."
        sed -i.bak "s/AGENT_API_KEY=.*/AGENT_API_KEY=$API_KEY/" "$env_path"
      else
        echo "Adding AGENT_API_KEY to $env_path"
        echo "AGENT_API_KEY=$API_KEY" >> "$env_path"
      fi
      echo "✅ Added to $env_path"
      echo "   Restart your backend server"
    else
      echo "❌ File not found: $env_path"
      echo "   Creating it now..."
      echo "AGENT_API_KEY=$API_KEY" > "$env_path"
      echo "✅ Created $env_path"
    fi
    ;;
  3)
    echo ""
    echo "📝 To add to Neon Database:"
    echo ""
    echo "1. Get your project ID:"
    echo "   neonctl projects list"
    echo ""
    echo "2. Get connection string:"
    echo "   neonctl connection-string <project-id> --database-name <db-name>"
    echo ""
    echo "3. Run SQL (adjust table/column names):"
    echo ""
    echo "   -- Option A: If you have api_keys table"
    echo "   INSERT INTO api_keys (key, user_id, created_at, is_active)"
    echo "   VALUES ('$API_KEY', '$USER_ID', NOW(), true);"
    echo ""
    echo "   -- Option B: If keys are in config table"
    echo "   INSERT INTO config (key, value, updated_at)"
    echo "   VALUES ('AGENT_API_KEY', '$API_KEY', NOW())"
    echo "   ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value;"
    echo ""
    echo "   -- Option C: Update existing key"
    echo "   UPDATE settings SET value = '$API_KEY' WHERE key = 'AGENT_API_KEY';"
    echo ""
    ;;
  4)
    echo ""
    echo "🧪 Testing connection..."
    response=$(curl -s -w "\n%{http_code}" \
      -H "x-agent-key: $API_KEY" \
      -H "x-user-id: $USER_ID" \
      https://app.noteware.dev/api/agent/health)
    
    http_code=$(echo "$response" | tail -n1)
    body=$(echo "$response" | head -n-1)
    
    if [ "$http_code" = "200" ]; then
      echo "✅ Connection successful!"
      echo "Response: $body"
    else
      echo "❌ Connection failed (HTTP $http_code)"
      echo "Response: $body"
      echo ""
      echo "⚠️  Keys may not be registered in backend yet"
    fi
    ;;
  *)
    echo "Invalid choice"
    ;;
esac

echo ""
echo "💡 Tip: After adding keys, test with:"
echo "   curl -H 'x-agent-key: $API_KEY' -H 'x-user-id: $USER_ID' https://app.noteware.dev/api/agent/health"
