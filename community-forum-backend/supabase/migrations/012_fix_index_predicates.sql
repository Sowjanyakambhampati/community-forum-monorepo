-- Fix Index Predicates with NOW()
-- Migration: 012_fix_index_predicates
-- Description: Remove NOW() from index predicates (not allowed - must be IMMUTABLE)

-- =====================================================
-- Fix Events Indexes
-- =====================================================

-- Drop the problematic index from 002_events_module.sql
DROP INDEX IF EXISTS idx_events_upcoming;

-- Create a simpler index that can still be used for upcoming events queries
-- The query planner will use this when filtering by start_date and status
CREATE INDEX idx_events_upcoming ON events(start_date, status) 
    WHERE status = 'PUBLISHED' AND deleted_at IS NULL;

-- Add comment explaining usage
COMMENT ON INDEX idx_events_upcoming IS 
    'Index for upcoming events. Use in queries with: WHERE start_date > NOW() AND status = ''PUBLISHED''';

-- =====================================================
-- VERIFICATION
-- =====================================================

DO $$
BEGIN
    RAISE NOTICE 'Index predicate fix applied successfully';
    RAISE NOTICE 'The index can now be used for upcoming events queries';
END $$;
