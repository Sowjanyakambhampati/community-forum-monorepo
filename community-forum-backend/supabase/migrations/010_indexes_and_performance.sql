-- Community Forum Performance Optimization
-- Migration: 010_indexes_and_performance
-- Description: Additional indexes and performance optimizations

-- =====================================================
-- COMPOSITE INDEXES FOR COMMON QUERIES
-- =====================================================

-- Events: Filter by neighborhood, status, and date
CREATE INDEX idx_events_neighborhood_status_date ON events(neighborhood_id, status, start_date)
  WHERE deleted_at IS NULL;

-- Events: Filter by category and date
CREATE INDEX idx_events_category_date ON events(category_id, start_date)
  WHERE status = 'PUBLISHED' AND deleted_at IS NULL;

-- Market Listings: Filter by neighborhood, status, and category
CREATE INDEX idx_listings_neighborhood_category ON market_listings(neighborhood_id, category_id, status)
  WHERE deleted_at IS NULL;

-- Market Listings: Filter by price range
CREATE INDEX idx_listings_price_range ON market_listings(price, created_at)
  WHERE status = 'ACTIVE' AND is_free = FALSE AND deleted_at IS NULL;

-- Community Posts: Filter by neighborhood and category
CREATE INDEX idx_posts_neighborhood_category ON community_posts(neighborhood_id, category, created_at)
  WHERE status = 'PUBLISHED' AND deleted_at IS NULL;

-- Notifications: Unread count per user
CREATE INDEX idx_notifications_user_unread_count ON notifications(user_id, created_at)
  WHERE is_read = FALSE;

-- User Sessions: Active sessions cleanup
CREATE INDEX idx_sessions_cleanup ON user_sessions(expires_at, is_active)
  WHERE is_active = TRUE;

-- =====================================================
-- PARTIAL INDEXES FOR COMMON FILTERS
-- =====================================================

-- Events: Upcoming events
CREATE INDEX idx_events_upcoming_featured ON events(start_date, is_featured)
  WHERE status = 'PUBLISHED' AND deleted_at IS NULL;

-- Events: Recurring events
CREATE INDEX idx_events_recurring ON events(recurrence_pattern, start_date)
  WHERE is_recurring = TRUE AND status = 'PUBLISHED';

-- Marketplace: Free items
CREATE INDEX idx_listings_free ON market_listings(created_at)
  WHERE is_free = TRUE AND status = 'ACTIVE' AND deleted_at IS NULL;

-- Marketplace: Promoted listings
CREATE INDEX idx_listings_promoted_active ON market_listings(promoted_until, created_at, status)
  WHERE is_promoted = TRUE AND status = 'ACTIVE';

-- Posts: Pinned posts
CREATE INDEX idx_posts_pinned_active ON community_posts(pinned_until, neighborhood_id)
  WHERE is_pinned = TRUE;

-- Posts: Unresolved issues and questions
CREATE INDEX idx_posts_unresolved ON community_posts(category, created_at)
  WHERE is_resolved = FALSE AND category IN ('ISSUE', 'QUESTION') AND status = 'PUBLISHED';

-- =====================================================
-- JSONB INDEXES
-- =====================================================

-- Neighborhoods: Boundary coordinates (for geographic queries)
CREATE INDEX idx_neighborhoods_boundaries ON neighborhoods USING gin(boundary_coordinates);

-- Events: Recurrence data
CREATE INDEX idx_events_recurrence_data ON events USING gin(recurrence_data)
  WHERE recurrence_data IS NOT NULL;

-- Analytics: Event properties
CREATE INDEX idx_analytics_properties ON analytics_events USING gin(properties);

-- Notification: Metadata
CREATE INDEX idx_notifications_metadata ON notifications USING gin(metadata)
  WHERE metadata IS NOT NULL;

-- =====================================================
-- MATERIALIZED VIEWS FOR ANALYTICS
-- =====================================================

