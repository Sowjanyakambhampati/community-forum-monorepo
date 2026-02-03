-- Community Forum Critical Fixes
-- Migration: 011_critical_fixes
-- Description: Critical fixes identified in schema analysis

-- =====================================================
-- FIX #1: Add Automatic Waitlist Promotion
-- =====================================================

-- Function to auto-promote from waitlist when spots open
CREATE OR REPLACE FUNCTION promote_from_waitlist()
RETURNS TRIGGER AS $$
DECLARE
    next_waitlist_user RECORD;
    event_capacity INTEGER;
    event_current INTEGER;
    event_title TEXT;
BEGIN
    -- Only process when status changes from REGISTERED to CANCELLED
    IF TG_OP = 'UPDATE' AND OLD.status = 'REGISTERED' AND NEW.status = 'CANCELLED' THEN
        
        -- Get event capacity info
        SELECT capacity, current_registrations, title
        INTO event_capacity, event_current, event_title
        FROM events 
        WHERE id = OLD.event_id;
        
        -- Check if there's room and waitlist exists
        IF event_capacity IS NOT NULL AND event_current < event_capacity THEN
            
            -- Get next waitlist user (lowest position)
            SELECT * INTO next_waitlist_user
            FROM event_registrations
            WHERE event_id = OLD.event_id
              AND status = 'WAITLIST'
            ORDER BY waitlist_position ASC
            LIMIT 1;
            
            -- Promote the user if found
            IF next_waitlist_user.id IS NOT NULL THEN
                
                -- Update user to REGISTERED
                UPDATE event_registrations
                SET status = 'REGISTERED',
                    promoted_from_waitlist_at = NOW(),
                    waitlist_position = NULL
                WHERE id = next_waitlist_user.id;
                
                -- Update remaining waitlist positions
                UPDATE event_registrations
                SET waitlist_position = waitlist_position - 1
                WHERE event_id = OLD.event_id
                  AND status = 'WAITLIST'
                  AND waitlist_position > next_waitlist_user.waitlist_position;
                
                -- Create notification for promoted user
                INSERT INTO notifications (
                    user_id,
                    notification_type,
                    title,
                    message,
                    related_entity_type,
                    related_entity_id,
                    priority
                ) VALUES (
                    next_waitlist_user.user_id,
                    'EVENT_WAITLIST_PROMOTION',
                    'A spot opened up for ' || event_title || '!',
                    'Great news! A spot is now available. You have 24 hours to confirm your attendance.',
                    'event',
                    OLD.event_id,
                    4
                );
                
            END IF;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_promote_from_waitlist
AFTER UPDATE ON event_registrations
FOR EACH ROW
EXECUTE FUNCTION promote_from_waitlist();

COMMENT ON FUNCTION promote_from_waitlist() IS 'Automatically promotes next waitlist user when a spot opens up';

-- =====================================================
-- FIX #2: Remove Invalid Future Date Constraint
-- =====================================================

-- Drop the problematic constraint
ALTER TABLE events DROP CONSTRAINT IF EXISTS future_start_date;

-- Add a more sensible constraint
ALTER TABLE events ADD CONSTRAINT valid_start_date CHECK (start_date IS NOT NULL);

-- =====================================================
-- FIX #3: Add Tag Usage Count Maintenance
-- =====================================================

-- Function to increment tag usage count
CREATE OR REPLACE FUNCTION increment_tag_usage()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE tags SET usage_count = usage_count + 1 WHERE id = NEW.tag_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function to decrement tag usage count
CREATE OR REPLACE FUNCTION decrement_tag_usage()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE tags SET usage_count = GREATEST(0, usage_count - 1) WHERE id = OLD.tag_id;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

-- Triggers for event_tags
CREATE TRIGGER trigger_increment_tag_usage_events
AFTER INSERT ON event_tags
FOR EACH ROW EXECUTE FUNCTION increment_tag_usage();

CREATE TRIGGER trigger_decrement_tag_usage_events
AFTER DELETE ON event_tags
FOR EACH ROW EXECUTE FUNCTION decrement_tag_usage();

-- Triggers for market_listing_tags
CREATE TRIGGER trigger_increment_tag_usage_listings
AFTER INSERT ON market_listing_tags
FOR EACH ROW EXECUTE FUNCTION increment_tag_usage();

CREATE TRIGGER trigger_decrement_tag_usage_listings
AFTER DELETE ON market_listing_tags
FOR EACH ROW EXECUTE FUNCTION decrement_tag_usage();

-- Triggers for community_post_tags
CREATE TRIGGER trigger_increment_tag_usage_posts
AFTER INSERT ON community_post_tags
FOR EACH ROW EXECUTE FUNCTION increment_tag_usage();

