import { getSupabaseAdmin } from '../config/database';

export class AnalyticsService {
  private getPeriodDate(period: string): string {
    const now = new Date();
    switch (period) {
      case 'day':
        now.setDate(now.getDate() - 1);
        break;
      case 'week':
        now.setDate(now.getDate() - 7);
        break;
      case 'month':
        now.setMonth(now.getMonth() - 1);
        break;
      case 'year':
        now.setFullYear(now.getFullYear() - 1);
        break;
    }
    return now.toISOString();
  }

  async getDashboard(userId: string) {
    const supabase = getSupabaseAdmin();

    const [
      { count: myPosts },
      { count: myEvents },
      { count: myListings },
      { count: myComments },
      { count: unreadNotifications },
    ] = await Promise.all([
      supabase
        .from('community_posts')
        .select('id', { count: 'exact', head: true })
        .eq('author_id', userId)
        .is('deleted_at', null),
      supabase
        .from('events')
        .select('id', { count: 'exact', head: true })
        .eq('created_by', userId),
      supabase
        .from('market_listings')
        .select('id', { count: 'exact', head: true })
        .eq('seller_id', userId),
      supabase
        .from('community_post_comments')
        .select('id', { count: 'exact', head: true })
        .eq('user_id', userId)
        .is('deleted_at', null),
      supabase
        .from('notifications')
        .select('id', { count: 'exact', head: true })
        .eq('user_id', userId)
        .eq('is_read', false),
    ]);

    const { data: recentActivity } = await supabase
      .from('community_posts')
      .select('id, title, created_at, view_count, comment_count, reaction_count')
      .eq('author_id', userId)
      .is('deleted_at', null)
      .order('created_at', { ascending: false })
      .limit(5);

    return {
      summary: {
        posts_count: myPosts || 0,
        events_count: myEvents || 0,
        listings_count: myListings || 0,
        comments_count: myComments || 0,
        unread_notifications: unreadNotifications || 0,
      },
      recent_activity: recentActivity || [],
    };
  }

  async getTrends(filters: any) {
    const supabase = getSupabaseAdmin();
    const startDate = this.getPeriodDate(filters.period);

    const trends: any = {};

    if (filters.metric === 'users' || filters.metric === 'all') {
      const { count: newUsers } = await supabase
        .from('users')
        .select('id', { count: 'exact', head: true })
        .gte('created_at', startDate);

      trends.new_users = newUsers || 0;
    }

    if (filters.metric === 'posts' || filters.metric === 'all') {
      const { count: newPosts } = await supabase
        .from('community_posts')
        .select('id', { count: 'exact', head: true })
        .gte('created_at', startDate)
        .is('deleted_at', null);

      trends.new_posts = newPosts || 0;
    }

    if (filters.metric === 'events' || filters.metric === 'all') {
      const { count: newEvents } = await supabase
        .from('events')
        .select('id', { count: 'exact', head: true })
        .gte('created_at', startDate);

      trends.new_events = newEvents || 0;
    }

    if (filters.metric === 'listings' || filters.metric === 'all') {
      const { count: newListings } = await supabase
        .from('market_listings')
        .select('id', { count: 'exact', head: true })
        .gte('created_at', startDate);

      trends.new_listings = newListings || 0;
    }

    return {
      period: filters.period,
      start_date: startDate,
      trends,
    };
  }

  async getUserActivity(userId: string, filters: any) {
    const supabase = getSupabaseAdmin();
    const startDate = this.getPeriodDate(filters.period);

    const [
      { count: postsCreated },
      { count: commentsPosted },
      { count: eventsCreated },
      { count: eventsAttended },
      { count: listingsCreated },
      { count: reactionsGiven },
    ] = await Promise.all([
      supabase
        .from('community_posts')
        .select('id', { count: 'exact', head: true })
        .eq('author_id', userId)
        .gte('created_at', startDate)
        .is('deleted_at', null),
      supabase
        .from('community_post_comments')
        .select('id', { count: 'exact', head: true })
        .eq('user_id', userId)
        .gte('created_at', startDate)
        .is('deleted_at', null),
      supabase
        .from('events')
        .select('id', { count: 'exact', head: true })
        .eq('created_by', userId)
        .gte('created_at', startDate),
      supabase
        .from('event_registrations')
        .select('id', { count: 'exact', head: true })
        .eq('user_id', userId)
        .gte('registered_at', startDate),
      supabase
        .from('market_listings')
        .select('id', { count: 'exact', head: true })
        .eq('seller_id', userId)
        .gte('created_at', startDate),
      supabase
        .from('post_reactions')
        .select('id', { count: 'exact', head: true })
        .eq('user_id', userId)
        .gte('created_at', startDate),
    ]);

    return {
      period: filters.period,
      start_date: startDate,
      activity: {
        posts_created: postsCreated || 0,
        comments_posted: commentsPosted || 0,
        events_created: eventsCreated || 0,
        events_attended: eventsAttended || 0,
        listings_created: listingsCreated || 0,
        reactions_given: reactionsGiven || 0,
      },
    };
  }

