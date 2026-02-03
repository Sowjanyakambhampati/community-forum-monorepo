-- Community Forum Analytics and Moderation Module
-- Migration: 006_analytics_and_moderation
-- Description: Analytics tracking, content moderation, and audit logs

-- Create ENUM types
CREATE TYPE content_report_reason AS ENUM (
    'SPAM',
    'INAPPROPRIATE',
    'HARASSMENT',
    'MISINFORMATION',
    'OFFENSIVE',
    'SCAM',
    'COPYRIGHT',
    'OTHER'
);

CREATE TYPE content_report_status AS ENUM ('PENDING', 'UNDER_REVIEW', 'RESOLVED', 'DISMISSED');
CREATE TYPE moderation_action AS ENUM (
    'APPROVED',
    'REJECTED',
    'HIDDEN',
    'DELETED',
    'USER_WARNED',
    'USER_SUSPENDED',
    'USER_BANNED'
);

-- =====================================================
-- CONTENT REPORTS TABLE
-- =====================================================
CREATE TABLE content_reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Reporter
    reporter_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Reported Content (polymorphic)
    content_type VARCHAR(50) NOT NULL CHECK (content_type IN ('EVENT', 'LISTING', 'POST', 'COMMENT', 'USER')),
    content_id UUID NOT NULL,
    
    -- Report Details
    reason content_report_reason NOT NULL,
    description TEXT,
    
    -- Status
    status content_report_status DEFAULT 'PENDING',
    
    -- Review
    reviewed_by_admin_id UUID REFERENCES users(id) ON DELETE SET NULL,
    reviewed_at TIMESTAMP WITH TIME ZONE,
    review_notes TEXT,
    
    -- Action Taken
    action_taken moderation_action,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_content_reports_reporter_id ON content_reports(reporter_id);
CREATE INDEX idx_content_reports_content ON content_reports(content_type, content_id);
CREATE INDEX idx_content_reports_status ON content_reports(status);
CREATE INDEX idx_content_reports_created_at ON content_reports(created_at);
CREATE INDEX idx_content_reports_pending ON content_reports(status, created_at) 
    WHERE status = 'PENDING';

-- =====================================================
-- USER WARNINGS TABLE
-- =====================================================
CREATE TABLE user_warnings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Warning Details
    reason TEXT NOT NULL,
    severity INTEGER DEFAULT 1 CHECK (severity >= 1 AND severity <= 5),
    
    -- Related Report
    report_id UUID REFERENCES content_reports(id) ON DELETE SET NULL,
    
    -- Issued By
    issued_by_admin_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    issued_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Expiration
    expires_at TIMESTAMP WITH TIME ZONE,
    
    -- Acknowledgement
    acknowledged BOOLEAN DEFAULT FALSE,
    acknowledged_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_user_warnings_user_id ON user_warnings(user_id);
CREATE INDEX idx_user_warnings_issued_at ON user_warnings(issued_at);
CREATE INDEX idx_user_warnings_expires_at ON user_warnings(expires_at);

-- =====================================================
-- USER SUSPENSIONS TABLE
-- =====================================================
CREATE TABLE user_suspensions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Suspension Details
    reason TEXT NOT NULL,
    
    -- Related Report
    report_id UUID REFERENCES content_reports(id) ON DELETE SET NULL,
    
    -- Duration
    suspended_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    suspended_until TIMESTAMP WITH TIME ZONE,
    is_permanent BOOLEAN DEFAULT FALSE,
    
    -- Issued By
    suspended_by_admin_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Appeal
    appeal_submitted BOOLEAN DEFAULT FALSE,
    appeal_text TEXT,
    appeal_submitted_at TIMESTAMP WITH TIME ZONE,
    appeal_reviewed_by_admin_id UUID REFERENCES users(id) ON DELETE SET NULL,
    appeal_decision TEXT,
    appeal_decided_at TIMESTAMP WITH TIME ZONE,
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_user_suspensions_user_id ON user_suspensions(user_id);
CREATE INDEX idx_user_suspensions_active ON user_suspensions(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_user_suspensions_suspended_until ON user_suspensions(suspended_until);

-- =====================================================
-- ADMIN LOGS TABLE (Audit Trail)
-- =====================================================
CREATE TABLE admin_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Admin User
    admin_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Action Details
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(50),
    entity_id UUID,
    
    -- Changes
    old_values JSONB,
    new_values JSONB,
    
    -- Context
    description TEXT,
    ip_address INET,
    user_agent TEXT,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_admin_logs_admin_id ON admin_logs(admin_id);
CREATE INDEX idx_admin_logs_entity ON admin_logs(entity_type, entity_id);
CREATE INDEX idx_admin_logs_action ON admin_logs(action);
CREATE INDEX idx_admin_logs_created_at ON admin_logs(created_at);

-- =====================================================
-- ANALYTICS EVENTS TABLE
-- =====================================================
CREATE TABLE analytics_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Event Details
    event_name VARCHAR(100) NOT NULL,
    event_category VARCHAR(50),
    
    -- User Context
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    session_id VARCHAR(100),
    
    -- Related Entity
    entity_type VARCHAR(50),
    entity_id UUID,
    
    -- Event Data
    properties JSONB,
    
    -- Context
    ip_address INET,
    user_agent TEXT,
    referrer TEXT,
    
    -- Device Info
    device_type VARCHAR(20),
    browser VARCHAR(50),
    os VARCHAR(50),
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_analytics_events_user_id ON analytics_events(user_id);
CREATE INDEX idx_analytics_events_event_name ON analytics_events(event_name);
CREATE INDEX idx_analytics_events_entity ON analytics_events(entity_type, entity_id);
CREATE INDEX idx_analytics_events_created_at ON analytics_events(created_at);
CREATE INDEX idx_analytics_events_session ON analytics_events(session_id, created_at);

-- =====================================================
-- USER SESSIONS TABLE
-- =====================================================
CREATE TABLE user_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Session Details
    session_token VARCHAR(255) UNIQUE NOT NULL,
    refresh_token VARCHAR(255) UNIQUE,
    
    -- Device Info
    device_type VARCHAR(20),
    device_name VARCHAR(100),
    ip_address INET,
    user_agent TEXT,
    browser VARCHAR(50),
    os VARCHAR(50),
    
    -- Location (approximate)
    country VARCHAR(2),
    city VARCHAR(100),
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_active_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    revoked_at TIMESTAMP WITH TIME ZONE,
    revoked_reason TEXT
);

