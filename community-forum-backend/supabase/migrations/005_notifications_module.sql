-- Community Forum Notifications Module
-- Migration: 005_notifications_module
-- Description: Notifications system and delivery tracking

-- Create ENUM types for notifications
CREATE TYPE notification_type AS ENUM (
    'EVENT_REMINDER',
    'EVENT_REGISTRATION_CONFIRMATION',
    'EVENT_WAITLIST_PROMOTION',
    'EVENT_CANCELLED',
    'EVENT_UPDATED',
    'EVENT_COMMENT',
    'MARKETPLACE_REQUEST',
    'MARKETPLACE_OFFER_ACCEPTED',
    'MARKETPLACE_OFFER_REJECTED',
    'MARKETPLACE_MESSAGE',
    'POST_COMMENT',
    'POST_REPLY',
    'POST_MENTION',
    'POST_RESOLVED',
    'REVIEW_RECEIVED',
    'VERIFICATION_APPROVED',
    'VERIFICATION_REJECTED',
    'SYSTEM_ALERT',
    'ADMIN_MESSAGE'
);

CREATE TYPE notification_channel AS ENUM ('EMAIL', 'PUSH', 'SMS', 'IN_APP');
CREATE TYPE notification_status AS ENUM ('PENDING', 'SENT', 'FAILED', 'READ');