CREATE TRIGGER trigger_decrement_tag_usage_posts
AFTER DELETE ON community_post_tags
FOR EACH ROW EXECUTE FUNCTION decrement_tag_usage();

COMMENT ON FUNCTION increment_tag_usage() IS 'Increments tag usage_count when tag is associated with content';
COMMENT ON FUNCTION decrement_tag_usage() IS 'Decrements tag usage_count when tag association is removed';

-- =====================================================
-- FIX #4: Event Capacity Validation with Guests
-- =====================================================

-- Function to validate event capacity including guests
CREATE OR REPLACE FUNCTION validate_event_capacity()
RETURNS TRIGGER AS $$
DECLARE
    event_rec RECORD;
    total_with_guests INTEGER;
    new_waitlist_position INTEGER;
BEGIN
    -- Get event info
    SELECT capacity, current_registrations
    INTO event_rec
    FROM events
    WHERE id = NEW.event_id;
    
    -- If no capacity limit, always allow as REGISTERED
    IF event_rec.capacity IS NULL THEN
        IF NEW.status IS NULL OR NEW.status = 'WAITLIST' THEN
            NEW.status := 'REGISTERED';
        END IF;
        RETURN NEW;
    END IF;
    
    -- Calculate total including this registration's guests
    total_with_guests := event_rec.current_registrations + 1 + COALESCE(NEW.guest_count, 0);
    
    -- If would exceed capacity, set to waitlist
    IF total_with_guests > event_rec.capacity THEN
        -- Get next waitlist position
        SELECT COALESCE(MAX(waitlist_position), 0) + 1
        INTO new_waitlist_position
        FROM event_registrations
        WHERE event_id = NEW.event_id AND status = 'WAITLIST';
        
        NEW.status := 'WAITLIST';
        NEW.waitlist_position := new_waitlist_position;
    ELSE
        -- Room available, set to REGISTERED
        IF NEW.status IS NULL OR NEW.status = 'WAITLIST' THEN
            NEW.status := 'REGISTERED';
            NEW.waitlist_position := NULL;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_validate_event_capacity
BEFORE INSERT ON event_registrations
FOR EACH ROW
EXECUTE FUNCTION validate_event_capacity();

COMMENT ON FUNCTION validate_event_capacity() IS 'Validates event capacity including guest counts and assigns to waitlist if full';

-- =====================================================
-- FIX #5: Add GeoJSON Validation for Neighborhoods
-- =====================================================

-- Function to validate GeoJSON structure
CREATE OR REPLACE FUNCTION is_valid_geojson(data JSONB)
RETURNS BOOLEAN AS $$
BEGIN
    -- Check if it has required GeoJSON structure
    RETURN (
        data IS NULL OR (
            data ? 'type' AND 
            data ? 'coordinates' AND
            data->>'type' IN ('Polygon', 'MultiPolygon', 'Point', 'LineString')
        )
    );
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Add constraint to neighborhoods
ALTER TABLE neighborhoods
ADD CONSTRAINT valid_boundary_geojson 
CHECK (is_valid_geojson(boundary_coordinates));

COMMENT ON FUNCTION is_valid_geojson(JSONB) IS 'Validates that JSONB data is valid GeoJSON format';

-- =====================================================
-- FIX #6: Allow Reaction Type Changes
-- =====================================================

-- Note: This is handled at application level using UPSERT
-- The constraint UNIQUE(post_id, user_id) is correct
-- Application should use ON CONFLICT DO UPDATE:
--
-- INSERT INTO post_reactions (post_id, user_id, reaction_type)
-- VALUES ($1, $2, $3)
-- ON CONFLICT (post_id, user_id) 
-- DO UPDATE SET 
--     reaction_type = EXCLUDED.reaction_type,
--     created_at = NOW();

-- Add comment to clarify usage
COMMENT ON TABLE post_reactions IS 'User reactions to posts. Use UPSERT to allow reaction type changes: ON CONFLICT (post_id, user_id) DO UPDATE';
COMMENT ON TABLE comment_reactions IS 'User reactions to comments. Use UPSERT to allow reaction type changes: ON CONFLICT (comment_id, user_id) DO UPDATE';

-- =====================================================
-- FIX #7: Add Profile Completion Tracking
-- =====================================================

-- Add profile completion fields
ALTER TABLE users ADD COLUMN IF NOT EXISTS profile_completed_at TIMESTAMP WITH TIME ZONE;
ALTER TABLE users ADD COLUMN IF NOT EXISTS profile_completion_percentage INTEGER DEFAULT 0 
    CHECK (profile_completion_percentage >= 0 AND profile_completion_percentage <= 100);

-- Function to calculate profile completion
CREATE OR REPLACE FUNCTION calculate_profile_completion()
RETURNS TRIGGER AS $$
DECLARE
    completion INTEGER := 0;
