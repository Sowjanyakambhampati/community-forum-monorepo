-- Community Forum Advanced Features
-- Migration: 007_advanced_features
-- Description: Polls, surveys, messaging, and shared resources

-- Create ENUM types
CREATE TYPE poll_status AS ENUM ('ACTIVE', 'CLOSED', 'DRAFT');
CREATE TYPE message_status AS ENUM ('SENT', 'DELIVERED', 'READ', 'DELETED');

-- =====================================================
-- POLLS TABLE
-- =====================================================
CREATE TABLE polls (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Basic Information
    title VARCHAR(255) NOT NULL,
    description TEXT,
    
    -- Creator
    created_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    neighborhood_id UUID NOT NULL REFERENCES neighborhoods(id) ON DELETE CASCADE,
    
    -- Related Entity (optional - can be attached to events or posts)
    related_entity_type VARCHAR(50),
    related_entity_id UUID,
    
    -- Poll Settings
    status poll_status DEFAULT 'ACTIVE',
    allow_multiple_choices BOOLEAN DEFAULT FALSE,
    show_results_before_voting BOOLEAN DEFAULT FALSE,
    anonymous_voting BOOLEAN DEFAULT TRUE,
    
    -- Duration
    starts_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    ends_at TIMESTAMP WITH TIME ZONE,
    
    -- Analytics
    total_votes INTEGER DEFAULT 0,
    total_voters INTEGER DEFAULT 0,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_polls_created_by ON polls(created_by);
CREATE INDEX idx_polls_neighborhood_id ON polls(neighborhood_id);
CREATE INDEX idx_polls_status ON polls(status);
CREATE INDEX idx_polls_related_entity ON polls(related_entity_type, related_entity_id);
CREATE INDEX idx_polls_ends_at ON polls(ends_at);

-- =====================================================
-- POLL OPTIONS TABLE
-- =====================================================
CREATE TABLE poll_options (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    poll_id UUID NOT NULL REFERENCES polls(id) ON DELETE CASCADE,
    
    -- Option Details
    option_text VARCHAR(255) NOT NULL,
    description TEXT,
    
    -- Display
    display_order INTEGER DEFAULT 0,
    
    -- Vote Count
    vote_count INTEGER DEFAULT 0,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_poll_options_poll_id ON poll_options(poll_id);
CREATE INDEX idx_poll_options_display_order ON poll_options(poll_id, display_order);

-- =====================================================
-- POLL VOTES TABLE
-- =====================================================
CREATE TABLE poll_votes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    poll_id UUID NOT NULL REFERENCES polls(id) ON DELETE CASCADE,
    option_id UUID NOT NULL REFERENCES poll_options(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Timestamps
    voted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- For single-choice polls, one vote per user per poll
    CONSTRAINT unique_user_poll_option UNIQUE(poll_id, option_id, user_id)
);

CREATE INDEX idx_poll_votes_poll_id ON poll_votes(poll_id);
CREATE INDEX idx_poll_votes_option_id ON poll_votes(option_id);
CREATE INDEX idx_poll_votes_user_id ON poll_votes(user_id);

-- =====================================================
-- DIRECT MESSAGES TABLE
-- =====================================================
CREATE TABLE direct_messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Participants
    sender_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    recipient_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Message Content
    content TEXT NOT NULL,
    
    -- Related Entity (optional - can reference listing, event, etc.)
    related_entity_type VARCHAR(50),
    related_entity_id UUID,
    
    -- Status
    status message_status DEFAULT 'SENT',
    
    -- Read Status
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMP WITH TIME ZONE,
    
    -- Deletion (soft delete for each side)
    deleted_by_sender BOOLEAN DEFAULT FALSE,
    deleted_by_recipient BOOLEAN DEFAULT FALSE,
    
    -- Timestamps
    sent_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT valid_message_length CHECK (LENGTH(content) >= 1 AND LENGTH(content) <= 5000),
    CONSTRAINT different_sender_recipient CHECK (sender_id != recipient_id)
);

CREATE INDEX idx_direct_messages_sender_id ON direct_messages(sender_id);
CREATE INDEX idx_direct_messages_recipient_id ON direct_messages(recipient_id);
CREATE INDEX idx_direct_messages_conversation ON direct_messages(sender_id, recipient_id, created_at);
CREATE INDEX idx_direct_messages_unread ON direct_messages(recipient_id, is_read) 
    WHERE is_read = FALSE;

-- =====================================================
-- MESSAGE ATTACHMENTS TABLE
-- =====================================================
CREATE TABLE message_attachments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    message_id UUID NOT NULL REFERENCES direct_messages(id) ON DELETE CASCADE,
    
    -- File Information
    file_url VARCHAR(500) NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    file_type VARCHAR(50),
    file_size INTEGER,
    mime_type VARCHAR(100),
    
    -- Image metadata
    is_image BOOLEAN DEFAULT FALSE,
    thumbnail_url VARCHAR(500),
    width INTEGER,
    height INTEGER,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_message_attachments_message_id ON message_attachments(message_id);

-- =====================================================
-- CONVERSATIONS TABLE (for grouping messages)
-- =====================================================
CREATE TABLE conversations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Participants
    user1_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    user2_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Last Message
    last_message_id UUID REFERENCES direct_messages(id) ON DELETE SET NULL,
    last_message_at TIMESTAMP WITH TIME ZONE,
    
    -- Unread Counts
    user1_unread_count INTEGER DEFAULT 0,
    user2_unread_count INTEGER DEFAULT 0,
    
    -- Archive Status
    user1_archived BOOLEAN DEFAULT FALSE,
    user2_archived BOOLEAN DEFAULT FALSE,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT unique_conversation_participants UNIQUE(user1_id, user2_id),
    CONSTRAINT different_conversation_users CHECK (user1_id < user2_id)
);

