-- Community Forum Row Level Security (RLS) Policies
-- Migration: 009_row_level_security
-- Description: Enable RLS and define access policies for all tables

-- =====================================================
-- ENABLE ROW LEVEL SECURITY
-- =====================================================

-- Users and Authentication
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_verifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE privacy_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE notification_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_sessions ENABLE ROW LEVEL SECURITY;

-- Neighborhoods
ALTER TABLE neighborhoods ENABLE ROW LEVEL SECURITY;

-- Categories and Tags
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE tags ENABLE ROW LEVEL SECURITY;

-- Events
ALTER TABLE events ENABLE ROW LEVEL SECURITY;
ALTER TABLE event_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE event_tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE event_registrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE event_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE event_saved ENABLE ROW LEVEL SECURITY;

-- Marketplace
ALTER TABLE market_listings ENABLE ROW LEVEL SECURITY;
ALTER TABLE market_listing_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE market_listing_tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE market_listing_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE market_listing_reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE market_listing_saved ENABLE ROW LEVEL SECURITY;

-- Community Posts
ALTER TABLE community_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE community_post_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE community_post_attachments ENABLE ROW LEVEL SECURITY;
ALTER TABLE community_post_tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE community_post_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE post_reactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE comment_reactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE post_followers ENABLE ROW LEVEL SECURITY;

-- Notifications
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE notification_deliveries ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE email_queue ENABLE ROW LEVEL SECURITY;

-- Moderation
ALTER TABLE content_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_warnings ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_suspensions ENABLE ROW LEVEL SECURITY;

-- Analytics (admin only)
ALTER TABLE admin_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE analytics_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_statistics ENABLE ROW LEVEL SECURITY;
ALTER TABLE search_queries ENABLE ROW LEVEL SECURITY;

-- Advanced Features
ALTER TABLE polls ENABLE ROW LEVEL SECURITY;
ALTER TABLE poll_options ENABLE ROW LEVEL SECURITY;
ALTER TABLE poll_votes ENABLE ROW LEVEL SECURITY;
ALTER TABLE direct_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE message_attachments ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE interest_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE interest_group_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE shared_resources ENABLE ROW LEVEL SECURITY;
ALTER TABLE resource_bookings ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- HELPER FUNCTIONS FOR RLS
-- =====================================================

-- Function to get current user ID from JWT
CREATE OR REPLACE FUNCTION public.current_user_id() 
RETURNS UUID AS $$
  SELECT NULLIF(current_setting('request.jwt.claims', true)::json->>'sub', '')::uuid;
$$ LANGUAGE sql STABLE;

-- Function to check if user is admin
CREATE OR REPLACE FUNCTION public.is_admin() 
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM users 
    WHERE id = current_user_id() 
    AND is_admin = TRUE 
    AND is_active = TRUE
  );
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- Function to check if user belongs to neighborhood
CREATE OR REPLACE FUNCTION public.is_in_neighborhood(neighborhood_uuid UUID) 
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM users 
    WHERE id = current_user_id() 
    AND neighborhood_id = neighborhood_uuid
  );
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- =====================================================
-- USERS TABLE POLICIES
-- =====================================================

-- Users can view their own profile
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (id = current_user_id());

-- Users can view other profiles based on privacy settings
CREATE POLICY "Users can view public profiles" ON users
  FOR SELECT USING (
    id IN (
      SELECT user_id FROM privacy_settings 
      WHERE profile_visibility = 'PUBLIC'
    )
  );

-- Users can view neighbor profiles
CREATE POLICY "Users can view neighbor profiles" ON users
  FOR SELECT USING (
    neighborhood_id IN (
      SELECT neighborhood_id FROM users WHERE id = current_user_id()
    )
    AND id IN (
      SELECT user_id FROM privacy_settings 
      WHERE profile_visibility IN ('PUBLIC', 'NEIGHBORS_ONLY')
    )
  );

-- Users can update their own profile
CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (id = current_user_id());

-- Admins can view and update all users
CREATE POLICY "Admins can manage all users" ON users
  FOR ALL USING (is_admin());

-- =====================================================
-- NEIGHBORHOODS POLICIES
-- =====================================================

-- Everyone can view active neighborhoods
CREATE POLICY "Anyone can view active neighborhoods" ON neighborhoods
  FOR SELECT USING (is_active = TRUE);

-- Admins can manage neighborhoods
CREATE POLICY "Admins can manage neighborhoods" ON neighborhoods
  FOR ALL USING (is_admin());

-- =====================================================
-- CATEGORIES AND TAGS POLICIES
-- =====================================================

-- Everyone can view active categories
CREATE POLICY "Anyone can view active categories" ON categories
  FOR SELECT USING (is_active = TRUE);

-- Everyone can view tags
CREATE POLICY "Anyone can view tags" ON tags
  FOR SELECT USING (true);

