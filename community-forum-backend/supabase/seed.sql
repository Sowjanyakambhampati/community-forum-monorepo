-- =====================================================
-- Community Forum - Seed Data
-- =====================================================

-- DELETE existing seed data first
DELETE FROM notification_preferences WHERE user_id IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM privacy_settings WHERE user_id IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM user_verifications WHERE user_id IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM notifications WHERE user_id IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM post_reactions WHERE user_id IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM community_post_comments WHERE author_id IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM community_posts WHERE author_id IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM event_registrations WHERE user_id IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM market_listings WHERE seller_id IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM events WHERE created_by IN (SELECT id FROM users WHERE email LIKE '%@example.com');
DELETE FROM users WHERE email LIKE '%@example.com';
DELETE FROM categories WHERE slug IN ('sports', 'arts', 'community', 'food', 'furniture', 'electronics', 'sports-gear');
DELETE FROM tags WHERE slug IN ('outdoor', 'family', 'free');
DELETE FROM neighborhoods WHERE slug IN ('jordaan', 'de-pijp', 'oud-west');

-- 1. NEIGHBORHOODS
INSERT INTO neighborhoods (id, name, slug, city, district, postal_code, description, short_description, center_latitude, center_longitude, member_count, is_active) VALUES
('a0000001-0000-0000-0000-000000000001', 'Jordaan', 'jordaan', 'Amsterdam', 'Centrum', '1015', 'Historic canal district', 'Artistic neighborhood', 52.3740, 4.8820, 450, true),
('a0000001-0000-0000-0000-000000000002', 'De Pijp', 'de-pijp', 'Amsterdam', 'Zuid', '1072', 'Vibrant multicultural area', 'Lively district', 52.3559, 4.8919, 380, true),
('a0000001-0000-0000-0000-000000000003', 'Oud-West', 'oud-west', 'Amsterdam', 'West', '1054', 'Hip neighborhood', 'Near Vondelpark', 52.3676, 4.8731, 320, true)
ON CONFLICT (id) DO NOTHING;

-- 2. USERS (Password for all: Test1234)
INSERT INTO users (id, email, username, password_hash, full_name, role, is_active, neighborhood_id, phone, bio, avatar_url, is_verified, email_verified) VALUES
('a0000002-0000-0000-0000-000000000001', 'admin@example.com', 'admin', '$2b$10$YCQNI29OT3Z0JarcIZX6cOcI/nVLi3B1hoVxaPdhnIYm.4Lp8l.66', 'Admin User', 'ADMIN', true, 'a0000001-0000-0000-0000-000000000001', '+31612345001', 'Admin', 'https://i.pravatar.cc/150?img=1', true, true),
('a0000002-0000-0000-0000-000000000002', 'moderator@example.com', 'moderator', '$2b$10$YCQNI29OT3Z0JarcIZX6cOcI/nVLi3B1hoVxaPdhnIYm.4Lp8l.66', 'Jane Moderator', 'MODERATOR', true, 'a0000001-0000-0000-0000-000000000001', '+31612345002', 'Moderator', 'https://i.pravatar.cc/150?img=2', true, true),
('a0000002-0000-0000-0000-000000000003', 'john@example.com', 'johndoe', '$2b$10$YCQNI29OT3Z0JarcIZX6cOcI/nVLi3B1hoVxaPdhnIYm.4Lp8l.66', 'John Doe', 'USER', true, 'a0000001-0000-0000-0000-000000000001', '+31612345003', 'User', 'https://i.pravatar.cc/150?img=3', true, true),
('a0000002-0000-0000-0000-000000000004', 'sarah@example.com', 'sarahsmith', '$2b$10$YCQNI29OT3Z0JarcIZX6cOcI/nVLi3B1hoVxaPdhnIYm.4Lp8l.66', 'Sarah Smith', 'USER', true, 'a0000001-0000-0000-0000-000000000002', '+31612345004', 'Artist', 'https://i.pravatar.cc/150?img=4', true, true),
('a0000002-0000-0000-0000-000000000005', 'mike@example.com', 'mikejones', '$2b$10$YCQNI29OT3Z0JarcIZX6cOcI/nVLi3B1hoVxaPdhnIYm.4Lp8l.66', 'Mike Jones', 'USER', true, 'a0000001-0000-0000-0000-000000000002', '+31612345005', 'Tech', 'https://i.pravatar.cc/150?img=5', false, true),
('a0000002-0000-0000-0000-000000000006', 'test@example.com', 'testuser', '$2b$10$YCQNI29OT3Z0JarcIZX6cOcI/nVLi3B1hoVxaPdhnIYm.4Lp8l.66', 'Test User', 'USER', true, 'a0000001-0000-0000-0000-000000000003', '+31612345006', 'Test', 'https://i.pravatar.cc/150?img=6', false, true)
ON CONFLICT (id) DO UPDATE SET password_hash = EXCLUDED.password_hash;