CREATE INDEX idx_user_sessions_user_id ON user_sessions(user_id);
CREATE INDEX idx_user_sessions_session_token ON user_sessions(session_token);
CREATE INDEX idx_user_sessions_active ON user_sessions(is_active, expires_at) 
    WHERE is_active = TRUE;
CREATE INDEX idx_user_sessions_last_active ON user_sessions(last_active_at);

-- =====================================================
-- AGGREGATED STATISTICS TABLE
-- =====================================================
CREATE TABLE daily_statistics (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Date
    stat_date DATE NOT NULL,
    
    -- Neighborhood (optional - NULL for platform-wide)
    neighborhood_id UUID REFERENCES neighborhoods(id) ON DELETE CASCADE,
    
    -- User Metrics
    total_users INTEGER DEFAULT 0,
    new_users INTEGER DEFAULT 0,
    active_users INTEGER DEFAULT 0,
    verified_users INTEGER DEFAULT 0,
    
    -- Event Metrics
    total_events INTEGER DEFAULT 0,
    new_events INTEGER DEFAULT 0,
    event_registrations INTEGER DEFAULT 0,
    events_completed INTEGER DEFAULT 0,
    
    -- Marketplace Metrics
    total_listings INTEGER DEFAULT 0,
    new_listings INTEGER DEFAULT 0,
    listings_sold INTEGER DEFAULT 0,
    marketplace_requests INTEGER DEFAULT 0,
    
    -- Post Metrics
    total_posts INTEGER DEFAULT 0,
    new_posts INTEGER DEFAULT 0,
    post_comments INTEGER DEFAULT 0,
    posts_resolved INTEGER DEFAULT 0,
    
    -- Engagement Metrics
    page_views INTEGER DEFAULT 0,
    unique_visitors INTEGER DEFAULT 0,
    avg_session_duration INTEGER DEFAULT 0,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT unique_daily_stat_neighborhood UNIQUE(stat_date, neighborhood_id)
);

CREATE INDEX idx_daily_statistics_date ON daily_statistics(stat_date);
CREATE INDEX idx_daily_statistics_neighborhood ON daily_statistics(neighborhood_id);

-- =====================================================
-- SEARCH QUERIES TABLE (for analytics and improvements)
-- =====================================================
CREATE TABLE search_queries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- User
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    session_id VARCHAR(100),
    
    -- Search Details
    search_type VARCHAR(20) CHECK (search_type IN ('EVENT', 'LISTING', 'POST', 'ALL')),
    query_text TEXT NOT NULL,
    
    -- Filters Applied
    filters JSONB,
    
    -- Results
    results_count INTEGER DEFAULT 0,
    
    -- Interaction
    clicked_result_id UUID,
    clicked_result_position INTEGER,
    
    -- Timestamps
    searched_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_search_queries_user_id ON search_queries(user_id);
CREATE INDEX idx_search_queries_search_type ON search_queries(search_type);
CREATE INDEX idx_search_queries_searched_at ON search_queries(searched_at);
CREATE INDEX idx_search_queries_query_text ON search_queries USING gin(to_tsvector('english', query_text));

-- =====================================================
-- FUNCTIONS
-- =====================================================

-- Function to log admin actions
CREATE OR REPLACE FUNCTION log_admin_action()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'UPDATE' OR TG_OP = 'DELETE' THEN
        INSERT INTO admin_logs (admin_id, action, entity_type, entity_id, old_values, new_values)
        VALUES (
            COALESCE(NEW.updated_by, OLD.updated_by, NEW.id, OLD.id),
            TG_OP,
            TG_TABLE_NAME,
            OLD.id,
            row_to_json(OLD),
            CASE WHEN TG_OP = 'UPDATE' THEN row_to_json(NEW) ELSE NULL END
        );
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add updated_at triggers
CREATE TRIGGER update_content_reports_updated_at BEFORE UPDATE ON content_reports
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_user_suspensions_updated_at BEFORE UPDATE ON user_suspensions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_daily_statistics_updated_at BEFORE UPDATE ON daily_statistics
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON TABLE content_reports IS 'User-reported content for moderation review';
COMMENT ON TABLE user_warnings IS 'Warning issued to users for policy violations';
COMMENT ON TABLE user_suspensions IS 'Temporary or permanent user suspensions';
COMMENT ON TABLE admin_logs IS 'Audit trail of admin actions';
COMMENT ON TABLE analytics_events IS 'Detailed event tracking for analytics';
COMMENT ON TABLE user_sessions IS 'Active user sessions with device info';
COMMENT ON TABLE daily_statistics IS 'Daily aggregated platform statistics';
COMMENT ON TABLE search_queries IS 'User search queries for analytics and improvements';
