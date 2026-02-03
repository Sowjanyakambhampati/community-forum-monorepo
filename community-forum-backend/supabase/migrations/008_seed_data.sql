-- Community Forum Seed Data
-- Migration: 008_seed_data
-- Description: Initial seed data for categories, tags, and notification templates

-- =====================================================
-- SEED EVENT CATEGORIES
-- =====================================================
INSERT INTO categories (name, slug, category_type, description, icon, color, display_order) VALUES
('Sports & Fitness', 'sports', 'EVENT', 'Sports and fitness activities', '🏃', '#E74C3C', 1),
('Cultural', 'cultural', 'EVENT', 'Arts, music, cultural events', '🎭', '#9B59B6', 2),
('Educational', 'educational', 'EVENT', 'Workshops, courses, learning', '📚', '#FF6B35', 3),
('Volunteer', 'volunteer', 'EVENT', 'Community service opportunities', '🤝', '#2ECC71', 4),
('Social', 'social', 'EVENT', 'Meetups, gatherings, parties', '☕', '#3498DB', 5),
('Health & Wellness', 'health', 'EVENT', 'Wellness, health activities', '❤️', '#1ABC9C', 6),
('Environment', 'environment', 'EVENT', 'Sustainability, cleanup', '🌱', '#27AE60', 7),
('Technology', 'technology', 'EVENT', 'Tech meetups, coding', '💻', '#8E44AD', 8),
('Market', 'market', 'EVENT', 'Local markets, trading', '🛒', '#4A90E2', 9),
('Workshop', 'workshop', 'EVENT', 'Hands-on skill building', '🔧', '#F39C12', 10),
('Meeting', 'meeting', 'EVENT', 'Community discussions', '👥', '#7F8C8D', 11),
('Celebration', 'celebration', 'EVENT', 'Festivals, holidays', '🎉', '#E67E22', 12),
('Cleanup', 'cleanup', 'EVENT', 'Environmental cleanup', '🧹', '#16A085', 13),
('Other', 'other', 'EVENT', 'Miscellaneous events', '📌', '#95A5A6', 99);

-- =====================================================
-- SEED MARKETPLACE CATEGORIES
-- =====================================================
INSERT INTO categories (name, slug, category_type, description, display_order) VALUES
-- Main Categories
('Electronics', 'electronics', 'MARKETPLACE', 'Electronics and gadgets', 1),
('Furniture', 'furniture', 'MARKETPLACE', 'Home and office furniture', 2),
('Clothing & Fashion', 'clothing', 'MARKETPLACE', 'Clothing and accessories', 3),
('Books & Media', 'books', 'MARKETPLACE', 'Books, magazines, media', 4),
('Sports & Recreation', 'sports-recreation', 'MARKETPLACE', 'Sports equipment and recreation', 5),
('Home & Garden', 'home-garden', 'MARKETPLACE', 'Home decor and garden items', 6),
('Baby & Kids', 'baby-kids', 'MARKETPLACE', 'Baby and children items', 7),
('Vehicles & Parts', 'vehicles', 'MARKETPLACE', 'Bikes, scooters, car parts', 8),
('Free Items', 'free-items', 'MARKETPLACE', 'Free giveaways', 9),
('Services', 'services', 'MARKETPLACE', 'Skills and services', 10);

-- Get Electronics category ID for subcategories
DO $$
DECLARE
    electronics_id UUID;
    furniture_id UUID;
    clothing_id UUID;
    books_id UUID;
    sports_id UUID;
    home_id UUID;
    baby_id UUID;
    vehicles_id UUID;