-- Admins can manage categories and tags
CREATE POLICY "Admins can manage categories" ON categories
  FOR ALL USING (is_admin());

CREATE POLICY "Admins can manage tags" ON tags
  FOR ALL USING (is_admin());

-- =====================================================
-- EVENTS POLICIES
-- =====================================================

-- Anyone can view published public events
CREATE POLICY "Anyone can view published events" ON events
  FOR SELECT USING (
    status = 'PUBLISHED' 
    AND is_private = FALSE
    AND deleted_at IS NULL
  );

-- Users can view private events in their neighborhood
CREATE POLICY "Users can view neighborhood private events" ON events
  FOR SELECT USING (
    status = 'PUBLISHED'
    AND is_private = TRUE
    AND is_in_neighborhood(neighborhood_id)
    AND deleted_at IS NULL
  );

-- Event creators can manage their own events
CREATE POLICY "Creators can manage their events" ON events
  FOR ALL USING (created_by = current_user_id());

-- Admins can manage all events
CREATE POLICY "Admins can manage all events" ON events
  FOR ALL USING (is_admin());

-- =====================================================
-- EVENT REGISTRATIONS POLICIES
-- =====================================================

-- Users can view their own registrations
CREATE POLICY "Users can view own registrations" ON event_registrations
  FOR SELECT USING (user_id = current_user_id());

-- Event creators can view registrations for their events
CREATE POLICY "Creators can view event registrations" ON event_registrations
  FOR SELECT USING (
    event_id IN (SELECT id FROM events WHERE created_by = current_user_id())
  );

-- Users can create registrations
CREATE POLICY "Users can register for events" ON event_registrations
  FOR INSERT WITH CHECK (user_id = current_user_id());

-- Users can update/delete their own registrations
CREATE POLICY "Users can manage own registrations" ON event_registrations
  FOR UPDATE USING (user_id = current_user_id());

CREATE POLICY "Users can cancel own registrations" ON event_registrations
  FOR DELETE USING (user_id = current_user_id());

-- =====================================================
-- EVENT COMMENTS POLICIES
-- =====================================================

-- Anyone can view comments on public events
CREATE POLICY "Anyone can view event comments" ON event_comments
  FOR SELECT USING (
    event_id IN (
      SELECT id FROM events 
      WHERE status = 'PUBLISHED' 
      AND is_private = FALSE
      AND deleted_at IS NULL
    )
    AND is_deleted = FALSE
  );

-- Registered users can comment
CREATE POLICY "Registered users can comment on events" ON event_comments
  FOR INSERT WITH CHECK (user_id = current_user_id());

-- Users can edit their own comments
CREATE POLICY "Users can edit own comments" ON event_comments
  FOR UPDATE USING (user_id = current_user_id());

-- =====================================================
-- MARKETPLACE LISTINGS POLICIES
-- =====================================================

-- Anyone can view active listings
CREATE POLICY "Anyone can view active listings" ON market_listings
  FOR SELECT USING (
    status = 'ACTIVE' 
    AND deleted_at IS NULL
  );

-- Sellers can view their own listings (all statuses)
CREATE POLICY "Sellers can view own listings" ON market_listings
  FOR SELECT USING (seller_id = current_user_id());

-- Users can create listings
CREATE POLICY "Users can create listings" ON market_listings
  FOR INSERT WITH CHECK (seller_id = current_user_id());

-- Sellers can manage their own listings
CREATE POLICY "Sellers can manage own listings" ON market_listings
  FOR UPDATE USING (seller_id = current_user_id());

CREATE POLICY "Sellers can delete own listings" ON market_listings
  FOR DELETE USING (seller_id = current_user_id());

-- =====================================================
-- MARKETPLACE REQUESTS POLICIES
-- =====================================================

-- Requesters can view their own requests
CREATE POLICY "Users can view own requests" ON market_listing_requests
  FOR SELECT USING (requester_id = current_user_id());

-- Sellers can view requests for their listings
CREATE POLICY "Sellers can view listing requests" ON market_listing_requests
  FOR SELECT USING (seller_id = current_user_id());

-- Users can create requests
CREATE POLICY "Users can create requests" ON market_listing_requests
  FOR INSERT WITH CHECK (requester_id = current_user_id());

-- Requesters and sellers can update requests
CREATE POLICY "Participants can update requests" ON market_listing_requests
  FOR UPDATE USING (
    requester_id = current_user_id() OR seller_id = current_user_id()
  );

-- =====================================================
-- COMMUNITY POSTS POLICIES
-- =====================================================

-- Anyone can view published posts
CREATE POLICY "Anyone can view published posts" ON community_posts
  FOR SELECT USING (
    status = 'PUBLISHED' 
    AND deleted_at IS NULL
  );

-- Users can create posts
CREATE POLICY "Users can create posts" ON community_posts
  FOR INSERT WITH CHECK (author_id = current_user_id());

