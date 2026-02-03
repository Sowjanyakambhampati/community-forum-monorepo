import { getSupabase, getSupabaseAdmin } from '../config/database';
import { NotFoundError, ForbiddenError, ConflictError } from '../utils/errors';

export class EventsService {
  async createEvent(userId: string, eventData: any) {
    const supabase = getSupabaseAdmin();

    const { data: event, error } = await supabase
      .from('events')
      .insert({
        ...eventData,
        created_by: userId,
        status: 'PUBLISHED',
      })
      .select()
      .single();

    if (error) throw error;

    if (eventData.tags && eventData.tags.length > 0) {
      const tagPromises = eventData.tags.map(async (tagName: string) => {
        let { data: tag } = await supabase
          .from('tags')
          .select('id')
          .eq('name', tagName)
          .single();

        if (!tag) {
          const { data: newTag } = await supabase
            .from('tags')
            .insert({ name: tagName })
            .select('id')
            .single();
          tag = newTag;
        }

        if (tag) {
          await supabase
            .from('event_tags')
            .insert({ event_id: event.id, tag_id: tag.id });
        }
      });

      await Promise.all(tagPromises);
    }

    return this.getEventById(event.id, userId);
  }

  async getEvents(filters: any, userId?: string) {
    const supabase = getSupabaseAdmin();
    const page = filters.page || 1;
    const limit = filters.limit || 20;
    const offset = (page - 1) * limit;

    let query = supabase
      .from('events')
      .select(`
        *,
        category:categories(id, name, category_type)
      `, { count: 'exact' })
      .eq('status', 'PUBLISHED')
      .is('deleted_at', null);

    if (filters.category_id) {
      query = query.eq('category_id', filters.category_id);
    }

    if (filters.neighborhood_id) {
      query = query.eq('neighborhood_id', filters.neighborhood_id);
    }

    if (filters.is_free !== undefined) {
      query = query.eq('is_free', filters.is_free);
    }

    if (filters.search) {
      query = query.or(`title.ilike.%${filters.search}%,description.ilike.%${filters.search}%`);
    }

    const { data: events, error, count } = await query
      .order(filters.sort_by || 'start_date', { ascending: filters.sort_order === 'asc' })
      .range(offset, offset + limit - 1);

    if (error) throw error;

    const eventsWithCount = await Promise.all((events || []).map(async (event) => {
      const { count: regCount } = await supabase
        .from('event_registrations')
        .select('*', { count: 'exact', head: true })
        .eq('event_id', event.id);
      
      return {
        ...event,
        current_registrations: regCount || event.current_registrations || 0,
      };
    }));

    return {
      events: eventsWithCount,
      pagination: {
        page,
        limit,
        total: count || 0,
      },
    };
  }

  async getEventById(eventId: string, userId?: string) {
    const supabase = getSupabaseAdmin();

    const { data: event, error } = await supabase
      .from('events')
      .select(`
        *,
        category:categories(id, name, category_type, description),
        neighborhood:neighborhoods(id, name, city),
        images:event_images(id, image_url, display_order),
        tags:event_tags(tag:tags(id, name))
      `)
      .eq('id', eventId)
      .is('deleted_at', null)
      .single();

    if (error || !event) {
      throw new NotFoundError('Event');
    }

    if (userId) {
      const { data: registration } = await supabase
        .from('event_registrations')
        .select('id, status, number_of_guests')
        .eq('event_id', eventId)
        .eq('user_id', userId)
        .single();

      const { data: saved } = await supabase
        .from('event_saved')
        .select('id')
        .eq('event_id', eventId)
        .eq('user_id', userId)
        .single();

      event.user_registration = registration;
      event.user_saved = !!saved;
    }

    return event;
  }

  async updateEvent(eventId: string, userId: string, userRole: string, updateData: any) {
    const supabase = getSupabaseAdmin();

    const { data: event } = await supabase
      .from('events')
      .select('created_by')
      .eq('id', eventId)
      .single();

    if (!event) {
      throw new NotFoundError('Event');
    }

    if (event.created_by !== userId && userRole !== 'ADMIN') {
      throw new ForbiddenError('You can only update your own events');
    }

    const { data: updatedEvent, error } = await supabase
      .from('events')
      .update(updateData)
      .eq('id', eventId)
      .select()
      .single();

    if (error) throw error;

    return this.getEventById(eventId, userId);
  }

  async deleteEvent(eventId: string, userId: string, userRole: string) {
    const supabase = getSupabaseAdmin();

    const { data: event } = await supabase
      .from('events')
      .select('created_by')
      .eq('id', eventId)
      .single();

    if (!event) {
      throw new NotFoundError('Event');
    }

    if (event.created_by !== userId && userRole !== 'ADMIN') {
      throw new ForbiddenError('You can only delete your own events');
    }

    const { error } = await supabase
      .from('events')
      .update({ deleted_at: new Date().toISOString() })
      .eq('id', eventId);

    if (error) throw error;

    return { message: 'Event deleted successfully' };
  }

