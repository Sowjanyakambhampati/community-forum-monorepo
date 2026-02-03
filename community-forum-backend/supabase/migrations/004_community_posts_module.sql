-- Community Forum Posts Module
-- Migration: 004_community_posts_module
-- Description: Community posts, comments, and reactions

-- Create ENUM types for community posts
CREATE TYPE post_category AS ENUM ('SERVICE', 'ISSUE', 'QUESTION', 'ANNOUNCEMENT');
CREATE TYPE post_status AS ENUM ('PUBLISHED', 'HIDDEN', 'DELETED', 'UNDER_REVIEW');
CREATE TYPE reaction_type AS ENUM ('LIKE', 'HELPFUL', 'THANKS', 'LOVE', 'CELEBRATE');

-- =====================================================
-- COMMUNITY POSTS TABLE
-- =====================================================
CREATE TABLE community_posts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Basic Information
    title VARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE NOT NULL,
    content TEXT NOT NULL,
    
    -- Categorization
    category post_category NOT NULL,
    
    -- Author and Location
    author_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    neighborhood_id UUID NOT NULL REFERENCES neighborhoods(id) ON DELETE CASCADE,
    
    -- Location tagging (optional specific location reference)
    location_name VARCHAR(255),
    location_latitude DECIMAL(10, 8),
    location_longitude DECIMAL(11, 8),
    
    -- Status
    status post_status DEFAULT 'PUBLISHED',
    
    -- Pinning
    is_pinned BOOLEAN DEFAULT FALSE,
    pinned_at TIMESTAMP WITH TIME ZONE,
    pinned_until TIMESTAMP WITH TIME ZONE,
    pinned_by_admin_id UUID REFERENCES users(id) ON DELETE SET NULL,
    
    -- Analytics
    view_count INTEGER DEFAULT 0,
    comment_count INTEGER DEFAULT 0,
    reaction_count INTEGER DEFAULT 0,
    share_count INTEGER DEFAULT 0,
    
    -- Moderation
    is_reported BOOLEAN DEFAULT FALSE,
    report_count INTEGER DEFAULT 0,
    
    -- Editing
    is_edited BOOLEAN DEFAULT FALSE,
    edited_at TIMESTAMP WITH TIME ZONE,
    edit_reason TEXT,
    
    -- Settings
    allow_comments BOOLEAN DEFAULT TRUE,
    
    -- Resolution (for ISSUE and QUESTION types)
    is_resolved BOOLEAN DEFAULT FALSE,
    resolved_at TIMESTAMP WITH TIME ZONE,
    resolved_by_comment_id UUID,
    
    -- Timestamps
    published_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    deleted_at TIMESTAMP WITH TIME ZONE,
    
    -- Constraints
    CONSTRAINT valid_post_slug CHECK (slug ~* '^[a-z0-9-]+$'),
    CONSTRAINT valid_title_length CHECK (LENGTH(title) >= 3 AND LENGTH(title) <= 255),
    CONSTRAINT valid_content_length CHECK (LENGTH(content) >= 10 AND LENGTH(content) <= 10000)
);

-- Create indexes for community_posts
CREATE INDEX idx_community_posts_author_id ON community_posts(author_id);
CREATE INDEX idx_community_posts_neighborhood_id ON community_posts(neighborhood_id);
CREATE INDEX idx_community_posts_category ON community_posts(category);
CREATE INDEX idx_community_posts_status ON community_posts(status);
CREATE INDEX idx_community_posts_is_pinned ON community_posts(is_pinned, pinned_until) 
    WHERE is_pinned = TRUE;
