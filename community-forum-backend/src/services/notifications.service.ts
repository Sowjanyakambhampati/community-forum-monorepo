import { getSupabaseAdmin } from '../config/database';
import { NotFoundError } from '../utils/errors';

export class NotificationsService {
  async getNotifications(userId: string, filters: any) {
    const supabase = getSupabaseAdmin();
    const page = filters.page || 1;
    const limit = filters.limit || 20;
    const offset = (page - 1) * limit;

    let query = supabase
      .from('notifications')
      .select(`*`, { count: 'exact' })
      .eq('user_id', userId);

    if (filters.type) {
      query = query.eq('notification_type', filters.type);
    }

    if (filters.is_read !== undefined) {
      query = query.eq('is_read', filters.is_read);
    }

    const { data: notifications, error, count } = await query
      .order('created_at', { ascending: false })
      .range(offset, offset + limit - 1);

    if (error) throw error;

    return {
      notifications: notifications || [],
      pagination: {
        page,
        limit,
        total: count || 0,
      },
    };
  }

  async getUnreadCount(userId: string) {
    const supabase = getSupabaseAdmin();

    const { count, error } = await supabase
      .from('notifications')
      .select('id', { count: 'exact', head: true })
      .eq('user_id', userId)
      .eq('is_read', false);

    if (error) throw error;

    return { unread_count: count || 0 };
  }

  async markAsRead(userId: string, notificationId: string) {
    const supabase = getSupabaseAdmin();

    const { data: notification } = await supabase
      .from('notifications')
      .select('user_id')
      .eq('id', notificationId)
      .single();

    if (!notification) {
      throw new NotFoundError('Notification');
    }

    if (notification.user_id !== userId) {
      throw new NotFoundError('Notification');
    }

    const { error } = await supabase
      .from('notifications')
      .update({ is_read: true, read_at: new Date().toISOString() })
      .eq('id', notificationId);

    if (error) throw error;

    return { message: 'Notification marked as read' };
  }

  async markAllAsRead(userId: string) {
    const supabase = getSupabaseAdmin();

    const { error } = await supabase
      .from('notifications')
      .update({ is_read: true, read_at: new Date().toISOString() })
      .eq('user_id', userId)
      .eq('is_read', false);

    if (error) throw error;

    return { message: 'All notifications marked as read' };
  }

  async deleteNotification(userId: string, notificationId: string) {
    const supabase = getSupabaseAdmin();

    const { data: notification } = await supabase
      .from('notifications')
      .select('user_id')
      .eq('id', notificationId)
      .single();

    if (!notification) {
      throw new NotFoundError('Notification');
    }

    if (notification.user_id !== userId) {
      throw new NotFoundError('Notification');
    }

    const { error } = await supabase
      .from('notifications')
      .delete()
      .eq('id', notificationId);

    if (error) throw error;

    return { message: 'Notification deleted' };
  }

  async clearAllNotifications(userId: string) {
    const supabase = getSupabaseAdmin();

    const { error } = await supabase
      .from('notifications')
      .delete()
      .eq('user_id', userId);

    if (error) throw error;

    return { message: 'All notifications cleared' };
  }

  async subscribeToPush(userId: string, subscriptionData: any) {
    const supabase = getSupabaseAdmin();

    const { data: existing } = await supabase
      .from('push_subscriptions')
      .select('id')
      .eq('user_id', userId)
      .eq('endpoint', subscriptionData.subscription.endpoint)
      .single();

    if (existing) {
      const { error } = await supabase
        .from('push_subscriptions')
        .update({
          p256dh_key: subscriptionData.subscription.keys.p256dh,
          auth_key: subscriptionData.subscription.keys.auth,
          device_type: subscriptionData.device_type,
          updated_at: new Date().toISOString(),
        })
        .eq('id', existing.id);

      if (error) throw error;

      return { message: 'Push subscription updated' };
    }

    const { error } = await supabase
      .from('push_subscriptions')
      .insert({
        user_id: userId,
        endpoint: subscriptionData.subscription.endpoint,
        p256dh_key: subscriptionData.subscription.keys.p256dh,
        auth_key: subscriptionData.subscription.keys.auth,
        device_type: subscriptionData.device_type,
      });

    if (error) throw error;

    return { message: 'Successfully subscribed to push notifications' };
  }

  async unsubscribeFromPush(userId: string, endpoint?: string) {
    const supabase = getSupabaseAdmin();

    let query = supabase
      .from('push_subscriptions')
      .delete()
      .eq('user_id', userId);

    if (endpoint) {
      query = query.eq('endpoint', endpoint);
    }

    const { error } = await query;

    if (error) throw error;

    return { message: endpoint ? 'Unsubscribed from device' : 'Unsubscribed from all devices' };
  }

  async createNotification(notificationData: {
    user_id: string;
    notification_type: string;
    title: string;
    message: string;
    action_url?: string;
    related_entity_type?: string;
    related_entity_id?: string;
  }) {
    const supabase = getSupabaseAdmin();

    const { data: notification, error } = await supabase
      .from('notifications')
      .insert(notificationData)
      .select()
      .single();

    if (error) throw error;

    return notification;
  }
}