-- =====================================================
-- NOTIFICATIONS TABLE
-- =====================================================
CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Recipient
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Notification Details
    notification_type notification_type NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    
    -- Related Entities (polymorphic references)
    related_entity_type VARCHAR(50), -- 'event', 'post', 'listing', 'comment', etc.
    related_entity_id UUID,
    
    -- Action URL
    action_url VARCHAR(500),
    action_label VARCHAR(100),
    
    -- Sender (optional - system notifications don't have sender)
    sender_id UUID REFERENCES users(id) ON DELETE SET NULL,
    
    -- Status
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMP WITH TIME ZONE,
    
    -- Priority
    priority INTEGER DEFAULT 1 CHECK (priority >= 1 AND priority <= 5), -- 1=low, 5=urgent
    
    -- Expiration
    expires_at TIMESTAMP WITH TIME ZONE,
    
    -- Metadata
    metadata JSONB,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for notifications
CREATE INDEX idx_notifications_user_id ON notifications(user_id);
CREATE INDEX idx_notifications_user_unread ON notifications(user_id, is_read, created_at) 
    WHERE is_read = FALSE;
CREATE INDEX idx_notifications_type ON notifications(notification_type);
CREATE INDEX idx_notifications_created_at ON notifications(created_at);
CREATE INDEX idx_notifications_expires_at ON notifications(expires_at) 
    WHERE expires_at IS NOT NULL;
CREATE INDEX idx_notifications_related_entity ON notifications(related_entity_type, related_entity_id);

-- =====================================================
-- NOTIFICATION DELIVERIES TABLE
-- =====================================================
CREATE TABLE notification_deliveries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    notification_id UUID NOT NULL REFERENCES notifications(id) ON DELETE CASCADE,
    
    -- Delivery Channel
    channel notification_channel NOT NULL,
    
    -- Recipient Contact
    recipient_email VARCHAR(255),
    recipient_phone VARCHAR(20),
    recipient_device_token TEXT,
    
    -- Status
    status notification_status DEFAULT 'PENDING',
    
    -- Delivery Details
    sent_at TIMESTAMP WITH TIME ZONE,
    failed_at TIMESTAMP WITH TIME ZONE,
    failure_reason TEXT,
    retry_count INTEGER DEFAULT 0,
    
    -- External References (for email/SMS providers)
    external_id VARCHAR(255),
    provider VARCHAR(50),
    
    -- Metadata
    metadata JSONB,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_notification_deliveries_notification_id ON notification_deliveries(notification_id);
CREATE INDEX idx_notification_deliveries_channel ON notification_deliveries(channel);
CREATE INDEX idx_notification_deliveries_status ON notification_deliveries(status);
CREATE INDEX idx_notification_deliveries_pending ON notification_deliveries(status, created_at) 
    WHERE status = 'PENDING';

-- =====================================================
-- USER DEVICES TABLE (for push notifications)
-- =====================================================
CREATE TABLE user_devices (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Device Information
    device_token TEXT NOT NULL,
    device_type VARCHAR(20) NOT NULL CHECK (device_type IN ('IOS', 'ANDROID', 'WEB')),
    device_name VARCHAR(100),
    
    -- Platform Details
    platform VARCHAR(50),
    os_version VARCHAR(50),
    app_version VARCHAR(50),
    
    -- Browser Info (for web push)
    browser VARCHAR(50),
    browser_version VARCHAR(50),
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Timestamps
    last_used_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    registered_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Unique device token per user
    CONSTRAINT unique_user_device_token UNIQUE(user_id, device_token)
);

CREATE INDEX idx_user_devices_user_id ON user_devices(user_id);
CREATE INDEX idx_user_devices_device_token ON user_devices(device_token);
CREATE INDEX idx_user_devices_active ON user_devices(is_active) WHERE is_active = TRUE;

-- =====================================================
-- EMAIL QUEUE TABLE
-- =====================================================
CREATE TABLE email_queue (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Recipient
    recipient_email VARCHAR(255) NOT NULL,
    recipient_name VARCHAR(255),
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    
    -- Email Details
    email_type VARCHAR(50) NOT NULL,
    subject VARCHAR(255) NOT NULL,
    body_html TEXT NOT NULL,
    body_text TEXT,
    
    -- Template
    template_name VARCHAR(100),
    template_data JSONB,
    
    -- Related Entity
    related_entity_type VARCHAR(50),
    related_entity_id UUID,
    
    -- Sending Details
    status notification_status DEFAULT 'PENDING',
    priority INTEGER DEFAULT 1 CHECK (priority >= 1 AND priority <= 5),
    
    -- Tracking
    sent_at TIMESTAMP WITH TIME ZONE,
    failed_at TIMESTAMP WITH TIME ZONE,
    failure_reason TEXT,
    retry_count INTEGER DEFAULT 0,
    max_retries INTEGER DEFAULT 3,
    
    -- External Provider
    provider VARCHAR(50),
    external_id VARCHAR(255),
    
    -- Scheduled Sending
    scheduled_for TIMESTAMP WITH TIME ZONE,
    
    -- Metadata
    metadata JSONB,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_email_queue_status ON email_queue(status);
CREATE INDEX idx_email_queue_recipient ON email_queue(recipient_email);
CREATE INDEX idx_email_queue_user_id ON email_queue(user_id);
CREATE INDEX idx_email_queue_scheduled ON email_queue(scheduled_for, status) 
    WHERE scheduled_for IS NOT NULL;
CREATE INDEX idx_email_queue_pending ON email_queue(status, priority DESC, created_at) 
    WHERE status = 'PENDING';

-- =====================================================
-- NOTIFICATION TEMPLATES TABLE
-- =====================================================
CREATE TABLE notification_templates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Template Identity
    template_name VARCHAR(100) UNIQUE NOT NULL,
    notification_type notification_type NOT NULL,
    
    -- Template Content
    title_template VARCHAR(255) NOT NULL,
    message_template TEXT NOT NULL,
    
    -- Email Template (optional)
    email_subject_template VARCHAR(255),
    email_body_template TEXT,
    
    -- SMS Template (optional)
    sms_template VARCHAR(160),
    
    -- Variables
    template_variables JSONB, -- List of available variables
    
    -- Settings
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_notification_templates_name ON notification_templates(template_name);
CREATE INDEX idx_notification_templates_type ON notification_templates(notification_type);
CREATE INDEX idx_notification_templates_active ON notification_templates(is_active) 
    WHERE is_active = TRUE;

-- =====================================================
-- FUNCTIONS AND TRIGGERS
-- =====================================================

-- Function to create notification deliveries based on user preferences
CREATE OR REPLACE FUNCTION create_notification_deliveries()
RETURNS TRIGGER AS $$
DECLARE
    prefs RECORD;
    should_send_email BOOLEAN := FALSE;
    should_send_push BOOLEAN := FALSE;
    should_send_sms BOOLEAN := FALSE;
BEGIN
    -- Get user notification preferences
    SELECT * INTO prefs FROM notification_preferences WHERE user_id = NEW.user_id;
    
    IF prefs IS NULL THEN
        -- Default preferences if not set
        should_send_email := TRUE;
        should_send_push := TRUE;
    ELSE
        -- Check quiet hours
        IF prefs.quiet_hours_enabled THEN
            IF CURRENT_TIME BETWEEN prefs.quiet_hours_start AND prefs.quiet_hours_end THEN
                -- Only send critical notifications during quiet hours
                IF NEW.priority >= 4 THEN
                    should_send_email := prefs.email_enabled;
                    should_send_push := prefs.push_enabled;
                END IF;
                RETURN NEW;
            END IF;
        END IF;
        
        -- Determine which channels to use based on notification type
        CASE NEW.notification_type
            WHEN 'EVENT_REMINDER' THEN
                should_send_email := prefs.email_enabled AND prefs.event_reminders;
                should_send_push := prefs.push_enabled AND prefs.event_reminders;
            WHEN 'EVENT_REGISTRATION_CONFIRMATION' THEN
                should_send_email := prefs.email_enabled AND prefs.registration_confirmations;
            WHEN 'EVENT_WAITLIST_PROMOTION' THEN
                should_send_email := prefs.email_enabled AND prefs.waitlist_promotions;
                should_send_push := prefs.push_enabled AND prefs.waitlist_promotions;
                should_send_sms := prefs.sms_enabled AND prefs.waitlist_promotions;
            WHEN 'MARKETPLACE_REQUEST' THEN
                should_send_email := prefs.email_enabled AND prefs.marketplace_requests;
                should_send_push := prefs.push_enabled AND prefs.marketplace_requests;
            WHEN 'POST_COMMENT', 'POST_REPLY' THEN
                should_send_email := prefs.email_enabled AND prefs.post_replies;
                should_send_push := prefs.push_enabled AND prefs.post_replies;
            WHEN 'POST_MENTION' THEN
                should_send_email := prefs.email_enabled AND prefs.mentions;
                should_send_push := prefs.push_enabled AND prefs.mentions;
            WHEN 'SYSTEM_ALERT' THEN
                should_send_email := prefs.email_enabled AND prefs.system_alerts;
                should_send_push := prefs.push_enabled AND prefs.system_alerts;
            ELSE
                should_send_email := prefs.email_enabled;
                should_send_push := prefs.push_enabled;
        END CASE;
    END IF;
    
    -- Create email delivery
    IF should_send_email THEN
        INSERT INTO notification_deliveries (notification_id, channel, recipient_email)
        SELECT NEW.id, 'EMAIL', u.email
        FROM users u WHERE u.id = NEW.user_id;
    END IF;
    
    -- Create push deliveries for all active devices
    IF should_send_push THEN
        INSERT INTO notification_deliveries (notification_id, channel, recipient_device_token)
        SELECT NEW.id, 'PUSH', d.device_token
        FROM user_devices d
        WHERE d.user_id = NEW.user_id AND d.is_active = TRUE;
    END IF;
    
    -- Create SMS delivery
    IF should_send_sms THEN
        INSERT INTO notification_deliveries (notification_id, channel, recipient_phone)
        SELECT NEW.id, 'SMS', u.phone
        FROM users u WHERE u.id = NEW.user_id AND u.phone IS NOT NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_create_notification_deliveries
AFTER INSERT ON notifications
FOR EACH ROW EXECUTE FUNCTION create_notification_deliveries();

-- Add updated_at triggers
CREATE TRIGGER update_notifications_updated_at BEFORE UPDATE ON notifications
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_notification_deliveries_updated_at BEFORE UPDATE ON notification_deliveries
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_user_devices_updated_at BEFORE UPDATE ON user_devices
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_email_queue_updated_at BEFORE UPDATE ON email_queue
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_notification_templates_updated_at BEFORE UPDATE ON notification_templates
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- COMMENTS
-- =====================================================
COMMENT ON TABLE notifications IS 'In-app notifications for users';
COMMENT ON TABLE notification_deliveries IS 'Multi-channel notification delivery tracking';
COMMENT ON TABLE user_devices IS 'User devices for push notifications';
COMMENT ON TABLE email_queue IS 'Email sending queue with retry logic';
COMMENT ON TABLE notification_templates IS 'Customizable notification templates';
