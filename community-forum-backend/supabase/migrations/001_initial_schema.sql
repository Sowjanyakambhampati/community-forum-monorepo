-- Community Forum Initial Database Schema
-- Migration: 001_initial_schema
-- Description: Core tables for users, neighborhoods, and base structure

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- Create ENUM types
CREATE TYPE user_role AS ENUM ('USER', 'ADMIN', 'MODERATOR', 'COMMUNITY_LEADER', 'BUSINESS');
CREATE TYPE verification_status AS ENUM ('PENDING', 'VERIFIED', 'REJECTED');
CREATE TYPE verification_method AS ENUM ('ADDRESS', 'UTILITY_BILL', 'DIGID', 'NEIGHBOR_VOUCH');

-- =====================================================
-- USERS TABLE
-- =====================================================
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) UNIQUE NOT NULL,
    username VARCHAR(50) UNIQUE NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    avatar_url VARCHAR(500),
    phone VARCHAR(20),
    bio TEXT,
    
    -- Role and Status
    role user_role DEFAULT 'USER' NOT NULL,
    is_verified BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    is_admin BOOLEAN DEFAULT FALSE,
    
    -- Reputation and Trust
    reputation_score INTEGER DEFAULT 0,
    trust_level INTEGER DEFAULT 1,
    
    -- Neighborhood Association
    neighborhood_id UUID,
    street_name VARCHAR(255),
    
    -- Authentication
    email_verified BOOLEAN DEFAULT FALSE,
    email_verified_at TIMESTAMP WITH TIME ZONE,
    two_factor_enabled BOOLEAN DEFAULT FALSE,
    two_factor_secret VARCHAR(255),
    
    -- Login tracking
    last_login_at TIMESTAMP WITH TIME ZONE,
    last_active_at TIMESTAMP WITH TIME ZONE,
    login_count INTEGER DEFAULT 0,
    
    -- Terms and Privacy
    terms_accepted BOOLEAN DEFAULT FALSE,
    terms_accepted_at TIMESTAMP WITH TIME ZONE,
    privacy_policy_accepted BOOLEAN DEFAULT FALSE,
    privacy_policy_accepted_at TIMESTAMP WITH TIME ZONE,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    deleted_at TIMESTAMP WITH TIME ZONE,
    
    -- Constraints
    CONSTRAINT valid_email CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    CONSTRAINT valid_username CHECK (username ~* '^[a-zA-Z0-9_-]{3,50}$'),
    CONSTRAINT valid_reputation CHECK (reputation_score >= 0),
    CONSTRAINT valid_trust_level CHECK (trust_level >= 1 AND trust_level <= 5)
);

-- Create indexes for users
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_users_neighborhood_id ON users(neighborhood_id);
CREATE INDEX idx_users_is_verified ON users(is_verified);
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_users_created_at ON users(created_at);
CREATE INDEX idx_users_deleted_at ON users(deleted_at) WHERE deleted_at IS NULL;

-- =====================================================
-- NEIGHBORHOODS TABLE
-- =====================================================
CREATE TABLE neighborhoods (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE NOT NULL,
    
    -- Geographic Information
    city VARCHAR(100) NOT NULL,
    district VARCHAR(100),
    postal_code VARCHAR(20),
    
    -- Description
    description TEXT,
    short_description VARCHAR(500),
    
    -- Geographic Boundaries (GeoJSON)
    boundary_coordinates JSONB,
    center_latitude DECIMAL(10, 8),
    center_longitude DECIMAL(11, 8),
    
    -- Statistics
    member_count INTEGER DEFAULT 0,
    active_member_count INTEGER DEFAULT 0,
    
    -- Images
    cover_image_url VARCHAR(500),
    thumbnail_url VARCHAR(500),
    
    -- Settings
    is_active BOOLEAN DEFAULT TRUE,
    requires_approval BOOLEAN DEFAULT FALSE,
    
    -- Community Rules
    community_rules TEXT,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT valid_slug CHECK (slug ~* '^[a-z0-9-]+$')
);

-- Create indexes for neighborhoods
CREATE INDEX idx_neighborhoods_city ON neighborhoods(city);
CREATE INDEX idx_neighborhoods_slug ON neighborhoods(slug);
CREATE INDEX idx_neighborhoods_is_active ON neighborhoods(is_active);
CREATE INDEX idx_neighborhoods_postal_code ON neighborhoods(postal_code);

-- Add foreign key for users.neighborhood_id
ALTER TABLE users 
ADD CONSTRAINT fk_users_neighborhood 
FOREIGN KEY (neighborhood_id) 
REFERENCES neighborhoods(id) 
ON DELETE SET NULL;

-- =====================================================
-- USER VERIFICATIONS TABLE
-- =====================================================
CREATE TABLE user_verifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Verification Details
    verification_method verification_method NOT NULL,
    verification_status verification_status DEFAULT 'PENDING',
    
    -- Address Information
    address_line1 VARCHAR(255),
    address_line2 VARCHAR(255),
    city VARCHAR(100),
    postal_code VARCHAR(20),
    
    -- Document Upload
    document_url VARCHAR(500),
    document_type VARCHAR(50),
    
    -- Neighbor Vouching
    vouched_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    vouch_comment TEXT,
    
    -- Review
    reviewed_by_admin_id UUID REFERENCES users(id) ON DELETE SET NULL,
    reviewed_at TIMESTAMP WITH TIME ZONE,
    rejection_reason TEXT,
    
    -- Timestamps
    submitted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    verified_at TIMESTAMP WITH TIME ZONE,
    expires_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_user_verifications_user_id ON user_verifications(user_id);