CREATE INDEX idx_conversations_user1_id ON conversations(user1_id);
CREATE INDEX idx_conversations_user2_id ON conversations(user2_id);
CREATE INDEX idx_conversations_last_message_at ON conversations(last_message_at);

-- =====================================================
-- INTEREST GROUPS TABLE
-- =====================================================
CREATE TABLE interest_groups (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Basic Information
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE NOT NULL,
    description TEXT,
    
    -- Group Settings
    neighborhood_id UUID REFERENCES neighborhoods(id) ON DELETE CASCADE,
    is_public BOOLEAN DEFAULT TRUE,
    requires_approval BOOLEAN DEFAULT FALSE,
    
    -- Creator
    created_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Images
    cover_image_url VARCHAR(500),
    icon_url VARCHAR(500),
    
    -- Statistics
    member_count INTEGER DEFAULT 0,
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT valid_group_slug CHECK (slug ~* '^[a-z0-9-]+$')
);

CREATE INDEX idx_interest_groups_neighborhood_id ON interest_groups(neighborhood_id);
CREATE INDEX idx_interest_groups_created_by ON interest_groups(created_by);
CREATE INDEX idx_interest_groups_slug ON interest_groups(slug);
CREATE INDEX idx_interest_groups_is_public ON interest_groups(is_public);

