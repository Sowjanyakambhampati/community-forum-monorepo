-- Fix UUID Extension Issue
-- Migration: 000_fix_uuid_extension
-- Description: Ensure uuid-ossp extension is properly installed

-- Drop and recreate the extension to ensure it's in the public schema
DROP EXTENSION IF EXISTS "uuid-ossp" CASCADE;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp" SCHEMA public;

-- Verify the function is now available
DO $$
BEGIN
    -- Test that uuid_generate_v4() works
    PERFORM uuid_generate_v4();
    RAISE NOTICE 'UUID extension successfully configured';
EXCEPTION WHEN OTHERS THEN
    RAISE EXCEPTION 'UUID extension not working properly: %', SQLERRM;
END $$;

-- Also ensure pgcrypto is available (used for secure random values)
CREATE EXTENSION IF NOT EXISTS "pgcrypto" SCHEMA public;

-- Verify
COMMENT ON EXTENSION "uuid-ossp" IS 'Generate universally unique identifiers (UUIDs)';