-- 3. CATEGORIES
INSERT INTO categories (id, name, slug, category_type, description, icon, display_order) VALUES
('a0000003-0000-0000-0000-000000000001', 'Sports', 'sports', 'EVENT', 'Sports activities', 'sports', 1),
('a0000003-0000-0000-0000-000000000002', 'Arts', 'arts', 'EVENT', 'Cultural events', 'arts', 2),
('a0000003-0000-0000-0000-000000000003', 'Community', 'community', 'EVENT', 'Volunteer', 'community', 3),
('a0000003-0000-0000-0000-000000000004', 'Food', 'food', 'EVENT', 'Food events', 'food', 4),
('a0000003-0000-0000-0000-000000000011', 'Furniture', 'furniture', 'MARKETPLACE', 'Furniture', 'furniture', 1),
('a0000003-0000-0000-0000-000000000012', 'Electronics', 'electronics', 'MARKETPLACE', 'Electronics', 'electronics', 2),
('a0000003-0000-0000-0000-000000000013', 'Sports Gear', 'sports-gear', 'MARKETPLACE', 'Sports gear', 'sports', 3)
ON CONFLICT (id) DO NOTHING;

-- 4. TAGS
INSERT INTO tags (id, name, slug) VALUES
('a0000004-0000-0000-0000-000000000001', 'outdoor', 'outdoor'),
('a0000004-0000-0000-0000-000000000002', 'family', 'family'),
('a0000004-0000-0000-0000-000000000003', 'free', 'free')
ON CONFLICT (id) DO NOTHING;

-- 5. EVENTS
INSERT INTO events (id, title, slug, description, start_date, end_date, category_id, created_by, neighborhood_id, location_name, location_address, capacity, current_registrations, status, is_free) VALUES
('a0000005-0000-0000-0000-000000000001', 'Community Cleanup', 'community-cleanup', 'Neighborhood cleanup', NOW() + INTERVAL '7 days', NOW() + INTERVAL '7 days' + INTERVAL '3 hours', 'a0000003-0000-0000-0000-000000000003', 'a0000002-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000001', 'Jordaan Center', 'Westerstraat 50', 30, 3, 'PUBLISHED', true),
('a0000005-0000-0000-0000-000000000002', 'Yoga in Park', 'yoga-in-park', 'Free yoga', NOW() + INTERVAL '3 days', NOW() + INTERVAL '3 days' + INTERVAL '1 hour', 'a0000003-0000-0000-0000-000000000001', 'a0000002-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000003', 'Vondelpark', 'Vondelpark', 50, 15, 'PUBLISHED', true),
('a0000005-0000-0000-0000-000000000003', 'Cooking Workshop', 'cooking-workshop', 'Dutch cooking', NOW() + INTERVAL '10 days', NOW() + INTERVAL '10 days' + INTERVAL '2 hours', 'a0000003-0000-0000-0000-000000000004', 'a0000002-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000002', 'Kitchen', 'Albert Cuypstraat', 15, 8, 'PUBLISHED', false)
ON CONFLICT (id) DO NOTHING;

-- 6. EVENT REGISTRATIONS
INSERT INTO event_registrations (id, event_id, user_id, status, guest_count) VALUES
('a0000006-0000-0000-0000-000000000001', 'a0000005-0000-0000-0000-000000000001', 'a0000002-0000-0000-0000-000000000004', 'REGISTERED', 0),
('a0000006-0000-0000-0000-000000000002', 'a0000005-0000-0000-0000-000000000001', 'a0000002-0000-0000-0000-000000000005', 'REGISTERED', 1),
('a0000006-0000-0000-0000-000000000003', 'a0000005-0000-0000-0000-000000000002', 'a0000002-0000-0000-0000-000000000003', 'REGISTERED', 0)
ON CONFLICT (id) DO NOTHING;

-- 7. MARKETPLACE LISTINGS
INSERT INTO market_listings (id, title, slug, description, category_id, seller_id, neighborhood_id, condition, price, currency, is_free, is_negotiable, location_description, status, view_count) VALUES
('a0000007-0000-0000-0000-000000000001', 'Vintage Chair', 'vintage-chair', 'Beautiful chair', 'a0000003-0000-0000-0000-000000000011', 'a0000002-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000002', 'GOOD', 75.00, 'EUR', false, true, 'De Pijp', 'ACTIVE', 45),
('a0000007-0000-0000-0000-000000000002', 'iPhone 12', 'iphone-12', 'Good condition', 'a0000003-0000-0000-0000-000000000012', 'a0000002-0000-0000-0000-000000000005', 'a0000001-0000-0000-0000-000000000002', 'LIKE_NEW', 450.00, 'EUR', false, true, 'Albert Cuyp', 'ACTIVE', 78),
('a0000007-0000-0000-0000-000000000003', 'Free Plant Pots', 'plant-pots', 'Various pots', 'a0000003-0000-0000-0000-000000000011', 'a0000002-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000001', 'USED', 0, 'EUR', true, false, 'Jordaan', 'ACTIVE', 34)
ON CONFLICT (id) DO NOTHING;

