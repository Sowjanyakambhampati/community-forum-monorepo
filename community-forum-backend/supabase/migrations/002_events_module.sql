-- Community Forum Events Module
-- Migration: 002_events_module
-- Description: Events, registrations, waitlist, and comments

-- Create ENUM types for events
CREATE TYPE event_status AS ENUM ('DRAFT', 'PUBLISHED', 'CANCELLED', 'COMPLETED');
CREATE TYPE registration_status AS ENUM ('REGISTERED', 'WAITLIST', 'CANCELLED', 'ATTENDED', 'NO_SHOW');
CREATE TYPE recurrence_pattern AS ENUM ('NONE', 'DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY');

-- =====================================================
-- EVENTS TABLE
-- =====================================================
CREATE TABLE events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Basic Information
    title VARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE NOT NULL,
    description TEXT NOT NULL,
    short_description VARCHAR(500),
    
    -- Categorization
    category_id UUID NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
    
    -- Creator and Neighborhood
    created_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    neighborhood_id UUID NOT NULL REFERENCES neighborhoods(id) ON DELETE CASCADE,
    
    -- Date and Time
    start_date TIMESTAMP WITH TIME ZONE NOT NULL,
    end_date TIMESTAMP WITH TIME ZONE,
    
    -- Location
    location_name VARCHAR(255) NOT NULL,
    location_address TEXT,
    location_latitude DECIMAL(10, 8),
    location_longitude DECIMAL(11, 8),
    location_details TEXT,
    
    -- Capacity Management
    capacity INTEGER,
    current_registrations INTEGER DEFAULT 0,
    waitlist_enabled BOOLEAN DEFAULT TRUE,
    waitlist_capacity INTEGER,
    current_waitlist INTEGER DEFAULT 0,
    
    -- Pricing
    price DECIMAL(10, 2) DEFAULT 0,
    is_free BOOLEAN DEFAULT TRUE,
    currency VARCHAR(3) DEFAULT 'EUR',
    
    -- Recurrence
    is_recurring BOOLEAN DEFAULT FALSE,
    recurrence_pattern recurrence_pattern DEFAULT 'NONE',
    recurrence_end_date TIMESTAMP WITH TIME ZONE,
    recurrence_data JSONB, -- For complex recurrence rules
    
    -- Status and Visibility
    status event_status DEFAULT 'PUBLISHED',
    is_featured BOOLEAN DEFAULT FALSE,
    is_private BOOLEAN DEFAULT FALSE,
    
    -- Analytics
    view_count INTEGER DEFAULT 0,
    share_count INTEGER DEFAULT 0,
    save_count INTEGER DEFAULT 0,
    
    -- Settings
    allow_comments BOOLEAN DEFAULT TRUE,
    allow_guests BOOLEAN DEFAULT FALSE,
    requires_approval BOOLEAN DEFAULT FALSE,
    send_reminders BOOLEAN DEFAULT TRUE,
    
    -- Check-in
    enable_checkin BOOLEAN DEFAULT FALSE,
    checkin_code VARCHAR(20),
    
    -- Timestamps
    published_at TIMESTAMP WITH TIME ZONE,
    cancelled_at TIMESTAMP WITH TIME ZONE,
    cancelled_reason TEXT,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    deleted_at TIMESTAMP WITH TIME ZONE,
    
    -- Constraints
    CONSTRAINT valid_event_slug CHECK (slug ~* '^[a-z0-9-]+$'),
    CONSTRAINT valid_price CHECK (price >= 0),
    CONSTRAINT valid_capacity CHECK (capacity IS NULL OR capacity > 0),
    CONSTRAINT valid_date_range CHECK (end_date IS NULL OR end_date > start_date),
    CONSTRAINT valid_registrations CHECK (current_registrations >= 0),
    CONSTRAINT valid_waitlist CHECK (current_waitlist >= 0),
    CONSTRAINT future_start_date CHECK (start_date > created_at)
);

