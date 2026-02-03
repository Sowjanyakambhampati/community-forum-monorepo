# Community Forum Database Migrations

This directory contains Supabase database migrations for the Community Forum platform.

## Overview

The database schema is organized into 11 migration files that progressively build the complete data model:

1. **001_initial_schema.sql** - Core tables (Users, Neighborhoods, Categories, Tags)
2. **002_events_module.sql** - Events system with registrations and waitlist
3. **003_marketplace_module.sql** - Marketplace listings, requests, and reviews
4. **004_community_posts_module.sql** - Community posts with comments and reactions
5. **005_notifications_module.sql** - Multi-channel notification system
6. **006_analytics_and_moderation.sql** - Analytics tracking and content moderation
7. **007_advanced_features.sql** - Polls, messaging, interest groups, shared resources
8. **008_seed_data.sql** - Initial categories, tags, and notification templates
9. **009_row_level_security.sql** - RLS policies for data access control
10. **010_indexes_and_performance.sql** - Performance optimizations and materialized views
11. **011_critical_fixes.sql** - ✨ Critical fixes and improvements (MUST APPLY)

## Database Schema Summary

### Core Entities

#### Users & Authentication
- `users` - User accounts and profiles
- `user_verifications` - Residency verification records
- `privacy_settings` - User privacy preferences
- `notification_preferences` - Notification settings
- `user_sessions` - Active user sessions with JWT tokens

#### Geographic Organization
- `neighborhoods` - Neighborhood definitions with boundaries
- Geographic features support GeoJSON boundaries

#### Events Module (Complete)
- `events` - Community events with capacity management
- `event_registrations` - RSVP system with waitlist support
- `event_images` - Event photos
- `event_comments` - Event discussions
- `event_saved` - Bookmarked events
- `event_tags` - Event tagging

**Key Features:**
- Smart waitlist with automatic promotion
- Registration statuses (REGISTERED, WAITLIST, CANCELLED, ATTENDED, NO_SHOW)
- Capacity management with overflow handling
- Recurring events support
- Check-in system with QR codes

#### Marketplace Module (Complete)
- `market_listings` - Items for sale or free
- `market_listing_images` - Listing photos
- `market_listing_requests` - Purchase requests with negotiation
- `market_listing_reviews` - Buyer/seller ratings
- `market_listing_saved` - Bookmarked listings
- `market_listing_tags` - Listing tagging

**Key Features:**
- Item conditions (NEW, LIKE_NEW, GOOD, USED, WORN)
- Free items support
- Request management with accept/reject
- Auto-reject other requests when one is accepted
- Dual review system (buyer reviews seller, seller reviews buyer)
- Reputation system tied to reviews

#### Community Posts Module (Complete)
- `community_posts` - Discussion posts
- `community_post_comments` - Nested comments
- `community_post_images` - Post images
- `community_post_attachments` - File attachments
- `post_reactions` - Post reactions (LIKE, HELPFUL, THANKS, etc.)
- `comment_reactions` - Comment reactions
- `post_followers` - Auto-follow posts when commenting
- `community_post_tags` - Post tagging

**Post Categories:**
- SERVICE - Offering or seeking services
- ISSUE - Reporting community issues
- QUESTION - Asking community questions
- ANNOUNCEMENT - Community announcements

**Key Features:**
- Nested comment threading (up to 5 levels)
- Solution marking for questions
- Post pinning by admins
- Reaction system

#### Notifications Module (Complete)
- `notifications` - In-app notifications
- `notification_deliveries` - Multi-channel delivery tracking
- `user_devices` - Push notification device tokens
- `email_queue` - Email sending queue with retry logic
- `notification_templates` - Customizable templates

**Supported Channels:**
- EMAIL - Transactional emails
- PUSH - Mobile/web push notifications
- SMS - Text messages
- IN_APP - In-app notifications

**Key Features:**
- Quiet hours support
- Per-notification-type preferences
- Automatic delivery based on user preferences
- Retry logic for failed deliveries

