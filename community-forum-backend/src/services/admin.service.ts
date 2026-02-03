import { getSupabaseAdmin } from '../config/database';
import { NotFoundError, ForbiddenError } from '../utils/errors';

export class AdminService {
  async listUsers(filters: any) {
    const supabase = getSupabaseAdmin();
    const page = filters.page || 1;
    const limit = filters.limit || 20;
    const offset = (page - 1) * limit;

    let query = supabase
      .from('users')
      .select(`*`, { count: 'exact' });

    if (filters.role) {
      query = query.eq('role', filters.role);
    }

    if (filters.status) {
      query = query.eq('status', filters.status);
    }

    if (filters.is_verified !== undefined) {
      query = query.eq('is_verified', filters.is_verified);
    }

    if (filters.search) {
      query = query.or(`full_name.ilike.%${filters.search}%,email.ilike.%${filters.search}%`);
    }

    const { data: users, error, count } = await query
      .order(filters.sort_by || 'created_at', { ascending: filters.sort_order === 'asc' })
      .range(offset, offset + limit - 1);

    if (error) throw error;

    const sanitizedUsers = (users || []).map(user => {
      const { password_hash, ...userWithoutPassword } = user;
      return userWithoutPassword;
    });

    return {
      users: sanitizedUsers,
      pagination: {
        page,
        limit,
        total: count || 0,
      },
    };
  }

  async getUserById(userId: string) {
    const supabase = getSupabaseAdmin();

    const { data: user, error } = await supabase
      .from('users')
      .select('*')
      .eq('id', userId)
      .single();

    if (error || !user) {
      throw new NotFoundError('User');
    }

    const { password_hash, ...userWithoutPassword } = user;

    const [
      { count: postsCount },
      { count: eventsCount },
      { count: listingsCount },
      { count: commentsCount },
    ] = await Promise.all([
      supabase
        .from('community_posts')
        .select('id', { count: 'exact', head: true })
        .eq('author_id', userId),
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
        .eq('user_id', userId),
    ]);

    return {
      ...userWithoutPassword,
      stats: {
        posts: postsCount || 0,
        events: eventsCount || 0,
        listings: listingsCount || 0,
        comments: commentsCount || 0,
      },
    };
  }

  async updateUserRole(adminId: string, userId: string, newRole: string) {
    const supabase = getSupabaseAdmin();

    const { data: admin } = await supabase
      .from('users')
      .select('role')
      .eq('id', adminId)
      .single();

    if (admin?.role !== 'ADMIN') {
      throw new ForbiddenError('Only admins can change user roles');
    }

    const { error } = await supabase
      .from('users')
      .update({ role: newRole, updated_at: new Date().toISOString() })
      .eq('id', userId);

    if (error) throw error;

    return { message: 'User role updated successfully' };
  }

  async updateUserStatus(userId: string, statusData: any) {
    const supabase = getSupabaseAdmin();

    const updateData: any = {
      status: statusData.status,
      updated_at: new Date().toISOString(),
    };

    if (statusData.status === 'SUSPENDED' || statusData.status === 'BANNED') {
      updateData.suspended_at = new Date().toISOString();
      updateData.suspension_reason = statusData.reason;
    }

    const { error } = await supabase
      .from('users')
      .update(updateData)
      .eq('id', userId);

    if (error) throw error;

    return { message: 'User status updated successfully' };
  }

  async listReportedContent(filters: any) {
    const supabase = getSupabaseAdmin();
    const page = filters.page || 1;
    const limit = filters.limit || 20;
    const offset = (page - 1) * limit;

    const reportedContent: any[] = [];

    if (!filters.content_type || filters.content_type === 'post') {
      const { data: posts } = await supabase
        .from('community_posts')
        .select('id, title, author_id, created_at, is_reported, report_count')
        .eq('is_reported', true)
        .order('created_at', { ascending: false })
        .range(offset, offset + limit - 1);

      if (posts) {
        reportedContent.push(...posts.map(p => ({ ...p, content_type: 'post' })));
      }
    }

    if (!filters.content_type || filters.content_type === 'comment') {
      const { data: comments } = await supabase
        .from('community_post_comments')
        .select('id, content, user_id, created_at, is_reported')
        .eq('is_reported', true)
        .order('created_at', { ascending: false })
        .range(offset, offset + limit - 1);

      if (comments) {
        reportedContent.push(...comments.map(c => ({ ...c, content_type: 'comment' })));
      }
    }

    if (!filters.content_type || filters.content_type === 'listing') {
      const { data: listings } = await supabase
        .from('market_listings')
        .select('id, title, seller_id, created_at, is_reported')
        .eq('is_reported', true)
        .order('created_at', { ascending: false })
        .range(offset, offset + limit - 1);

      if (listings) {
        reportedContent.push(...listings.map(l => ({ ...l, content_type: 'listing' })));
      }
    }

    return {
      reported_content: reportedContent,
      pagination: {
        page,
        limit,
        total: reportedContent.length,
      },
    };
  }

