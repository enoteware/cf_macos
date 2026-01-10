-- SQL to add API keys to Invoi Neon database
-- Project: weathered-bread-97688648
-- Database: neondb

-- Option 1: Create api_keys table if it doesn't exist, then insert
CREATE TABLE IF NOT EXISTS api_keys (
  id SERIAL PRIMARY KEY,
  key VARCHAR(255) NOT NULL UNIQUE,
  user_id VARCHAR(255),
  description TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert the generated keys
INSERT INTO api_keys (key, user_id, description, is_active)
VALUES (
  '8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925',
  '504E672A-71C6-4383-AC96-6787DB0F930E',
  'ClientFlow macOS App - Development Key',
  true
)
ON CONFLICT (key) DO UPDATE
SET user_id = EXCLUDED.user_id,
    updated_at = CURRENT_TIMESTAMP;

-- Verify the insert
SELECT * FROM api_keys WHERE key = '8e938f1e329a3f27702476ce48cbfb5e04eb18c57286d78760806c8a5f14b925';