-- =====================================================
-- INTEREST GROUP MEMBERS TABLE
-- =====================================================
CREATE TABLE interest_group_members (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    group_id UUID NOT NULL REFERENCES interest_groups(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Role in Group
    role VARCHAR(20) DEFAULT 'MEMBER' CHECK (role IN ('OWNER', 'ADMIN', 'MODERATOR', 'MEMBER')),
    
    -- Status
    status VARCHAR(20) DEFAULT 'ACTIVE' CHECK (status IN ('PENDING', 'ACTIVE', 'BANNED')),
    
    -- Timestamps
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT unique_group_member UNIQUE(group_id, user_id)
);

CREATE INDEX idx_interest_group_members_group_id ON interest_group_members(group_id);
CREATE INDEX idx_interest_group_members_user_id ON interest_group_members(user_id);
CREATE INDEX idx_interest_group_members_role ON interest_group_members(role);

-- =====================================================
-- SHARED RESOURCES TABLE (Tool Library, etc.)
-- =====================================================
CREATE TABLE shared_resources (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Resource Details
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE NOT NULL,
    description TEXT,
    category VARCHAR(50) NOT NULL CHECK (category IN ('TOOL', 'EQUIPMENT', 'SPACE', 'VEHICLE', 'OTHER')),
    
    -- Owner
    owner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    neighborhood_id UUID NOT NULL REFERENCES neighborhoods(id) ON DELETE CASCADE,
    
    -- Availability
    is_available BOOLEAN DEFAULT TRUE,
    
    -- Borrowing Terms
    max_borrow_days INTEGER,
    requires_deposit BOOLEAN DEFAULT FALSE,
    deposit_amount DECIMAL(10, 2),
    
    -- Images
    images JSONB,
    
    -- Condition
    condition item_condition,
    
    -- Location
    pickup_location TEXT,
    
    -- Statistics
    total_borrows INTEGER DEFAULT 0,
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT valid_resource_slug CHECK (slug ~* '^[a-z0-9-]+$')
);

CREATE INDEX idx_shared_resources_owner_id ON shared_resources(owner_id);
CREATE INDEX idx_shared_resources_neighborhood_id ON shared_resources(neighborhood_id);
CREATE INDEX idx_shared_resources_category ON shared_resources(category);
CREATE INDEX idx_shared_resources_is_available ON shared_resources(is_available);

-- =====================================================
-- RESOURCE BOOKINGS TABLE
-- =====================================================
CREATE TABLE resource_bookings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resource_id UUID NOT NULL REFERENCES shared_resources(id) ON DELETE CASCADE,
    
    -- Borrower
    borrower_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Booking Details
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    purpose TEXT,
    
    -- Status
    status VARCHAR(20) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED', 'ACTIVE', 'COMPLETED', 'CANCELLED')),
    
    -- Response from Owner
    owner_response TEXT,
    responded_at TIMESTAMP WITH TIME ZONE,
    
    -- Return
    returned_at TIMESTAMP WITH TIME ZONE,
    return_condition TEXT,
    
    -- Timestamps
    requested_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT valid_booking_dates CHECK (end_date >= start_date)
);

CREATE INDEX idx_resource_bookings_resource_id ON resource_bookings(resource_id);
CREATE INDEX idx_resource_bookings_borrower_id ON resource_bookings(borrower_id);
CREATE INDEX idx_resource_bookings_status ON resource_bookings(status);
CREATE INDEX idx_resource_bookings_dates ON resource_bookings(start_date, end_date);

-- =====================================================
-- FUNCTIONS AND TRIGGERS
-- =====================================================

-- Function to update poll vote counts
CREATE OR REPLACE FUNCTION update_poll_vote_counts()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        -- Increment option vote count
        UPDATE poll_options SET vote_count = vote_count + 1 WHERE id = NEW.option_id;
        
        -- Update poll total votes and voters
        UPDATE polls SET total_votes = total_votes + 1 WHERE id = NEW.poll_id;
        UPDATE polls 
        SET total_voters = (SELECT COUNT(DISTINCT user_id) FROM poll_votes WHERE poll_id = NEW.poll_id)
        WHERE id = NEW.poll_id;
        
    ELSIF TG_OP = 'DELETE' THEN
        -- Decrement option vote count
        UPDATE poll_options SET vote_count = vote_count - 1 WHERE id = OLD.option_id;
        
        -- Update poll total votes and voters
        UPDATE polls SET total_votes = total_votes - 1 WHERE id = OLD.poll_id;
        UPDATE polls 
        SET total_voters = (SELECT COUNT(DISTINCT user_id) FROM poll_votes WHERE poll_id = OLD.poll_id)
        WHERE id = OLD.poll_id;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_poll_vote_counts