  async getAdminUserAnalytics(filters: any) {
    const supabase = getSupabaseAdmin();
    const startDate = this.getPeriodDate(filters.period);

    let userQuery = supabase
      .from('users')
      .select('id, created_at', { count: 'exact' });

    if (filters.neighborhood_id) {
      userQuery = userQuery.eq('neighborhood_id', filters.neighborhood_id);
    }

    const { count: totalUsers } = await userQuery;

    const { count: newUsers } = await supabase
      .from('users')
      .select('id', { count: 'exact', head: true })
      .gte('created_at', startDate);

    const { count: activeUsers } = await supabase
      .from('users')
      .select('id', { count: 'exact', head: true })
      .gte('last_login_at', startDate);

    const { count: verifiedUsers } = await supabase
      .from('users')
      .select('id', { count: 'exact', head: true })
      .eq('is_verified', true);

    return {
      period: filters.period,
      start_date: startDate,
      user_stats: {
        total_users: totalUsers || 0,
        new_users: newUsers || 0,
        active_users: activeUsers || 0,
        verified_users: verifiedUsers || 0,
      },
    };
  }

  async getAdminEngagementMetrics(filters: any) {
    const supabase = getSupabaseAdmin();
    const startDate = this.getPeriodDate(filters.period);

    const engagement: any = {};

    if (filters.content_type === 'posts' || filters.content_type === 'all') {
      const [
        { count: totalPosts },
        { count: totalComments },
        { count: totalReactions },
      ] = await Promise.all([
        supabase
          .from('community_posts')
          .select('id', { count: 'exact', head: true })
          .gte('created_at', startDate)
          .is('deleted_at', null),
        supabase
          .from('community_post_comments')
          .select('id', { count: 'exact', head: true })
          .gte('created_at', startDate)
          .is('deleted_at', null),
        supabase
          .from('post_reactions')
          .select('id', { count: 'exact', head: true })
          .gte('created_at', startDate),
      ]);

      engagement.posts = {
        total_posts: totalPosts || 0,
        total_comments: totalComments || 0,
        total_reactions: totalReactions || 0,
      };
    }

    if (filters.content_type === 'events' || filters.content_type === 'all') {
      const [
        { count: totalEvents },
        { count: totalRegistrations },
      ] = await Promise.all([
        supabase
          .from('events')
          .select('id', { count: 'exact', head: true })
          .gte('created_at', startDate),
        supabase
          .from('event_registrations')
          .select('id', { count: 'exact', head: true })
          .gte('registered_at', startDate),
      ]);

      engagement.events = {
        total_events: totalEvents || 0,
        total_registrations: totalRegistrations || 0,
      };
    }

    if (filters.content_type === 'listings' || filters.content_type === 'all') {
      const [
        { count: totalListings },
        { count: activeListings },
        { count: soldListings },
      ] = await Promise.all([
        supabase
          .from('market_listings')
          .select('id', { count: 'exact', head: true })
          .gte('created_at', startDate),
        supabase
          .from('market_listings')
          .select('id', { count: 'exact', head: true })
          .eq('status', 'ACTIVE'),
        supabase
          .from('market_listings')
          .select('id', { count: 'exact', head: true })
          .eq('status', 'SOLD')
          .gte('updated_at', startDate),
      ]);

      engagement.listings = {
        total_listings: totalListings || 0,
        active_listings: activeListings || 0,
        sold_listings: soldListings || 0,
      };
    }

    return {
      period: filters.period,
      start_date: startDate,
      engagement,
    };
  }

  async getAdminContentAnalytics(filters: any) {
    const supabase = getSupabaseAdmin();
    const startDate = this.getPeriodDate(filters.period);

    const content: any = {};

    if (filters.content_type === 'posts' || filters.content_type === 'all') {
      const { data: topPosts } = await supabase
        .from('community_posts')
        .select('id, title, view_count, comment_count, reaction_count')
        .gte('created_at', startDate)
        .is('deleted_at', null)
        .order('view_count', { ascending: false })
        .limit(10);

      content.top_posts = topPosts || [];
    }

    if (filters.content_type === 'events' || filters.content_type === 'all') {
      const { data: topEvents } = await supabase
        .from('events')
        .select('id, title, registered_count, waitlist_count')
        .gte('created_at', startDate)
        .order('registered_count', { ascending: false })
        .limit(10);

      content.top_events = topEvents || [];
    }

    if (filters.content_type === 'listings' || filters.content_type === 'all') {
      const { data: topListings } = await supabase
        .from('market_listings')
        .select('id, title, view_count, saved_count')
        .gte('created_at', startDate)
        .order('view_count', { ascending: false })
        .limit(10);

      content.top_listings = topListings || [];
    }

    return {
      period: filters.period,
      start_date: startDate,
      content,
    };
  }

  async getAdminModerationStats(filters: any) {
    const supabase = getSupabaseAdmin();
    const startDate = this.getPeriodDate(filters.period);

    const [
      { count: reportedPosts },
      { count: reportedComments },
      { count: reportedListings },
      { count: reportedUsers },
    ] = await Promise.all([
      supabase
        .from('community_posts')
        .select('id', { count: 'exact', head: true })
        .eq('is_reported', true)
        .gte('created_at', startDate),
      supabase
        .from('community_post_comments')
        .select('id', { count: 'exact', head: true })
        .eq('is_reported', true)
        .gte('created_at', startDate),
      supabase
        .from('market_listings')
        .select('id', { count: 'exact', head: true })
        .eq('is_reported', true)
        .gte('created_at', startDate),
      supabase
        .from('users')
        .select('id', { count: 'exact', head: true })
        .eq('is_reported', true)
        .gte('created_at', startDate),
    ]);

    return {
      period: filters.period,
      start_date: startDate,
      moderation: {
        reported_posts: reportedPosts || 0,
        reported_comments: reportedComments || 0,
        reported_listings: reportedListings || 0,
        reported_users: reportedUsers || 0,
        total_reports: (reportedPosts || 0) + (reportedComments || 0) + (reportedListings || 0) + (reportedUsers || 0),
      },
    };
  }
}