#### Analytics & Moderation (Complete)
- `content_reports` - User-reported content
- `user_warnings` - Policy violation warnings
- `user_suspensions` - Temporary/permanent suspensions
- `admin_logs` - Audit trail of admin actions
- `analytics_events` - Detailed event tracking
- `daily_statistics` - Aggregated daily metrics
- `search_queries` - Search analytics

#### Advanced Features (Complete)
- `polls` - Community polls and surveys
- `poll_options` - Poll choices
- `poll_votes` - User votes
- `direct_messages` - Private messaging
- `conversations` - Message threads
- `interest_groups` - Topic-based groups
- `shared_resources` - Tool library
- `resource_bookings` - Resource reservations

### Supporting Tables
- `categories` - Hierarchical categories for events and marketplace
- `tags` - Flexible tagging system
- `notification_templates` - Notification message templates

## Deployment Instructions

### Prerequisites

1. **Supabase CLI** installed:
   ```bash
   npm install -g supabase
   ```

2. **Supabase Project** created at [supabase.com](https://supabase.com)

3. **Environment Variables** configured:
   ```bash
   export SUPABASE_PROJECT_ID="your-project-id"
   export SUPABASE_DB_PASSWORD="your-database-password"
   ```

### Option 1: Deploy Using Supabase CLI (Recommended)

1. **Link to your Supabase project:**
   ```bash
   cd backend-community-forum
   supabase link --project-ref your-project-ref
   ```

2. **Run migrations:**
   ```bash
   supabase db push
   ```

3. **Verify migrations:**
   ```bash
   supabase db diff
   ```

### Option 2: Deploy Using SQL Editor

1. Go to your Supabase Dashboard
2. Navigate to SQL Editor
3. Run each migration file in order (001 through 010)
4. Verify no errors occurred

### Option 3: Deploy Using Scripts

We've provided helper scripts for deployment:

```bash
# Make scripts executable
chmod +x deploy.sh rollback.sh

# Deploy all migrations
./deploy.sh

# Or deploy specific migration
./deploy.sh 001
```

## Post-Deployment Steps

### 1. Create Admin User

```sql
-- Insert admin user
INSERT INTO users (
    email, 
    username, 
    full_name, 
    password_hash, 
    is_admin, 
    is_verified,
    email_verified,
    terms_accepted,
    privacy_policy_accepted
) VALUES (
    'admin@communityforum.nl',
    'admin',
    'Admin User',
    '$2a$10$...', -- Use bcrypt to hash password
    TRUE,
    TRUE,
    TRUE,
    TRUE,
    TRUE
);
```

### 2. Create Initial Neighborhoods

```sql
-- Example: Create Amsterdam Jordaan neighborhood
INSERT INTO neighborhoods (
    name,
    slug,
    city,
    district,
    postal_code,
    description,
    short_description,
    center_latitude,
    center_longitude
) VALUES (
    'Jordaan',
    'amsterdam-jordaan',
    'Amsterdam',
    'Centrum',
    '1015',
    'Historic neighborhood in Amsterdam with canals and culture',
    'Historic Amsterdam neighborhood',
    52.3756,
    4.8839
);
```

### 3. Refresh Materialized Views

```sql
-- Refresh all materialized views
SELECT refresh_user_activity_summary();
SELECT refresh_neighborhood_statistics();
SELECT refresh_popular_tags();
```

### 4. Set Up Scheduled Jobs (Optional)

If using pg_cron extension:

```sql
-- Enable pg_cron
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- Schedule daily cleanup
SELECT cron.schedule('cleanup-sessions', '0 2 * * *', 'SELECT cleanup_expired_sessions();');
SELECT cron.schedule('cleanup-notifications', '0 3 * * *', 'SELECT cleanup_old_notifications();');
SELECT cron.schedule('refresh-stats', '0 5 * * *', 
    'SELECT refresh_user_activity_summary(); 
     SELECT refresh_neighborhood_statistics(); 
     SELECT refresh_popular_tags();'
);
```

## API Endpoint to Database Mapping

### Authentication Endpoints
- `POST /api/auth/register` → `users`, `privacy_settings`, `notification_preferences`
- `POST /api/auth/login` → `users`, `user_sessions`
- `GET /api/users/profile` → `users`, `privacy_settings`

### Events Endpoints
- `GET /api/events` → `events` (with filters)
- `POST /api/events` → `events`, `event_images`
- `GET /api/events/{id}` → `events` (with related data)
- `POST /api/events/{id}/register` → `event_registrations`
- `GET /api/events/{id}/attendees` → `event_registrations`
- `GET /api/events/categories` → `categories` (where category_type='EVENT')

### Marketplace Endpoints
- `GET /api/marketplace` → `market_listings` (with filters)
- `POST /api/marketplace` → `market_listings`, `market_listing_images`
- `POST /api/marketplace/{id}/request` → `market_listing_requests`
- `GET /api/marketplace/categories` → `categories` (where category_type='MARKETPLACE')

### Community Posts Endpoints
- `GET /api/community-posts` → `community_posts` (with filters)
- `POST /api/community-posts` → `community_posts`, `community_post_images`
- `GET /api/community-posts/{id}/comments` → `community_post_comments`
- `POST /api/community-posts/{id}/comments` → `community_post_comments`

### Neighborhoods Endpoints
- `GET /api/neighborhoods` → `neighborhoods`
- `GET /api/neighborhoods/{id}` → `neighborhoods` (with statistics)
- `GET /api/neighborhoods/{id}/events` → `events` (filtered by neighborhood)

## Database Maintenance

### Regular Tasks

1. **Daily:**
   - Clean up expired sessions
   - Archive old notifications

2. **Weekly:**
   - Refresh materialized views
   - Clean up old analytics data
   - Update neighborhood statistics

3. **Monthly:**
   - Full VACUUM ANALYZE
   - Review and optimize slow queries
   - Audit admin logs

### Backup Strategy

1. **Automated Backups:**
   - Supabase provides automatic daily backups
   - Retention: 7 days for free tier, 30 days for pro

2. **Manual Backups:**
   ```bash
   # Export schema
   supabase db dump --schema-only > schema.sql
   
   # Export data
   supabase db dump --data-only > data.sql
   ```

## Performance Considerations

### Optimized Queries

1. **Use indexes for filtering:**
   - All frequently queried columns have indexes
   - Composite indexes for common filter combinations

2. **Use materialized views for analytics:**
   - `user_activity_summary`
   - `neighborhood_statistics`
   - `popular_tags`

3. **Leverage RLS policies:**
   - All tables have appropriate RLS policies
   - Policies use efficient user context functions

### Scaling Recommendations

1. **< 10,000 users:** Current schema is sufficient
2. **10,000 - 100,000 users:**
   - Consider connection pooling (PgBouncer)
   - Monitor query performance
3. **> 100,000 users:**
   - Implement read replicas
   - Consider partitioning large tables (analytics_events)
   - Archive old data to separate tables

## Troubleshooting

### Common Issues

1. **RLS preventing access:**
   ```sql
   -- Check RLS status
   SELECT schemaname, tablename, rowsecurity 
   FROM pg_tables 
   WHERE schemaname = 'public';
   
   -- Temporarily disable for debugging (NOT in production)
   ALTER TABLE table_name DISABLE ROW LEVEL SECURITY;
   ```

2. **Slow queries:**
   ```sql
   -- Check slow queries
   SELECT * FROM pg_stat_statements 
   ORDER BY total_exec_time DESC 
   LIMIT 10;
   ```

3. **Materialized views out of date:**
   ```sql
   -- Check last refresh time
   SELECT schemaname, matviewname, last_refresh 
   FROM pg_matviews;
   ```

## Support

For issues or questions:
- Review the business requirements document
- Check Supabase documentation: https://supabase.com/docs
- Database design follows PostgreSQL best practices

## License

Internal use only - Community Forum Project