CREATE INDEX idx_user_verifications_status ON user_verifications(verification_status);
CREATE INDEX idx_user_verifications_submitted_at ON user_verifications(submitted_at);

-- =====================================================
-- PRIVACY SETTINGS TABLE
-- =====================================================
CREATE TABLE privacy_settings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Profile Visibility
    profile_visibility VARCHAR(20) DEFAULT 'NEIGHBORS_ONLY' CHECK (profile_visibility IN ('PUBLIC', 'NEIGHBORS_ONLY', 'PRIVATE')),
    email_visible BOOLEAN DEFAULT FALSE,
    phone_visible BOOLEAN DEFAULT FALSE,
    
    -- Activity Sharing
    activity_sharing VARCHAR(20) DEFAULT 'LIMITED' CHECK (activity_sharing IN ('ALL', 'LIMITED', 'NONE')),
    show_last_active BOOLEAN DEFAULT TRUE,
    
    -- Location
    location_precision VARCHAR(20) DEFAULT 'APPROXIMATE' CHECK (location_precision IN ('EXACT', 'APPROXIMATE', 'HIDDEN')),
    show_neighborhood BOOLEAN DEFAULT TRUE,
    show_street BOOLEAN DEFAULT FALSE,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_privacy_settings_user_id ON privacy_settings(user_id);

-- =====================================================
-- NOTIFICATION PREFERENCES TABLE
-- =====================================================
CREATE TABLE notification_preferences (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Email Notifications
    email_enabled BOOLEAN DEFAULT TRUE,
    email_frequency VARCHAR(20) DEFAULT 'INSTANT' CHECK (email_frequency IN ('INSTANT', 'DAILY', 'WEEKLY')),
    
    -- Push Notifications
    push_enabled BOOLEAN DEFAULT TRUE,
    
    -- SMS Notifications
    sms_enabled BOOLEAN DEFAULT FALSE,
    
    -- Specific Notification Types
    event_reminders BOOLEAN DEFAULT TRUE,
    event_reminder_hours INTEGER DEFAULT 24,
    
    registration_confirmations BOOLEAN DEFAULT TRUE,
    waitlist_promotions BOOLEAN DEFAULT TRUE,
    new_messages BOOLEAN DEFAULT TRUE,
    post_replies BOOLEAN DEFAULT TRUE,
    mentions BOOLEAN DEFAULT TRUE,
    system_alerts BOOLEAN DEFAULT TRUE,
    
    -- Marketplace Notifications
    marketplace_requests BOOLEAN DEFAULT TRUE,
    marketplace_offers BOOLEAN DEFAULT TRUE,
    
    -- Quiet Hours
    quiet_hours_enabled BOOLEAN DEFAULT TRUE,
    quiet_hours_start TIME DEFAULT '22:00:00',
    quiet_hours_end TIME DEFAULT '08:00:00',
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_notification_preferences_user_id ON notification_preferences(user_id);

-- =====================================================
-- CATEGORIES TABLE (for Events and Marketplace)
-- =====================================================
CREATE TABLE categories (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    
    -- Category Type
    category_type VARCHAR(20) NOT NULL CHECK (category_type IN ('EVENT', 'MARKETPLACE')),
    
    -- Display
    description TEXT,
    icon VARCHAR(50),
    color VARCHAR(20),
    
    -- Hierarchy
    parent_id UUID REFERENCES categories(id) ON DELETE SET NULL,
    display_order INTEGER DEFAULT 0,
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT valid_category_slug CHECK (slug ~* '^[a-z0-9-]+$')
);

CREATE INDEX idx_categories_type ON categories(category_type);
CREATE INDEX idx_categories_parent_id ON categories(parent_id);
CREATE INDEX idx_categories_slug ON categories(slug);
CREATE INDEX idx_categories_active ON categories(is_active);

-- =====================================================
-- TAGS TABLE
-- =====================================================
CREATE TABLE tags (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(50) UNIQUE NOT NULL,
    slug VARCHAR(50) UNIQUE NOT NULL,
    
    -- Usage tracking
    usage_count INTEGER DEFAULT 0,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT valid_tag_slug CHECK (slug ~* '^[a-z0-9-]+$')
);

CREATE INDEX idx_tags_name ON tags(name);
CREATE INDEX idx_tags_slug ON tags(slug);
CREATE INDEX idx_tags_usage_count ON tags(usage_count DESC);

-- =====================================================
-- TRIGGERS FOR UPDATED_AT
-- =====================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_neighborhoods_updated_at BEFORE UPDATE ON neighborhoods
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_user_verifications_updated_at BEFORE UPDATE ON user_verifications
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_privacy_settings_updated_at BEFORE UPDATE ON privacy_settings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_notification_preferences_updated_at BEFORE UPDATE ON notification_preferences
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_categories_updated_at BEFORE UPDATE ON categories
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON TABLE users IS 'Core user accounts with authentication and profile information';
COMMENT ON TABLE neighborhoods IS 'Geographic neighborhood definitions with boundaries';
COMMENT ON TABLE user_verifications IS 'Residency verification records';
COMMENT ON TABLE privacy_settings IS 'User privacy preferences';
COMMENT ON TABLE notification_preferences IS 'User notification settings';
COMMENT ON TABLE categories IS 'Categories for events and marketplace items';
COMMENT ON TABLE tags IS 'Flexible tagging system for content';