BEGIN
    SELECT id INTO electronics_id FROM categories WHERE slug = 'electronics';
    SELECT id INTO furniture_id FROM categories WHERE slug = 'furniture';
    SELECT id INTO clothing_id FROM categories WHERE slug = 'clothing';
    SELECT id INTO books_id FROM categories WHERE slug = 'books';
    SELECT id INTO sports_id FROM categories WHERE slug = 'sports-recreation';
    SELECT id INTO home_id FROM categories WHERE slug = 'home-garden';
    SELECT id INTO baby_id FROM categories WHERE slug = 'baby-kids';
    SELECT id INTO vehicles_id FROM categories WHERE slug = 'vehicles';
    
    -- Electronics Subcategories
    INSERT INTO categories (name, slug, category_type, parent_id, display_order) VALUES
    ('Smartphones', 'smartphones', 'MARKETPLACE', electronics_id, 1),
    ('Laptops & Computers', 'laptops', 'MARKETPLACE', electronics_id, 2),
    ('Audio & Headphones', 'audio', 'MARKETPLACE', electronics_id, 3),
    ('Gaming', 'gaming', 'MARKETPLACE', electronics_id, 4),
    ('Cameras & Photography', 'cameras', 'MARKETPLACE', electronics_id, 5);
    
    -- Furniture Subcategories
    INSERT INTO categories (name, slug, category_type, parent_id, display_order) VALUES
    ('Chairs & Seating', 'chairs', 'MARKETPLACE', furniture_id, 1),
    ('Tables & Desks', 'tables', 'MARKETPLACE', furniture_id, 2),
    ('Sofas & Couches', 'sofas', 'MARKETPLACE', furniture_id, 3),
    ('Beds & Mattresses', 'beds', 'MARKETPLACE', furniture_id, 4),
    ('Storage & Shelving', 'storage', 'MARKETPLACE', furniture_id, 5);
    
    -- Clothing Subcategories
    INSERT INTO categories (name, slug, category_type, parent_id, display_order) VALUES
    ('Men''s Clothing', 'mens-clothing', 'MARKETPLACE', clothing_id, 1),
    ('Women''s Clothing', 'womens-clothing', 'MARKETPLACE', clothing_id, 2),
    ('Kids Clothing', 'kids-clothing', 'MARKETPLACE', clothing_id, 3),
    ('Accessories', 'accessories', 'MARKETPLACE', clothing_id, 4),
    ('Shoes', 'shoes', 'MARKETPLACE', clothing_id, 5);
    
    -- Vehicles Subcategories
    INSERT INTO categories (name, slug, category_type, parent_id, display_order) VALUES
    ('Bicycles', 'bicycles', 'MARKETPLACE', vehicles_id, 1),
    ('E-bikes & Scooters', 'ebikes-scooters', 'MARKETPLACE', vehicles_id, 2),
    ('Car Parts & Accessories', 'car-parts', 'MARKETPLACE', vehicles_id, 3);
END $$;

-- =====================================================
-- SEED COMMON TAGS
-- =====================================================
INSERT INTO tags (name, slug) VALUES
-- General Tags
('urgent', 'urgent'),
('beginner-friendly', 'beginner-friendly'),
('family-friendly', 'family-friendly'),
('pet-friendly', 'pet-friendly'),
('free', 'free'),
('indoor', 'indoor'),
('outdoor', 'outdoor'),
('wheelchair-accessible', 'wheelchair-accessible'),

-- Event Tags
('kids', 'kids'),
('seniors', 'seniors'),
('networking', 'networking'),
('food-provided', 'food-provided'),
('registration-required', 'registration-required'),
('drop-in', 'drop-in'),

-- Marketplace Tags
('like-new', 'like-new'),
('vintage', 'vintage'),
('handmade', 'handmade'),
('eco-friendly', 'eco-friendly'),
('organic', 'organic'),
('local', 'local'),

-- Post Tags
('help-needed', 'help-needed'),
('lost-and-found', 'lost-and-found'),
('recommendation', 'recommendation'),
('safety', 'safety'),
('traffic', 'traffic'),
('parking', 'parking'),
('noise', 'noise');