-- Create indexes for events
CREATE INDEX idx_events_created_by ON events(created_by);
CREATE INDEX idx_events_neighborhood_id ON events(neighborhood_id);
CREATE INDEX idx_events_category_id ON events(category_id);
CREATE INDEX idx_events_start_date ON events(start_date);
CREATE INDEX idx_events_status ON events(status);
CREATE INDEX idx_events_slug ON events(slug);
CREATE INDEX idx_events_is_featured ON events(is_featured);
CREATE INDEX idx_events_deleted_at ON events(deleted_at) WHERE deleted_at IS NULL;
-- Note: Cannot use NOW() in index predicate (must be IMMUTABLE)
-- Instead, we create a simpler index that can be used for upcoming events
CREATE INDEX idx_events_upcoming ON events(start_date, status) 
    WHERE status = 'PUBLISHED' AND deleted_at IS NULL;

-- Full-text search index
CREATE INDEX idx_events_search ON events USING gin(to_tsvector('english', title || ' ' || COALESCE(description, '')));

-- =====================================================
-- EVENT IMAGES TABLE
-- =====================================================
CREATE TABLE event_images (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    
    -- Image Information
    image_url VARCHAR(500) NOT NULL,
    thumbnail_url VARCHAR(500),
    caption TEXT,
    
    -- Ordering
    display_order INTEGER DEFAULT 0,
    is_primary BOOLEAN DEFAULT FALSE,
    
    -- Metadata
    file_size INTEGER,
    mime_type VARCHAR(50),
    width INTEGER,
    height INTEGER,
    
    -- Upload tracking
    uploaded_by UUID REFERENCES users(id) ON DELETE SET NULL,
    uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_event_images_event_id ON event_images(event_id);
CREATE INDEX idx_event_images_is_primary ON event_images(is_primary);

-- =====================================================
-- EVENT TAGS TABLE (Many-to-Many)
-- =====================================================
CREATE TABLE event_tags (
    event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    tag_id UUID NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    PRIMARY KEY (event_id, tag_id)
);

CREATE INDEX idx_event_tags_event_id ON event_tags(event_id);
CREATE INDEX idx_event_tags_tag_id ON event_tags(tag_id);

-- =====================================================
-- EVENT REGISTRATIONS TABLE
-- =====================================================
CREATE TABLE event_registrations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Registration Status
    status registration_status DEFAULT 'REGISTERED',
    
    -- Waitlist Management
    waitlist_position INTEGER,
    promoted_from_waitlist_at TIMESTAMP WITH TIME ZONE,
    
    -- Additional Information
    notes TEXT,
    emergency_contact VARCHAR(255),
    special_requirements TEXT,
    
    -- Guest Information (if allowed)
    guest_count INTEGER DEFAULT 0,
    guest_names TEXT[],
    
    -- Check-in
    checked_in BOOLEAN DEFAULT FALSE,
    checked_in_at TIMESTAMP WITH TIME ZONE,
    
    -- Cancellation
    cancelled_at TIMESTAMP WITH TIME ZONE,
    cancellation_reason TEXT,
    
    -- Timestamps
    registered_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT unique_event_user_registration UNIQUE(event_id, user_id),
    CONSTRAINT valid_guest_count CHECK (guest_count >= 0)
);

CREATE INDEX idx_event_registrations_event_id ON event_registrations(event_id);
CREATE INDEX idx_event_registrations_user_id ON event_registrations(user_id);
CREATE INDEX idx_event_registrations_status ON event_registrations(status);
CREATE INDEX idx_event_registrations_waitlist ON event_registrations(event_id, status, waitlist_position) 
    WHERE status = 'WAITLIST';

-- =====================================================
-- EVENT COMMENTS TABLE
-- =====================================================
CREATE TABLE event_comments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Comment Content
    content TEXT NOT NULL,
    
    -- Threading
    parent_comment_id UUID REFERENCES event_comments(id) ON DELETE CASCADE,
    
    -- Moderation
    is_edited BOOLEAN DEFAULT FALSE,
    edited_at TIMESTAMP WITH TIME ZONE,
    
    is_deleted BOOLEAN DEFAULT FALSE,
    deleted_at TIMESTAMP WITH TIME ZONE,
    
    is_reported BOOLEAN DEFAULT FALSE,
    report_count INTEGER DEFAULT 0,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT valid_comment_length CHECK (LENGTH(content) >= 1 AND LENGTH(content) <= 2000)
);