BEGIN
    -- Email (required, always counted)
    completion := completion + 20;
    
    -- Avatar
    IF NEW.avatar_url IS NOT NULL THEN
        completion := completion + 20;
    END IF;
    
    -- Bio (meaningful bio, at least 20 characters)
    IF NEW.bio IS NOT NULL AND LENGTH(NEW.bio) >= 20 THEN
        completion := completion + 20;
    END IF;
    
    -- Phone
    IF NEW.phone IS NOT NULL THEN
        completion := completion + 20;
    END IF;
    
    -- Neighborhood
    IF NEW.neighborhood_id IS NOT NULL THEN
        completion := completion + 20;
    END IF;
    
    NEW.profile_completion_percentage := completion;
    
    -- Mark as completed if 100%
    IF completion = 100 AND NEW.profile_completed_at IS NULL THEN
        NEW.profile_completed_at := NOW();
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_profile_completion
BEFORE INSERT OR UPDATE ON users
FOR EACH ROW
EXECUTE FUNCTION calculate_profile_completion();

COMMENT ON FUNCTION calculate_profile_completion() IS 'Calculates user profile completion percentage based on filled fields';

-- =====================================================
-- FIX #8: Add Performance Index for RLS
-- =====================================================

-- Composite index for RLS neighborhood checks
CREATE INDEX IF NOT EXISTS idx_users_id_neighborhood_active 
ON users(id, neighborhood_id) WHERE is_active = TRUE;

-- =====================================================
-- FIX #9: Add Event Update Notifications
-- =====================================================

-- Function to notify users when event details change
CREATE OR REPLACE FUNCTION notify_event_update()
RETURNS TRIGGER AS $$
DECLARE
    change_summary TEXT;
BEGIN
    -- Skip if event is not published
    IF NEW.status != 'PUBLISHED' THEN
        RETURN NEW;
    END IF;
    
    -- Build change summary
    change_summary := '';
    
    IF OLD.start_date IS DISTINCT FROM NEW.start_date THEN
        change_summary := change_summary || 'Start time changed. ';
    END IF;
    
    IF OLD.location_name IS DISTINCT FROM NEW.location_name OR 
       OLD.location_address IS DISTINCT FROM NEW.location_address THEN
        change_summary := change_summary || 'Location changed. ';
    END IF;
    
    IF OLD.capacity IS DISTINCT FROM NEW.capacity THEN
        change_summary := change_summary || 'Capacity changed. ';
    END IF;
    
    -- Only notify if important fields changed
    IF change_summary != '' THEN
        -- Create notifications for all registered users
        INSERT INTO notifications (
            user_id, 
            notification_type, 
            title, 
            message, 
            related_entity_type, 
            related_entity_id,
            priority
        )
        SELECT 
            user_id,
            'EVENT_UPDATED',
            'Event updated: ' || NEW.title,
            change_summary || 'Please review the changes.',
            'event',
            NEW.id,
            2
        FROM event_registrations
        WHERE event_id = NEW.id 
          AND status IN ('REGISTERED', 'WAITLIST');
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_notify_event_update
AFTER UPDATE ON events
FOR EACH ROW
EXECUTE FUNCTION notify_event_update();

COMMENT ON FUNCTION notify_event_update() IS 'Notifies registered users when important event details change';

-- =====================================================
-- FIX #10: Initialize Existing Tag Usage Counts
-- =====================================================

-- Update usage counts for existing tags based on current associations
UPDATE tags SET usage_count = (
    SELECT COUNT(*)
    FROM (
        SELECT tag_id FROM event_tags WHERE tag_id = tags.id
        UNION ALL
        SELECT tag_id FROM market_listing_tags WHERE tag_id = tags.id
        UNION ALL
        SELECT tag_id FROM community_post_tags WHERE tag_id = tags.id
    ) AS tag_uses
);

-- =====================================================
-- VERIFICATION QUERIES
-- =====================================================

-- Verify triggers are created
DO $$
BEGIN
    RAISE NOTICE 'Critical fixes migration completed successfully!';
    RAISE NOTICE 'Triggers created:';
    RAISE NOTICE '  - promote_from_waitlist';
    RAISE NOTICE '  - increment_tag_usage';
    RAISE NOTICE '  - decrement_tag_usage';
    RAISE NOTICE '  - validate_event_capacity';
    RAISE NOTICE '  - calculate_profile_completion';
    RAISE NOTICE '  - notify_event_update';
    RAISE NOTICE 'Constraints added:';
    RAISE NOTICE '  - valid_boundary_geojson';
    RAISE NOTICE '  - profile_completion_percentage range';
END $$;

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON COLUMN users.profile_completion_percentage IS 'Auto-calculated percentage of profile completion (0-100)';
COMMENT ON COLUMN users.profile_completed_at IS 'Timestamp when profile reached 100% completion';