-- =====================================================
-- SEED NOTIFICATION TEMPLATES
-- =====================================================
INSERT INTO notification_templates (
    template_name, 
    notification_type, 
    title_template, 
    message_template,
    email_subject_template,
    email_body_template,
    template_variables
) VALUES
(
    'event_reminder',
    'EVENT_REMINDER',
    'Reminder: {{event_title}}',
    'Don''t forget! {{event_title}} starts {{time_until}} at {{location}}.',
    'Reminder: {{event_title}} is coming up!',
    '<h2>Event Reminder</h2><p>This is a friendly reminder that you''re registered for:</p><h3>{{event_title}}</h3><p><strong>Time:</strong> {{event_time}}</p><p><strong>Location:</strong> {{location}}</p><p>We look forward to seeing you there!</p>',
    '{"event_title": "string", "event_time": "datetime", "location": "string", "time_until": "string"}'::jsonb
),
(
    'registration_confirmation',
    'EVENT_REGISTRATION_CONFIRMATION',
    'You''re registered for {{event_title}}',
    'Your registration for {{event_title}} is confirmed!',
    'Registration Confirmed: {{event_title}}',
    '<h2>Registration Confirmed</h2><p>You''re all set for:</p><h3>{{event_title}}</h3><p><strong>Time:</strong> {{event_time}}</p><p><strong>Location:</strong> {{location}}</p><p>You can manage your registration in your account.</p>',
    '{"event_title": "string", "event_time": "datetime", "location": "string"}'::jsonb
),
(
    'waitlist_promotion',
    'EVENT_WAITLIST_PROMOTION',
    'A spot opened up for {{event_title}}!',
    'Great news! A spot is now available for {{event_title}}. You have {{grace_period}} to confirm.',
    'You''re off the waitlist for {{event_title}}!',
    '<h2>Good News!</h2><p>A spot has opened up for:</p><h3>{{event_title}}</h3><p>You have been automatically moved from the waitlist to registered. You have {{grace_period}} to confirm your attendance.</p><p><strong>Time:</strong> {{event_time}}</p><p><strong>Location:</strong> {{location}}</p>',
    '{"event_title": "string", "event_time": "datetime", "location": "string", "grace_period": "string"}'::jsonb
),
(
    'marketplace_request',
    'MARKETPLACE_REQUEST',
    'New request for {{listing_title}}',
    '{{requester_name}} is interested in your listing "{{listing_title}}".',
    'Someone is interested in your listing',
    '<h2>New Purchase Request</h2><p>{{requester_name}} has sent you a request for:</p><h3>{{listing_title}}</h3><p><strong>Message:</strong> {{message}}</p><p>View the request and respond in your marketplace dashboard.</p>',
    '{"listing_title": "string", "requester_name": "string", "message": "string"}'::jsonb
),
(
    'offer_accepted',
    'MARKETPLACE_OFFER_ACCEPTED',
    'Your request for {{listing_title}} was accepted!',
    '{{seller_name}} accepted your request for "{{listing_title}}". Check your messages to arrange pickup.',
    'Your request was accepted!',
    '<h2>Request Accepted</h2><p>Good news! {{seller_name}} has accepted your request for:</p><h3>{{listing_title}}</h3><p>Please check your messages to coordinate pickup details.</p>',
    '{"listing_title": "string", "seller_name": "string"}'::jsonb
),
(
    'post_comment',
    'POST_COMMENT',
    'New comment on your post',
    '{{commenter_name}} commented on "{{post_title}}"',
    'New comment on your post',
    '<h2>New Comment</h2><p>{{commenter_name}} commented on your post:</p><h3>{{post_title}}</h3><p>{{comment_preview}}</p>',
    '{"post_title": "string", "commenter_name": "string", "comment_preview": "string"}'::jsonb
),
(
    'verification_approved',
    'VERIFICATION_APPROVED',
    'Your account has been verified!',
    'Congratulations! Your residency verification has been approved.',
    'Account Verification Approved',
    '<h2>Verification Approved</h2><p>Great news! Your residency verification has been approved. You now have access to all community features.</p><p>Thank you for being part of our community!</p>',
    '{}'::jsonb
);

-- =====================================================
-- CREATE DEFAULT PRIVACY & NOTIFICATION SETTINGS FUNCTION
-- =====================================================
CREATE OR REPLACE FUNCTION create_default_user_settings()
RETURNS TRIGGER AS $$
BEGIN
    -- Create default privacy settings
    INSERT INTO privacy_settings (user_id)
    VALUES (NEW.id)
    ON CONFLICT (user_id) DO NOTHING;
    
    -- Create default notification preferences
    INSERT INTO notification_preferences (user_id)
    VALUES (NEW.id)
    ON CONFLICT (user_id) DO NOTHING;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_create_default_user_settings
AFTER INSERT ON users
FOR EACH ROW EXECUTE FUNCTION create_default_user_settings();

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON FUNCTION create_default_user_settings() IS 'Automatically creates default privacy and notification settings for new users';