-- Authors can manage their own posts
CREATE POLICY "Authors can manage own posts" ON community_posts
  FOR UPDATE USING (author_id = current_user_id());

CREATE POLICY "Authors can delete own posts" ON community_posts
  FOR DELETE USING (author_id = current_user_id());

-- Admins can manage all posts
CREATE POLICY "Admins can manage all posts" ON community_posts
  FOR ALL USING (is_admin());

-- =====================================================
-- NOTIFICATIONS POLICIES
-- =====================================================

-- Users can only view their own notifications
CREATE POLICY "Users can view own notifications" ON notifications
  FOR SELECT USING (user_id = current_user_id());

-- Users can update their own notifications (mark as read)
CREATE POLICY "Users can update own notifications" ON notifications
  FOR UPDATE USING (user_id = current_user_id());

-- System can create notifications (handled by triggers)
CREATE POLICY "System can create notifications" ON notifications
  FOR INSERT WITH CHECK (true);

-- =====================================================
-- DIRECT MESSAGES POLICIES
-- =====================================================

-- Users can view messages they sent or received
CREATE POLICY "Users can view own messages" ON direct_messages
  FOR SELECT USING (
    sender_id = current_user_id() OR recipient_id = current_user_id()
  );

-- Users can send messages
CREATE POLICY "Users can send messages" ON direct_messages
  FOR INSERT WITH CHECK (sender_id = current_user_id());

-- Users can update their messages (mark as read, delete)
CREATE POLICY "Users can update own messages" ON direct_messages
  FOR UPDATE USING (
    sender_id = current_user_id() OR recipient_id = current_user_id()
  );

-- =====================================================
-- POLLS POLICIES
-- =====================================================

-- Anyone can view active polls
CREATE POLICY "Anyone can view active polls" ON polls
  FOR SELECT USING (status = 'ACTIVE');

-- Poll creators can manage their polls
CREATE POLICY "Creators can manage polls" ON polls
  FOR ALL USING (created_by = current_user_id());

-- Anyone can view poll options
CREATE POLICY "Anyone can view poll options" ON poll_options
  FOR SELECT USING (true);

-- Users can vote on polls
CREATE POLICY "Users can vote on polls" ON poll_votes
  FOR INSERT WITH CHECK (user_id = current_user_id());

-- Users can view their own votes
CREATE POLICY "Users can view own votes" ON poll_votes
  FOR SELECT USING (user_id = current_user_id());

-- =====================================================
-- CONTENT REPORTS POLICIES
-- =====================================================

-- Users can create reports
CREATE POLICY "Users can create reports" ON content_reports
  FOR INSERT WITH CHECK (reporter_id = current_user_id());

-- Users can view their own reports
CREATE POLICY "Users can view own reports" ON content_reports
  FOR SELECT USING (reporter_id = current_user_id());

-- Admins can view and manage all reports
CREATE POLICY "Admins can manage reports" ON content_reports
  FOR ALL USING (is_admin());

-- =====================================================
-- ADMIN ONLY POLICIES
-- =====================================================

-- Only admins can view analytics
CREATE POLICY "Admins can view admin logs" ON admin_logs
  FOR SELECT USING (is_admin());

CREATE POLICY "Admins can view analytics events" ON analytics_events
  FOR SELECT USING (is_admin());

CREATE POLICY "Admins can view statistics" ON daily_statistics
  FOR SELECT USING (is_admin());

-- Only admins can manage warnings and suspensions
CREATE POLICY "Admins can manage warnings" ON user_warnings
  FOR ALL USING (is_admin());

CREATE POLICY "Admins can manage suspensions" ON user_suspensions
  FOR ALL USING (is_admin());

-- Users can view their own warnings and suspensions
CREATE POLICY "Users can view own warnings" ON user_warnings
  FOR SELECT USING (user_id = current_user_id());

CREATE POLICY "Users can view own suspensions" ON user_suspensions
  FOR SELECT USING (user_id = current_user_id());

-- =====================================================
-- PRIVACY SETTINGS POLICIES
-- =====================================================

-- Users can manage their own privacy settings
CREATE POLICY "Users can manage own privacy settings" ON privacy_settings
  FOR ALL USING (user_id = current_user_id());

-- =====================================================
-- NOTIFICATION PREFERENCES POLICIES
-- =====================================================

-- Users can manage their own notification preferences
CREATE POLICY "Users can manage own notification preferences" ON notification_preferences
  FOR ALL USING (user_id = current_user_id());

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON FUNCTION current_user_id() IS 'Returns the current authenticated user ID from JWT';
COMMENT ON FUNCTION is_admin() IS 'Returns true if current user is an admin';
COMMENT ON FUNCTION is_in_neighborhood(UUID) IS 'Returns true if current user belongs to the specified neighborhood';