-- User Activity Summary
CREATE MATERIALIZED VIEW user_activity_summary AS
SELECT 
    u.id as user_id,
    u.username,
    u.neighborhood_id,
    COUNT(DISTINCT e.id) as events_created,
    COUNT(DISTINCT er.id) as events_attended,
    COUNT(DISTINCT ml.id) as listings_created,
    COUNT(DISTINCT cp.id) as posts_created,
    COUNT(DISTINCT cpc.id) as comments_made,
    u.reputation_score,
    u.trust_level,
    u.created_at as member_since
FROM users u
LEFT JOIN events e ON e.created_by = u.id AND e.deleted_at IS NULL
LEFT JOIN event_registrations er ON er.user_id = u.id AND er.status = 'ATTENDED'
LEFT JOIN market_listings ml ON ml.seller_id = u.id AND ml.deleted_at IS NULL
LEFT JOIN community_posts cp ON cp.author_id = u.id AND cp.deleted_at IS NULL
LEFT JOIN community_post_comments cpc ON cpc.author_id = u.id AND cpc.is_deleted = FALSE
GROUP BY u.id;

CREATE UNIQUE INDEX idx_user_activity_summary_user_id ON user_activity_summary(user_id);
CREATE INDEX idx_user_activity_summary_neighborhood ON user_activity_summary(neighborhood_id);

-- Neighborhood Statistics
CREATE MATERIALIZED VIEW neighborhood_statistics AS
SELECT 
    n.id as neighborhood_id,
    n.name,
    n.city,
    COUNT(DISTINCT u.id) as total_members,
    COUNT(DISTINCT CASE WHEN u.last_active_at > NOW() - INTERVAL '30 days' THEN u.id END) as active_members,
    COUNT(DISTINCT e.id) as total_events,
    COUNT(DISTINCT CASE WHEN e.start_date > NOW() THEN e.id END) as upcoming_events,
    COUNT(DISTINCT ml.id) as total_listings,
    COUNT(DISTINCT CASE WHEN ml.status = 'ACTIVE' THEN ml.id END) as active_listings,
    COUNT(DISTINCT cp.id) as total_posts,
    n.created_at
FROM neighborhoods n
LEFT JOIN users u ON u.neighborhood_id = n.id AND u.is_active = TRUE
LEFT JOIN events e ON e.neighborhood_id = n.id AND e.deleted_at IS NULL
LEFT JOIN market_listings ml ON ml.neighborhood_id = n.id AND ml.deleted_at IS NULL
LEFT JOIN community_posts cp ON cp.neighborhood_id = n.id AND cp.deleted_at IS NULL
WHERE n.is_active = TRUE
GROUP BY n.id;

CREATE UNIQUE INDEX idx_neighborhood_statistics_id ON neighborhood_statistics(neighborhood_id);
CREATE INDEX idx_neighborhood_statistics_city ON neighborhood_statistics(city);

-- Popular Tags
CREATE MATERIALIZED VIEW popular_tags AS
SELECT 
    t.id,
    t.name,
    t.slug,
    COUNT(DISTINCT et.event_id) as event_count,
    COUNT(DISTINCT mlt.listing_id) as listing_count,
    COUNT(DISTINCT cpt.post_id) as post_count,
    COUNT(DISTINCT et.event_id) + COUNT(DISTINCT mlt.listing_id) + COUNT(DISTINCT cpt.post_id) as total_usage
FROM tags t
LEFT JOIN event_tags et ON et.tag_id = t.id
LEFT JOIN market_listing_tags mlt ON mlt.tag_id = t.id
LEFT JOIN community_post_tags cpt ON cpt.tag_id = t.id
GROUP BY t.id
ORDER BY total_usage DESC;

CREATE UNIQUE INDEX idx_popular_tags_id ON popular_tags(id);
CREATE INDEX idx_popular_tags_usage ON popular_tags(total_usage DESC);