  async registerForEvent(eventId: string, userId: string, registrationData: any) {
    const supabase = getSupabaseAdmin();

    const { data: event } = await supabase
      .from('events')
      .select('capacity, current_registrations, allow_guests, max_guests_per_registration')
      .eq('id', eventId)
      .single();

    if (!event) {
      throw new NotFoundError('Event');
    }

    const { data: existingRegistration } = await supabase
      .from('event_registrations')
      .select('id, status')
      .eq('event_id', eventId)
      .eq('user_id', userId)
      .single();

    if (existingRegistration) {
      throw new ConflictError('You are already registered for this event');
    }

    if (!event.allow_guests && registrationData.number_of_guests > 0) {
      throw new ForbiddenError('This event does not allow guests');
    }

    if (registrationData.number_of_guests > event.max_guests_per_registration) {
      throw new ForbiddenError(`Maximum ${event.max_guests_per_registration} guests allowed`);
    }

    const totalAttendees = 1 + (registrationData.number_of_guests || 0);
    const spotsAvailable = event.capacity ? event.capacity - event.current_registrations : Infinity;
    
    let status = 'REGISTERED';
    let waitlistPosition = null;

    if (event.capacity && totalAttendees > spotsAvailable) {
      status = 'WAITLIST';
      const { count } = await supabase
        .from('event_registrations')
        .select('id', { count: 'exact' })
        .eq('event_id', eventId)
        .eq('status', 'WAITLIST');
      waitlistPosition = (count || 0) + 1;
    }

    const { data: registration, error } = await supabase
      .from('event_registrations')
      .insert({
        event_id: eventId,
        user_id: userId,
        status,
        waitlist_position: waitlistPosition,
        ...registrationData,
      })
      .select()
      .single();

    if (error) throw error;

    return registration;
  }

  async cancelRegistration(eventId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { data: registration } = await supabase
      .from('event_registrations')
      .select('id, status')
      .eq('event_id', eventId)
      .eq('user_id', userId)
      .single();

    if (!registration) {
      throw new NotFoundError('Registration');
    }

    const { error } = await supabase
      .from('event_registrations')
      .update({ status: 'CANCELLED', cancelled_at: new Date().toISOString() })
      .eq('id', registration.id);

    if (error) throw error;

    return { message: 'Registration cancelled successfully' };
  }

  async saveEvent(eventId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { data: existing } = await supabase
      .from('event_saved')
      .select('id')
      .eq('event_id', eventId)
      .eq('user_id', userId)
      .single();

    if (existing) {
      throw new ConflictError('Event already saved');
    }

    const { error } = await supabase
      .from('event_saved')
      .insert({ event_id: eventId, user_id: userId });

    if (error) throw error;

    return { message: 'Event saved successfully' };
  }

  async unsaveEvent(eventId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { error } = await supabase
      .from('event_saved')
      .delete()
      .eq('event_id', eventId)
      .eq('user_id', userId);

    if (error) throw error;

    return { message: 'Event unsaved successfully' };
  }

  async getEventComments(eventId: string) {
    const supabase = getSupabaseAdmin();

    const { data: comments, error } = await supabase
      .from('event_comments')
      .select(`*`)
      .eq('event_id', eventId)
      .is('deleted_at', null)
      .order('created_at', { ascending: true });

    if (error) throw error;

    return comments || [];
  }

  async addComment(eventId: string, userId: string, commentData: any) {
    const supabase = getSupabaseAdmin();

    const { data: comment, error } = await supabase
      .from('event_comments')
      .insert({
        event_id: eventId,
        user_id: userId,
        ...commentData,
      })
      .select(`*`)
      .single();

    if (error) throw error;

    return comment;
  }

  async getMyRegistrations(userId: string) {
    const supabase = getSupabaseAdmin();

    const { data: registrations, error } = await supabase
      .from('event_registrations')
      .select(`
        *,
        event:events(
          *,
          category:categories(id, name)
        )
      `)
      .eq('user_id', userId)
      .in('status', ['REGISTERED', 'WAITLIST'])
      .order('created_at', { ascending: false });

    if (error) throw error;

    return registrations || [];
  }

  async getCategories() {
    const supabase = getSupabaseAdmin();

    const { data: categories, error } = await supabase
      .from('categories')
      .select('*')
      .eq('category_type', 'EVENT')
      .order('name');

    if (error) throw error;

    return categories || [];
  }
}