CREATE INDEX idx_community_posts_created_at ON community_posts(created_at);
CREATE INDEX idx_community_posts_deleted_at ON community_posts(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_community_posts_slug ON community_posts(slug);

-- Full-text search index
CREATE INDEX idx_community_posts_search ON community_posts 
    USING gin(to_tsvector('english', title || ' ' || COALESCE(content, '')));

-- =====================================================
-- COMMUNITY POST IMAGES TABLE
-- =====================================================
CREATE TABLE community_post_images (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    post_id UUID NOT NULL REFERENCES community_posts(id) ON DELETE CASCADE,
    
    -- Image Information
    image_url VARCHAR(500) NOT NULL,
    thumbnail_url VARCHAR(500),
    caption TEXT,
    
    -- Ordering
    display_order INTEGER DEFAULT 0,
    
    -- Metadata
    file_size INTEGER,
    mime_type VARCHAR(50),
    width INTEGER,
    height INTEGER,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_community_post_images_post_id ON community_post_images(post_id);
CREATE INDEX idx_community_post_images_display_order ON community_post_images(post_id, display_order);

-- =====================================================
-- COMMUNITY POST ATTACHMENTS TABLE
-- =====================================================
CREATE TABLE community_post_attachments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    post_id UUID NOT NULL REFERENCES community_posts(id) ON DELETE CASCADE,
    
    -- File Information
    file_url VARCHAR(500) NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    file_type VARCHAR(50),
    file_size INTEGER,
    mime_type VARCHAR(100),
    
    -- Display
    display_order INTEGER DEFAULT 0,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_community_post_attachments_post_id ON community_post_attachments(post_id);

-- =====================================================
-- COMMUNITY POST TAGS TABLE (Many-to-Many)
-- =====================================================
CREATE TABLE community_post_tags (
    post_id UUID NOT NULL REFERENCES community_posts(id) ON DELETE CASCADE,
    tag_id UUID NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    PRIMARY KEY (post_id, tag_id)
);

CREATE INDEX idx_community_post_tags_post_id ON community_post_tags(post_id);
CREATE INDEX idx_community_post_tags_tag_id ON community_post_tags(tag_id);

-- =====================================================
-- COMMUNITY POST COMMENTS TABLE
-- =====================================================
CREATE TABLE community_post_comments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    post_id UUID NOT NULL REFERENCES community_posts(id) ON DELETE CASCADE,
    author_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Comment Content
    content TEXT NOT NULL,
    
    -- Threading (nested comments)
    parent_comment_id UUID REFERENCES community_post_comments(id) ON DELETE CASCADE,
    thread_depth INTEGER DEFAULT 0,
    
    -- Marking as solution
    is_solution BOOLEAN DEFAULT FALSE,
    marked_solution_at TIMESTAMP WITH TIME ZONE,
    
    -- Analytics
    reaction_count INTEGER DEFAULT 0,
    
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
    
    -- Constraints
    CONSTRAINT valid_comment_length CHECK (LENGTH(content) >= 1 AND LENGTH(content) <= 5000),
    CONSTRAINT valid_thread_depth CHECK (thread_depth >= 0 AND thread_depth <= 5)
);

CREATE INDEX idx_community_post_comments_post_id ON community_post_comments(post_id);
CREATE INDEX idx_community_post_comments_author_id ON community_post_comments(author_id);
CREATE INDEX idx_community_post_comments_parent_id ON community_post_comments(parent_comment_id);
CREATE INDEX idx_community_post_comments_created_at ON community_post_comments(created_at);
CREATE INDEX idx_community_post_comments_is_solution ON community_post_comments(is_solution) 
    WHERE is_solution = TRUE;

-- =====================================================
-- POST REACTIONS TABLE
-- =====================================================
CREATE TABLE post_reactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    post_id UUID NOT NULL REFERENCES community_posts(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    reaction_type reaction_type NOT NULL,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Each user can only react once per post
    CONSTRAINT unique_user_post_reaction UNIQUE(post_id, user_id)
);

CREATE INDEX idx_post_reactions_post_id ON post_reactions(post_id);
CREATE INDEX idx_post_reactions_user_id ON post_reactions(user_id);
CREATE INDEX idx_post_reactions_type ON post_reactions(reaction_type);

-- =====================================================
-- COMMENT REACTIONS TABLE
-- =====================================================
CREATE TABLE comment_reactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    comment_id UUID NOT NULL REFERENCES community_post_comments(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    reaction_type reaction_type NOT NULL,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Each user can only react once per comment
    CONSTRAINT unique_user_comment_reaction UNIQUE(comment_id, user_id)
);

CREATE INDEX idx_comment_reactions_comment_id ON comment_reactions(comment_id);
CREATE INDEX idx_comment_reactions_user_id ON comment_reactions(user_id);
CREATE INDEX idx_comment_reactions_type ON comment_reactions(reaction_type);

-- =====================================================
-- POST FOLLOWERS TABLE (Get updates on posts)
-- =====================================================
CREATE TABLE post_followers (
    post_id UUID NOT NULL REFERENCES community_posts(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    PRIMARY KEY (post_id, user_id)
);

CREATE INDEX idx_post_followers_post_id ON post_followers(post_id);
CREATE INDEX idx_post_followers_user_id ON post_followers(user_id);

-- =====================================================
-- FUNCTIONS AND TRIGGERS
-- =====================================================

-- Function to update post comment count
CREATE OR REPLACE FUNCTION update_post_comment_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' AND NEW.is_deleted = FALSE THEN
        UPDATE community_posts SET comment_count = comment_count + 1 WHERE id = NEW.post_id;
    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.is_deleted = FALSE AND NEW.is_deleted = TRUE THEN
            UPDATE community_posts SET comment_count = comment_count - 1 WHERE id = NEW.post_id;
        ELSIF OLD.is_deleted = TRUE AND NEW.is_deleted = FALSE THEN
            UPDATE community_posts SET comment_count = comment_count + 1 WHERE id = NEW.post_id;
        END IF;
    ELSIF TG_OP = 'DELETE' AND OLD.is_deleted = FALSE THEN
        UPDATE community_posts SET comment_count = comment_count - 1 WHERE id = OLD.post_id;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_post_comment_count
AFTER INSERT OR UPDATE OR DELETE ON community_post_comments
FOR EACH ROW EXECUTE FUNCTION update_post_comment_count();

-- Function to update post reaction count
CREATE OR REPLACE FUNCTION update_post_reaction_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE community_posts SET reaction_count = reaction_count + 1 WHERE id = NEW.post_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE community_posts SET reaction_count = reaction_count - 1 WHERE id = OLD.post_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_post_reaction_count
AFTER INSERT OR DELETE ON post_reactions
FOR EACH ROW EXECUTE FUNCTION update_post_reaction_count();

-- Function to update comment reaction count
CREATE OR REPLACE FUNCTION update_comment_reaction_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE community_post_comments SET reaction_count = reaction_count + 1 WHERE id = NEW.comment_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE community_post_comments SET reaction_count = reaction_count - 1 WHERE id = OLD.comment_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_comment_reaction_count
AFTER INSERT OR DELETE ON comment_reactions
FOR EACH ROW EXECUTE FUNCTION update_comment_reaction_count();

-- Function to mark post as resolved when solution is marked
CREATE OR REPLACE FUNCTION mark_post_resolved()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.is_solution = TRUE AND OLD.is_solution = FALSE THEN
        UPDATE community_posts 
        SET is_resolved = TRUE,
            resolved_at = NOW(),
            resolved_by_comment_id = NEW.id
        WHERE id = NEW.post_id;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_mark_post_resolved
AFTER UPDATE ON community_post_comments
FOR EACH ROW
WHEN (NEW.is_solution = TRUE)
EXECUTE FUNCTION mark_post_resolved();

-- Function to auto-follow post when user comments
CREATE OR REPLACE FUNCTION auto_follow_post_on_comment()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO post_followers (post_id, user_id)
    VALUES (NEW.post_id, NEW.author_id)
    ON CONFLICT (post_id, user_id) DO NOTHING;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_auto_follow_post_on_comment
AFTER INSERT ON community_post_comments
FOR EACH ROW EXECUTE FUNCTION auto_follow_post_on_comment();

-- Add updated_at trigger
CREATE TRIGGER update_community_posts_updated_at BEFORE UPDATE ON community_posts
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_community_post_comments_updated_at BEFORE UPDATE ON community_post_comments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON TABLE community_posts IS 'Community discussion posts for services, issues, questions, and announcements';
COMMENT ON TABLE community_post_images IS 'Images attached to community posts';
COMMENT ON TABLE community_post_attachments IS 'File attachments for community posts';
COMMENT ON TABLE community_post_comments IS 'Comments on community posts with nested threading';
COMMENT ON TABLE post_reactions IS 'User reactions to community posts';
COMMENT ON TABLE comment_reactions IS 'User reactions to comments';
COMMENT ON TABLE post_followers IS 'Users following posts for updates';
COMMENT ON TABLE community_post_tags IS 'Many-to-many relationship between posts and tags';