CREATE INDEX idx_event_comments_event_id ON event_comments(event_id);
CREATE INDEX idx_event_comments_user_id ON event_comments(user_id);
CREATE INDEX idx_event_comments_parent_id ON event_comments(parent_comment_id);
CREATE INDEX idx_event_comments_created_at ON event_comments(created_at);

-- =====================================================
-- EVENT SAVED TABLE (Bookmarks)
-- =====================================================
CREATE TABLE event_saved (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    PRIMARY KEY (user_id, event_id)
);

CREATE INDEX idx_event_saved_user_id ON event_saved(user_id);
CREATE INDEX idx_event_saved_event_id ON event_saved(event_id);

-- =====================================================
-- FUNCTIONS AND TRIGGERS
-- =====================================================

-- Function to update event registration counts
CREATE OR REPLACE FUNCTION update_event_registration_counts()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.status = 'REGISTERED' THEN
            UPDATE events SET current_registrations = current_registrations + 1 + COALESCE(NEW.guest_count, 0)
            WHERE id = NEW.event_id;
        ELSIF NEW.status = 'WAITLIST' THEN
            UPDATE events SET current_waitlist = current_waitlist + 1
            WHERE id = NEW.event_id;
        END IF;
    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.status = 'REGISTERED' AND NEW.status != 'REGISTERED' THEN
            UPDATE events SET current_registrations = current_registrations - 1 - COALESCE(OLD.guest_count, 0)
            WHERE id = OLD.event_id;
        ELSIF OLD.status != 'REGISTERED' AND NEW.status = 'REGISTERED' THEN
            UPDATE events SET current_registrations = current_registrations + 1 + COALESCE(NEW.guest_count, 0)
            WHERE id = NEW.event_id;
        END IF;
        
        IF OLD.status = 'WAITLIST' AND NEW.status != 'WAITLIST' THEN
            UPDATE events SET current_waitlist = current_waitlist - 1
            WHERE id = OLD.event_id;
        ELSIF OLD.status != 'WAITLIST' AND NEW.status = 'WAITLIST' THEN
            UPDATE events SET current_waitlist = current_waitlist + 1
            WHERE id = NEW.event_id;
        END IF;
    ELSIF TG_OP = 'DELETE' THEN
        IF OLD.status = 'REGISTERED' THEN
            UPDATE events SET current_registrations = current_registrations - 1 - COALESCE(OLD.guest_count, 0)
            WHERE id = OLD.event_id;
        ELSIF OLD.status = 'WAITLIST' THEN
            UPDATE events SET current_waitlist = current_waitlist - 1
            WHERE id = OLD.event_id;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_event_registration_counts
AFTER INSERT OR UPDATE OR DELETE ON event_registrations
FOR EACH ROW EXECUTE FUNCTION update_event_registration_counts();

-- Function to update event saved count
CREATE OR REPLACE FUNCTION update_event_save_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE events SET save_count = save_count + 1 WHERE id = NEW.event_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE events SET save_count = save_count - 1 WHERE id = OLD.event_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_event_save_count
AFTER INSERT OR DELETE ON event_saved
FOR EACH ROW EXECUTE FUNCTION update_event_save_count();

-- Add updated_at trigger
CREATE TRIGGER update_events_updated_at BEFORE UPDATE ON events
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_event_registrations_updated_at BEFORE UPDATE ON event_registrations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_event_comments_updated_at BEFORE UPDATE ON event_comments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON TABLE events IS 'Community events with registration and waitlist management';
COMMENT ON TABLE event_images IS 'Event photos and media';
COMMENT ON TABLE event_registrations IS 'Event attendance registrations with waitlist support';
COMMENT ON TABLE event_comments IS 'Comments and Q&A for events';
COMMENT ON TABLE event_saved IS 'User bookmarked events';
COMMENT ON TABLE event_tags IS 'Many-to-many relationship between events and tags';