  async moderateContent(contentId: string, contentType: string, moderationData: any) {
    const supabase = getSupabaseAdmin();

    let table: string;
    switch (contentType) {
      case 'post':
        table = 'community_posts';
        break;
      case 'comment':
        table = 'community_post_comments';
        break;
      case 'listing':
        table = 'market_listings';
        break;
      default:
        throw new Error('Invalid content type');
    }

    const updateData: any = {
      is_reported: moderationData.action !== 'remove',
      updated_at: new Date().toISOString(),
    };

    if (moderationData.action === 'remove') {
      updateData.deleted_at = new Date().toISOString();
    }

    const { error } = await supabase
      .from(table)
      .update(updateData)
      .eq('id', contentId);

    if (error) throw error;

    return { message: `Content ${moderationData.action}d successfully` };
  }

  async listVerifications(filters: any) {
    const supabase = getSupabaseAdmin();
    const page = filters.page || 1;
    const limit = filters.limit || 20;
    const offset = (page - 1) * limit;

    let query = supabase
      .from('user_verifications')
      .select(`*`, { count: 'exact' });

    if (filters.status) {
      query = query.eq('verification_status', filters.status);
    }

    const { data: verifications, error, count } = await query
      .order('submitted_at', { ascending: false })
      .range(offset, offset + limit - 1);

    if (error) throw error;

    return {
      verifications: verifications || [],
      pagination: {
        page,
        limit,
        total: count || 0,
      },
    };
  }

  async reviewVerification(verificationId: string, reviewData: any) {
    const supabase = getSupabaseAdmin();

    const { data: verification } = await supabase
      .from('user_verifications')
      .select('user_id')
      .eq('id', verificationId)
      .single();

    if (!verification) {
      throw new NotFoundError('Verification request');
    }

    const { error: verificationError } = await supabase
      .from('user_verifications')
      .update({
        verification_status: reviewData.status,
        reviewed_at: new Date().toISOString(),
        admin_notes: reviewData.notes,
      })
      .eq('id', verificationId);

    if (verificationError) throw verificationError;

    if (reviewData.status === 'APPROVED') {
      const { error: userError } = await supabase
        .from('users')
        .update({ is_verified: true })
        .eq('id', verification.user_id);

      if (userError) throw userError;
    }

    return { message: 'Verification reviewed successfully' };
  }

  async listNeighborhoods(filters: any) {
    const supabase = getSupabaseAdmin();
    const page = filters.page || 1;
    const limit = filters.limit || 50;
    const offset = (page - 1) * limit;

    const { data: neighborhoods, error, count } = await supabase
      .from('neighborhoods')
      .select(`*`, { count: 'exact' })
      .order('name', { ascending: true })
      .range(offset, offset + limit - 1);

    if (error) throw error;

    return {
      neighborhoods: neighborhoods || [],
      pagination: {
        page,
        limit,
        total: count || 0,
      },
    };
  }

  async createNeighborhood(neighborhoodData: any) {
    const supabase = getSupabaseAdmin();

    const slug = neighborhoodData.name
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-|-$/g, '');

    const { data: neighborhood, error } = await supabase
      .from('neighborhoods')
      .insert({
        ...neighborhoodData,
        slug: `${slug}-${Date.now()}`,
      })
      .select()
      .single();

    if (error) throw error;

    return neighborhood;
  }

  async updateNeighborhood(neighborhoodId: string, updateData: any) {
    const supabase = getSupabaseAdmin();

    const { data: neighborhood, error } = await supabase
      .from('neighborhoods')
      .update({
        ...updateData,
        updated_at: new Date().toISOString(),
      })
      .eq('id', neighborhoodId)
      .select()
      .single();

    if (error) throw error;

    return neighborhood;
  }

  async deleteNeighborhood(neighborhoodId: string) {
    const supabase = getSupabaseAdmin();

    const { count: usersCount } = await supabase
      .from('users')
      .select('id', { count: 'exact', head: true })
      .eq('neighborhood_id', neighborhoodId);

    if (usersCount && usersCount > 0) {
      throw new ForbiddenError('Cannot delete neighborhood with existing members');
    }

    const { error } = await supabase
      .from('neighborhoods')
      .delete()
      .eq('id', neighborhoodId);

    if (error) throw error;

    return { message: 'Neighborhood deleted successfully' };
  }
}
