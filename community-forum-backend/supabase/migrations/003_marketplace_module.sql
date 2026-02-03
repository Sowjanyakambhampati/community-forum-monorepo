-- Community Forum Marketplace Module
-- Migration: 003_marketplace_module
-- Description: Marketplace listings, requests, reviews, and transactions

-- Create ENUM types for marketplace
CREATE TYPE listing_status AS ENUM ('ACTIVE', 'RESERVED', 'SOLD', 'CLOSED');
CREATE TYPE item_condition AS ENUM ('NEW', 'LIKE_NEW', 'GOOD', 'USED', 'WORN');
CREATE TYPE request_status AS ENUM ('PENDING', 'ACCEPTED', 'REJECTED', 'COMPLETED', 'CANCELLED');

-- =====================================================
-- MARKET LISTINGS TABLE
-- =====================================================
CREATE TABLE market_listings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Basic Information
    title VARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE NOT NULL,
    description TEXT NOT NULL,
    
    -- Pricing
    price DECIMAL(10, 2),
    is_free BOOLEAN DEFAULT FALSE,
    currency VARCHAR(3) DEFAULT 'EUR',
    is_negotiable BOOLEAN DEFAULT TRUE,
    
    -- Item Details
    condition item_condition NOT NULL,
    category_id UUID NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
    
    -- Seller Information
    seller_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    neighborhood_id UUID REFERENCES neighborhoods(id) ON DELETE SET NULL,
    
    -- Location (optional precise location)
    location_description VARCHAR(255),
    location_latitude DECIMAL(10, 8),
    location_longitude DECIMAL(11, 8),
    
    -- Status
    status listing_status DEFAULT 'ACTIVE',
    
    -- Reserved Information
    reserved_for_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    reserved_at TIMESTAMP WITH TIME ZONE,
    
    -- Sold Information
    sold_to_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    sold_at TIMESTAMP WITH TIME ZONE,
    sold_price DECIMAL(10, 2),
    
    -- Analytics
    view_count INTEGER DEFAULT 0,
    save_count INTEGER DEFAULT 0,
    share_count INTEGER DEFAULT 0,
    request_count INTEGER DEFAULT 0,
    
    -- Promotion
    is_promoted BOOLEAN DEFAULT FALSE,
    promoted_until TIMESTAMP WITH TIME ZONE,
    
    -- Settings
    allow_messages BOOLEAN DEFAULT TRUE,
    
    -- Timestamps
    expires_at TIMESTAMP WITH TIME ZONE,
    published_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    closed_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    deleted_at TIMESTAMP WITH TIME ZONE,
    
    -- Constraints
    CONSTRAINT valid_listing_slug CHECK (slug ~* '^[a-z0-9-]+$'),
    CONSTRAINT valid_price CHECK (price IS NULL OR price >= 0),
    CONSTRAINT valid_sold_price CHECK (sold_price IS NULL OR sold_price >= 0),
    CONSTRAINT price_required_if_not_free CHECK (is_free = TRUE OR price IS NOT NULL),
    CONSTRAINT valid_title_length CHECK (LENGTH(title) >= 3 AND LENGTH(title) <= 255)
);