AFTER INSERT OR DELETE ON poll_votes
FOR EACH ROW EXECUTE FUNCTION update_poll_vote_counts();

-- Function to update conversation on new message
CREATE OR REPLACE FUNCTION update_conversation_on_message()
RETURNS TRIGGER AS $$
DECLARE
    conv_user1_id UUID;
    conv_user2_id UUID;
BEGIN
    -- Determine user order (smaller ID first)
    IF NEW.sender_id < NEW.recipient_id THEN
        conv_user1_id := NEW.sender_id;
        conv_user2_id := NEW.recipient_id;
    ELSE
        conv_user1_id := NEW.recipient_id;
        conv_user2_id := NEW.sender_id;
    END IF;
    
    -- Insert or update conversation
    INSERT INTO conversations (user1_id, user2_id, last_message_id, last_message_at)
    VALUES (conv_user1_id, conv_user2_id, NEW.id, NEW.sent_at)
    ON CONFLICT (user1_id, user2_id) 
    DO UPDATE SET 
        last_message_id = NEW.id,
        last_message_at = NEW.sent_at,
        user1_unread_count = CASE 
            WHEN conv_user1_id = NEW.recipient_id THEN conversations.user1_unread_count + 1
            ELSE conversations.user1_unread_count 
        END,
        user2_unread_count = CASE 
            WHEN conv_user2_id = NEW.recipient_id THEN conversations.user2_unread_count + 1
            ELSE conversations.user2_unread_count 
        END,
        updated_at = NOW();
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_conversation_on_message
AFTER INSERT ON direct_messages
FOR EACH ROW EXECUTE FUNCTION update_conversation_on_message();

-- Function to update interest group member count
CREATE OR REPLACE FUNCTION update_interest_group_member_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' AND NEW.status = 'ACTIVE' THEN
        UPDATE interest_groups SET member_count = member_count + 1 WHERE id = NEW.group_id;
    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.status != 'ACTIVE' AND NEW.status = 'ACTIVE' THEN
            UPDATE interest_groups SET member_count = member_count + 1 WHERE id = NEW.group_id;
        ELSIF OLD.status = 'ACTIVE' AND NEW.status != 'ACTIVE' THEN
            UPDATE interest_groups SET member_count = member_count - 1 WHERE id = NEW.group_id;
        END IF;
    ELSIF TG_OP = 'DELETE' AND OLD.status = 'ACTIVE' THEN
        UPDATE interest_groups SET member_count = member_count - 1 WHERE id = OLD.group_id;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_interest_group_member_count
AFTER INSERT OR UPDATE OR DELETE ON interest_group_members
FOR EACH ROW EXECUTE FUNCTION update_interest_group_member_count();

-- Add updated_at triggers
CREATE TRIGGER update_polls_updated_at BEFORE UPDATE ON polls
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_conversations_updated_at BEFORE UPDATE ON conversations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_interest_groups_updated_at BEFORE UPDATE ON interest_groups
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_shared_resources_updated_at BEFORE UPDATE ON shared_resources
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_resource_bookings_updated_at BEFORE UPDATE ON resource_bookings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON TABLE polls IS 'Community polls and surveys';
COMMENT ON TABLE poll_options IS 'Options for polls';
COMMENT ON TABLE poll_votes IS 'User votes on poll options';
COMMENT ON TABLE direct_messages IS 'Private messages between users';
COMMENT ON TABLE conversations IS 'Conversation threads between users';
COMMENT ON TABLE interest_groups IS 'Topic-based community groups';
COMMENT ON TABLE interest_group_members IS 'Members of interest groups';
COMMENT ON TABLE shared_resources IS 'Community shared tools and resources';
COMMENT ON TABLE resource_bookings IS 'Bookings for shared resources';