-- 8. COMMUNITY POSTS
INSERT INTO community_posts (id, title, slug, content, category, author_id, neighborhood_id, view_count, comment_count, reaction_count) VALUES
('a0000008-0000-0000-0000-000000000001', 'Bike repair?', 'bike-repair', 'Good bike repair shop?', 'QUESTION', 'a0000002-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000001', 45, 2, 5),
('a0000008-0000-0000-0000-000000000002', 'Broken streetlight', 'broken-streetlight', 'Streetlight broken', 'ISSUE', 'a0000002-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000001', 67, 1, 12),
('a0000008-0000-0000-0000-000000000003', 'Dutch lessons', 'dutch-lessons', 'Free conversation', 'SERVICE', 'a0000002-0000-0000-0000-000000000005', 'a0000001-0000-0000-0000-000000000003', 89, 0, 24)
ON CONFLICT (id) DO NOTHING;

-- 9. POST COMMENTS
INSERT INTO community_post_comments (id, post_id, author_id, content, thread_depth) VALUES
('a0000009-0000-0000-0000-000000000001', 'a0000008-0000-0000-0000-000000000001', 'a0000002-0000-0000-0000-000000000004', 'Try Fietsenmaker!', 0),
('a0000009-0000-0000-0000-000000000002', 'a0000008-0000-0000-0000-000000000001', 'a0000002-0000-0000-0000-000000000003', 'Thanks!', 1),
('a0000009-0000-0000-0000-000000000003', 'a0000008-0000-0000-0000-000000000002', 'a0000002-0000-0000-0000-000000000005', 'Reported to city', 0)
ON CONFLICT (id) DO NOTHING;

-- 10. REACTIONS
INSERT INTO post_reactions (id, post_id, user_id, reaction_type) VALUES
('a000000a-0000-0000-0000-000000000001', 'a0000008-0000-0000-0000-000000000001', 'a0000002-0000-0000-0000-000000000004', 'LIKE'),
('a000000a-0000-0000-0000-000000000002', 'a0000008-0000-0000-0000-000000000002', 'a0000002-0000-0000-0000-000000000003', 'HELPFUL')
ON CONFLICT (id) DO NOTHING;

-- 11. NOTIFICATIONS
INSERT INTO notifications (id, user_id, notification_type, title, message, action_url, is_read) VALUES
('a0000010-0000-0000-0000-000000000001', 'a0000002-0000-0000-0000-000000000003', 'EVENT_REMINDER', 'Event Tomorrow', 'Your event tomorrow', '/events/1', false),
('a0000010-0000-0000-0000-000000000002', 'a0000002-0000-0000-0000-000000000004', 'POST_COMMENT', 'New Comment', 'Someone replied', '/posts/1', false)
ON CONFLICT (id) DO NOTHING;

-- 12. USER VERIFICATIONS
INSERT INTO user_verifications (id, user_id, verification_method, verification_status, document_url, address_line1, city, postal_code) VALUES
('a0000011-0000-0000-0000-000000000001', 'a0000002-0000-0000-0000-000000000004', 'UTILITY_BILL', 'VERIFIED', 'https://example.com/doc.jpg', 'Albert Cuypstraat 100', 'Amsterdam', '1072')
ON CONFLICT (id) DO NOTHING;

-- 13. PRIVACY SETTINGS
INSERT INTO privacy_settings (user_id, profile_visibility, email_visible, phone_visible, show_last_active) VALUES
('a0000002-0000-0000-0000-000000000003', 'NEIGHBORS_ONLY', true, true, true),
('a0000002-0000-0000-0000-000000000004', 'PUBLIC', false, false, true)
ON CONFLICT (user_id) DO NOTHING;

-- 14. NOTIFICATION PREFERENCES
INSERT INTO notification_preferences (user_id, email_enabled, push_enabled, event_reminders, new_messages, post_replies, mentions) VALUES
('a0000002-0000-0000-0000-000000000003', true, true, true, true, true, true),
('a0000002-0000-0000-0000-000000000004', true, false, true, true, false, false)
ON CONFLICT (user_id) DO NOTHING;

-- Done! Test: test@example.com