-- Create indexes for market_listings
CREATE INDEX idx_market_listings_seller_id ON market_listings(seller_id);
CREATE INDEX idx_market_listings_category_id ON market_listings(category_id);
CREATE INDEX idx_market_listings_neighborhood_id ON market_listings(neighborhood_id);
CREATE INDEX idx_market_listings_status ON market_listings(status);
CREATE INDEX idx_market_listings_condition ON market_listings(condition);
CREATE INDEX idx_market_listings_is_free ON market_listings(is_free);
CREATE INDEX idx_market_listings_price ON market_listings(price) WHERE is_free = FALSE;
CREATE INDEX idx_market_listings_created_at ON market_listings(created_at);
CREATE INDEX idx_market_listings_deleted_at ON market_listings(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_market_listings_active ON market_listings(status, created_at) WHERE status = 'ACTIVE';
CREATE INDEX idx_market_listings_promoted ON market_listings(is_promoted, promoted_until, status) 
    WHERE is_promoted = TRUE AND status = 'ACTIVE';

-- Full-text search index
CREATE INDEX idx_market_listings_search ON market_listings 
    USING gin(to_tsvector('english', title || ' ' || COALESCE(description, '')));

-- =====================================================
-- MARKET LISTING IMAGES TABLE
-- =====================================================
CREATE TABLE market_listing_images (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    listing_id UUID NOT NULL REFERENCES market_listings(id) ON DELETE CASCADE,
    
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
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_market_listing_images_listing_id ON market_listing_images(listing_id);
CREATE INDEX idx_market_listing_images_is_primary ON market_listing_images(is_primary);
CREATE INDEX idx_market_listing_images_display_order ON market_listing_images(listing_id, display_order);

-- =====================================================
-- MARKET LISTING TAGS TABLE (Many-to-Many)
-- =====================================================
CREATE TABLE market_listing_tags (
    listing_id UUID NOT NULL REFERENCES market_listings(id) ON DELETE CASCADE,
    tag_id UUID NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    PRIMARY KEY (listing_id, tag_id)
);

CREATE INDEX idx_market_listing_tags_listing_id ON market_listing_tags(listing_id);
CREATE INDEX idx_market_listing_tags_tag_id ON market_listing_tags(tag_id);

-- =====================================================
-- MARKET LISTING REQUESTS TABLE
-- =====================================================
CREATE TABLE market_listing_requests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    listing_id UUID NOT NULL REFERENCES market_listings(id) ON DELETE CASCADE,
    requester_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    seller_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Request Details
    message TEXT,
    offered_price DECIMAL(10, 2),
    
    -- Status
    status request_status DEFAULT 'PENDING',
    
    -- Response
    response_message TEXT,
    responded_at TIMESTAMP WITH TIME ZONE,
    
    -- Meeting Details
    meeting_location TEXT,
    meeting_time TIMESTAMP WITH TIME ZONE,
    
    -- Completion
    completed_at TIMESTAMP WITH TIME ZONE,
    
    -- Cancellation
    cancelled_at TIMESTAMP WITH TIME ZONE,
    cancellation_reason TEXT,
    cancelled_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT unique_listing_requester UNIQUE(listing_id, requester_id),
    CONSTRAINT valid_offered_price CHECK (offered_price IS NULL OR offered_price >= 0)
);

CREATE INDEX idx_market_listing_requests_listing_id ON market_listing_requests(listing_id);
CREATE INDEX idx_market_listing_requests_requester_id ON market_listing_requests(requester_id);
CREATE INDEX idx_market_listing_requests_seller_id ON market_listing_requests(seller_id);
CREATE INDEX idx_market_listing_requests_status ON market_listing_requests(status);
CREATE INDEX idx_market_listing_requests_created_at ON market_listing_requests(created_at);

-- =====================================================
-- MARKET LISTING REVIEWS TABLE
-- =====================================================
CREATE TABLE market_listing_reviews (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    listing_id UUID NOT NULL REFERENCES market_listings(id) ON DELETE CASCADE,
    request_id UUID NOT NULL REFERENCES market_listing_requests(id) ON DELETE CASCADE,
    
    -- Reviewer Information
    reviewer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    reviewee_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Review Type (buyer reviewing seller or seller reviewing buyer)
    review_type VARCHAR(20) NOT NULL CHECK (review_type IN ('BUYER_TO_SELLER', 'SELLER_TO_BUYER')),
    
    -- Rating (1-5 stars)
    rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
    
    -- Review Content
    comment TEXT,
    
    -- Rating Categories
    communication_rating INTEGER CHECK (communication_rating >= 1 AND communication_rating <= 5),
    accuracy_rating INTEGER CHECK (accuracy_rating >= 1 AND accuracy_rating <= 5),
    timeliness_rating INTEGER CHECK (timeliness_rating >= 1 AND timeliness_rating <= 5),
    
    -- Moderation
    is_reported BOOLEAN DEFAULT FALSE,
    is_hidden BOOLEAN DEFAULT FALSE,
    
    -- Response
    response TEXT,
    responded_at TIMESTAMP WITH TIME ZONE,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT unique_review_per_request UNIQUE(request_id, reviewer_id),
    CONSTRAINT valid_comment_length CHECK (comment IS NULL OR LENGTH(comment) <= 1000)
);

CREATE INDEX idx_market_listing_reviews_listing_id ON market_listing_reviews(listing_id);
CREATE INDEX idx_market_listing_reviews_reviewer_id ON market_listing_reviews(reviewer_id);
CREATE INDEX idx_market_listing_reviews_reviewee_id ON market_listing_reviews(reviewee_id);
CREATE INDEX idx_market_listing_reviews_request_id ON market_listing_reviews(request_id);
CREATE INDEX idx_market_listing_reviews_rating ON market_listing_reviews(rating);
CREATE INDEX idx_market_listing_reviews_created_at ON market_listing_reviews(created_at);

-- =====================================================
-- MARKET LISTING SAVED TABLE (Bookmarks)
-- =====================================================
CREATE TABLE market_listing_saved (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    listing_id UUID NOT NULL REFERENCES market_listings(id) ON DELETE CASCADE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    PRIMARY KEY (user_id, listing_id)
);

CREATE INDEX idx_market_listing_saved_user_id ON market_listing_saved(user_id);
CREATE INDEX idx_market_listing_saved_listing_id ON market_listing_saved(listing_id);

-- =====================================================
-- FUNCTIONS AND TRIGGERS
-- =====================================================

-- Function to update listing save count
CREATE OR REPLACE FUNCTION update_listing_save_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE market_listings SET save_count = save_count + 1 WHERE id = NEW.listing_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE market_listings SET save_count = save_count - 1 WHERE id = OLD.listing_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_listing_save_count
AFTER INSERT OR DELETE ON market_listing_saved
FOR EACH ROW EXECUTE FUNCTION update_listing_save_count();

-- Function to update listing request count
CREATE OR REPLACE FUNCTION update_listing_request_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE market_listings SET request_count = request_count + 1 WHERE id = NEW.listing_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE market_listings SET request_count = request_count - 1 WHERE id = OLD.listing_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_listing_request_count
AFTER INSERT OR DELETE ON market_listing_requests
FOR EACH ROW EXECUTE FUNCTION update_listing_request_count();

-- Function to auto-reject other requests when one is accepted
CREATE OR REPLACE FUNCTION auto_reject_other_requests()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'ACCEPTED' AND OLD.status = 'PENDING' THEN
        -- Update listing to RESERVED
        UPDATE market_listings 
        SET status = 'RESERVED', 
            reserved_for_user_id = NEW.requester_id,
            reserved_at = NOW()
        WHERE id = NEW.listing_id;
        
        -- Reject other pending requests
        UPDATE market_listing_requests 
        SET status = 'REJECTED',
            response_message = 'Seller accepted another request',
            responded_at = NOW()
        WHERE listing_id = NEW.listing_id 
          AND id != NEW.id 
          AND status = 'PENDING';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_auto_reject_other_requests
AFTER UPDATE ON market_listing_requests
FOR EACH ROW
WHEN (NEW.status = 'ACCEPTED')
EXECUTE FUNCTION auto_reject_other_requests();

-- Function to update user reputation based on reviews
CREATE OR REPLACE FUNCTION update_user_reputation_from_review()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        -- Increase reputation based on rating
        UPDATE users 
        SET reputation_score = reputation_score + (NEW.rating * 10)
        WHERE id = NEW.reviewee_id;
        
        -- Update trust level based on reputation (every 100 points = 1 level, max 5)
        UPDATE users 
        SET trust_level = LEAST(5, GREATEST(1, 1 + (reputation_score / 100)))
        WHERE id = NEW.reviewee_id;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_user_reputation_from_review
AFTER INSERT ON market_listing_reviews
FOR EACH ROW EXECUTE FUNCTION update_user_reputation_from_review();

-- Add updated_at trigger
CREATE TRIGGER update_market_listings_updated_at BEFORE UPDATE ON market_listings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_market_listing_requests_updated_at BEFORE UPDATE ON market_listing_requests
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_market_listing_reviews_updated_at BEFORE UPDATE ON market_listing_reviews
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON TABLE market_listings IS 'Marketplace listings for buying and selling items';
COMMENT ON TABLE market_listing_images IS 'Images for marketplace listings';
COMMENT ON TABLE market_listing_requests IS 'Purchase requests for marketplace items';
COMMENT ON TABLE market_listing_reviews IS 'Reviews and ratings for completed transactions';
COMMENT ON TABLE market_listing_saved IS 'User bookmarked marketplace listings';
COMMENT ON TABLE market_listing_tags IS 'Many-to-many relationship between listings and tags';
