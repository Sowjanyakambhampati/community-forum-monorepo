import { getSupabaseAdmin } from '../config/database';
import { NotFoundError } from '../utils/errors';

export class NeighborhoodsService {
  async getNeighborhoods(filters: any) {
    const supabase = getSupabaseAdmin();
    const page = filters.page || 1;
    const limit = filters.limit || 20;
    const offset = (page - 1) * limit;

    let query = supabase
      .from('neighborhoods')
      .select(`*`, { count: 'exact' });

    if (filters.city) {
      query = query.ilike('city', `%${filters.city}%`);
    }

    if (filters.search) {
      query = query.or(`name.ilike.%${filters.search}%,city.ilike.%${filters.search}%,description.ilike.%${filters.search}%`);
    }

    const { data: neighborhoods, error, count } = await query
      .order(filters.sort_by || 'name', { ascending: filters.sort_order === 'asc' })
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

  async getNeighborhoodById(neighborhoodId: string) {
    const supabase = getSupabaseAdmin();

    const { data: neighborhood, error } = await supabase
      .from('neighborhoods')
      .select('*')
      .eq('id', neighborhoodId)
      .single();

    if (error || !neighborhood) {
      throw new NotFoundError('Neighborhood');
    }

    return neighborhood;
  }

  async searchNeighborhoods(query: string, limit: number = 10) {
    const supabase = getSupabaseAdmin();

    const { data: neighborhoods, error } = await supabase
      .from('neighborhoods')
      .select('id, name, city, description')
      .or(`name.ilike.%${query}%,city.ilike.%${query}%,description.ilike.%${query}%`)
      .limit(limit);

    if (error) throw error;

    return neighborhoods || [];
  }

  async getNeighborhoodStats(neighborhoodId: string) {
    const supabase = getSupabaseAdmin();

    const { data: neighborhood } = await supabase
      .from('neighborhoods')
      .select('id')
      .eq('id', neighborhoodId)
      .single();

    if (!neighborhood) {
      throw new NotFoundError('Neighborhood');
    }

    const [
      { count: memberCount },
      { count: postCount },
      { count: eventCount },
      { count: listingCount },
    ] = await Promise.all([
      supabase
        .from('users')
        .select('id', { count: 'exact', head: true })
        .eq('neighborhood_id', neighborhoodId),
      supabase
        .from('community_posts')
        .select('id', { count: 'exact', head: true })
        .eq('neighborhood_id', neighborhoodId)
        .is('deleted_at', null),
      supabase
        .from('events')
        .select('id', { count: 'exact', head: true })
        .eq('neighborhood_id', neighborhoodId)
        .neq('status', 'CANCELLED'),
      supabase
        .from('market_listings')
        .select('id', { count: 'exact', head: true })
        .eq('neighborhood_id', neighborhoodId)
        .eq('status', 'ACTIVE'),
    ]);

    const { data: recentPosts } = await supabase
      .from('community_posts')
      .select('id, title, category, created_at')
      .eq('neighborhood_id', neighborhoodId)
      .is('deleted_at', null)
      .order('created_at', { ascending: false })
      .limit(5);

    const { data: upcomingEvents } = await supabase
      .from('events')
      .select('id, title, event_date, location_name')
      .eq('neighborhood_id', neighborhoodId)
      .gte('event_date', new Date().toISOString())
      .neq('status', 'CANCELLED')
      .order('event_date', { ascending: true })
      .limit(5);

    return {
      neighborhood_id: neighborhoodId,
      member_count: memberCount || 0,
      post_count: postCount || 0,
      event_count: eventCount || 0,
      listing_count: listingCount || 0,
      recent_posts: recentPosts || [],
      upcoming_events: upcomingEvents || [],
    };
  }

  async getNearbyNeighborhoods(neighborhoodId: string, distance: number = 10, limit: number = 10) {
    const supabase = getSupabaseAdmin();

    const { data: sourceNeighborhood } = await supabase
      .from('neighborhoods')
      .select('center_latitude, center_longitude')
      .eq('id', neighborhoodId)
      .single();

    if (!sourceNeighborhood || !sourceNeighborhood.center_latitude || !sourceNeighborhood.center_longitude) {
      throw new NotFoundError('Neighborhood or coordinates not found');
    }

    const lat = sourceNeighborhood.center_latitude;
    const lon = sourceNeighborhood.center_longitude;

    // Simple bounding box calculation (approximate)
    // 1 degree latitude ≈ 111 km
    const latOffset = distance / 111;
    const lonOffset = distance / (111 * Math.cos((lat * Math.PI) / 180));

    const { data: neighborhoods, error } = await supabase
      .from('neighborhoods')
      .select('id, name, city, center_latitude, center_longitude')
      .neq('id', neighborhoodId)
      .gte('center_latitude', lat - latOffset)
      .lte('center_latitude', lat + latOffset)
      .gte('center_longitude', lon - lonOffset)
      .lte('center_longitude', lon + lonOffset)
      .limit(limit);

    if (error) throw error;

    // Calculate actual distances using Haversine formula
    const neighborhoodsWithDistance = (neighborhoods || [])
      .map(n => {
        if (!n.center_latitude || !n.center_longitude) return null;
        
        const dist = this.calculateDistance(
          lat,
          lon,
          n.center_latitude,
          n.center_longitude
        );

        return {
          ...n,
          distance_km: Math.round(dist * 10) / 10,
        };
      })
      .filter(n => n !== null && n.distance_km <= distance)
      .sort((a, b) => (a?.distance_km || 0) - (b?.distance_km || 0));

    return neighborhoodsWithDistance;
  }

  private calculateDistance(lat1: number, lon1: number, lat2: number, lon2: number): number {
    const R = 6371; // Earth's radius in km
    const dLat = this.toRad(lat2 - lat1);
    const dLon = this.toRad(lon2 - lon1);
    const a =
      Math.sin(dLat / 2) * Math.sin(dLat / 2) +
      Math.cos(this.toRad(lat1)) *
        Math.cos(this.toRad(lat2)) *
        Math.sin(dLon / 2) *
        Math.sin(dLon / 2);
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return R * c;
  }

  private toRad(degrees: number): number {
    return degrees * (Math.PI / 180);
  }
}