-- =====================================================
-- REFRESH FUNCTIONS FOR MATERIALIZED VIEWS
-- =====================================================

CREATE OR REPLACE FUNCTION refresh_user_activity_summary()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY user_activity_summary;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION refresh_neighborhood_statistics()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY neighborhood_statistics;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION refresh_popular_tags()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY popular_tags;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- CLEANUP FUNCTIONS
-- =====================================================

-- Function to clean up expired sessions
CREATE OR REPLACE FUNCTION cleanup_expired_sessions()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    UPDATE user_sessions 
    SET is_active = FALSE, 
        revoked_at = CURRENT_TIMESTAMP,
        revoked_reason = 'Expired'
    WHERE expires_at < CURRENT_TIMESTAMP 
      AND is_active = TRUE;
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Function to clean up old notifications
CREATE OR REPLACE FUNCTION cleanup_old_notifications()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM notifications
    WHERE created_at < CURRENT_TIMESTAMP - INTERVAL '90 days'
      AND is_read = TRUE;
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Function to clean up old analytics events
CREATE OR REPLACE FUNCTION cleanup_old_analytics()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM analytics_events
    WHERE created_at < CURRENT_TIMESTAMP - INTERVAL '180 days';
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Function to update neighborhood member counts
CREATE OR REPLACE FUNCTION update_neighborhood_member_counts()
RETURNS void AS $$
BEGIN
    UPDATE neighborhoods n
    SET member_count = (
        SELECT COUNT(*) 
        FROM users u 
        WHERE u.neighborhood_id = n.id 
          AND u.is_active = TRUE
    ),
    active_member_count = (
        SELECT COUNT(*) 
        FROM users u 
        WHERE u.neighborhood_id = n.id 
          AND u.is_active = TRUE
          AND u.last_active_at > NOW() - INTERVAL '30 days'
    );
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- AUTOMATIC CLEANUP SCHEDULE (to be run via cron)
-- =====================================================

-- Note: These functions should be called by a scheduled job (e.g., pg_cron or external cron)
-- Example cron setup (if pg_cron extension is available):
-- 
-- SELECT cron.schedule('cleanup-sessions', '0 2 * * *', 'SELECT cleanup_expired_sessions();');
-- SELECT cron.schedule('cleanup-notifications', '0 3 * * *', 'SELECT cleanup_old_notifications();');
-- SELECT cron.schedule('cleanup-analytics', '0 4 * * 0', 'SELECT cleanup_old_analytics();');
-- SELECT cron.schedule('refresh-stats', '0 5 * * *', 'SELECT refresh_user_activity_summary(); SELECT refresh_neighborhood_statistics(); SELECT refresh_popular_tags();');

-- =====================================================
-- VACUUM AND ANALYZE HINTS
-- =====================================================

-- Frequently updated tables should be analyzed regularly
-- Run these commands periodically via maintenance scripts:
-- ANALYZE users;
-- ANALYZE events;
-- ANALYZE market_listings;
-- ANALYZE community_posts;
-- ANALYZE notifications;
-- ANALYZE event_registrations;

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON MATERIALIZED VIEW user_activity_summary IS 'Aggregated user activity metrics for analytics';
COMMENT ON MATERIALIZED VIEW neighborhood_statistics IS 'Neighborhood-level statistics and metrics';
COMMENT ON MATERIALIZED VIEW popular_tags IS 'Tag usage statistics across all content types';

COMMENT ON FUNCTION cleanup_expired_sessions() IS 'Marks expired user sessions as inactive';
COMMENT ON FUNCTION cleanup_old_notifications() IS 'Removes read notifications older than 90 days';
COMMENT ON FUNCTION cleanup_old_analytics() IS 'Removes analytics events older than 180 days';
COMMENT ON FUNCTION update_neighborhood_member_counts() IS 'Updates member counts for all neighborhoods';
