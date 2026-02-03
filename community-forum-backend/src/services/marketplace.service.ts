import { getSupabaseAdmin } from '../config/database';
import { NotFoundError, ForbiddenError, ConflictError } from '../utils/errors';

export class MarketplaceService {
  async createListing(userId: string, listingData: any) {
    const supabase = getSupabaseAdmin();

    const slug = listingData.title
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-|-$/g, '');

    const { data: listing, error } = await supabase
      .from('market_listings')
      .insert({
        title: listingData.title,
        slug: `${slug}-${Date.now()}`,
        description: listingData.description,
        category_id: listingData.category_id,
        condition: listingData.condition,
        price: listingData.price,
        is_free: listingData.is_free,
        is_negotiable: listingData.is_negotiable,
        currency: listingData.currency || 'EUR',
        location_description: listingData.location_description,
        location_latitude: listingData.location_latitude,
        location_longitude: listingData.location_longitude,
        neighborhood_id: listingData.neighborhood_id,
        allow_messages: listingData.allow_messages,
        expires_at: listingData.expires_at,
        seller_id: userId,
        status: 'ACTIVE',
      })
      .select()
      .single();

    if (error) throw error;

    if (listingData.tags && listingData.tags.length > 0) {
      const tagPromises = listingData.tags.map(async (tagName: string) => {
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
            .from('market_listing_tags')
            .insert({ listing_id: listing.id, tag_id: tag.id });
        }
      });

      await Promise.all(tagPromises);
    }

    if (listingData.images && listingData.images.length > 0) {
      const imageInserts = listingData.images.map((url: string, index: number) => ({
        listing_id: listing.id,
        image_url: url,
        display_order: index + 1,
      }));

      await supabase.from('market_listing_images').insert(imageInserts);
    }

    return this.getListingById(listing.id, userId);
  }

  async getListings(filters: any, userId?: string) {
    const supabase = getSupabaseAdmin();
    const page = filters.page || 1;
    const limit = filters.limit || 20;
    const offset = (page - 1) * limit;

    let query = supabase
      .from('market_listings')
      .select(`
        *,
        category:categories(id, name, category_type)
      `, { count: 'exact' })
      .eq('status', 'ACTIVE')
      .is('deleted_at', null);

    if (filters.category_id) {
      query = query.eq('category_id', filters.category_id);
    }

    if (filters.condition) {
      query = query.eq('condition', filters.condition);
    }

    if (filters.is_free !== undefined) {
      query = query.eq('is_free', filters.is_free);
    }

    if (filters.min_price !== undefined) {
      query = query.gte('price', filters.min_price);
    }

    if (filters.max_price !== undefined) {
      query = query.lte('price', filters.max_price);
    }

    if (filters.search) {
      query = query.or(`title.ilike.%${filters.search}%,description.ilike.%${filters.search}%`);
    }

    const { data: listings, error, count } = await query
      .order(filters.sort_by || 'created_at', { ascending: filters.sort_order === 'asc' })
      .range(offset, offset + limit - 1);

    if (error) throw error;

    return {
      listings: listings || [],
      pagination: {
        page,
        limit,
        total: count || 0,
      },
    };
  }

  async getListingById(listingId: string, userId?: string) {
    const supabase = getSupabaseAdmin();

    const { data: listing, error } = await supabase
      .from('market_listings')
      .select(`
        *,
        category:categories(id, name, category_type, description),
        images:market_listing_images(id, image_url, display_order),
        tags:market_listing_tags(tag:tags(id, name))
      `)
      .eq('id', listingId)
      .is('deleted_at', null)
      .single();

    if (error || !listing) {
      throw new NotFoundError('Listing');
    }

    if (userId) {
      const { data: saved } = await supabase
        .from('market_listing_saved')
        .select('id')
        .eq('listing_id', listingId)
        .eq('user_id', userId)
        .single();

      listing.user_saved = !!saved;

      if (listing.seller_id === userId) {
        const { count } = await supabase
          .from('market_listing_requests')
          .select('id', { count: 'exact' })
          .eq('listing_id', listingId)
          .eq('status', 'PENDING');

        listing.pending_requests = count || 0;
      }
    }

    return listing;
  }

  async updateListing(listingId: string, userId: string, userRole: string, updateData: any) {
    const supabase = getSupabaseAdmin();

    const { data: listing } = await supabase
      .from('market_listings')
      .select('seller_id')
      .eq('id', listingId)
      .single();

    if (!listing) {
      throw new NotFoundError('Listing');
    }

    if (listing.seller_id !== userId && userRole !== 'ADMIN') {
      throw new ForbiddenError('You can only update your own listings');
    }

    const { data: updatedListing, error } = await supabase
      .from('market_listings')
      .update(updateData)
      .eq('id', listingId)
      .select()
      .single();

    if (error) throw error;

    return this.getListingById(listingId, userId);
  }

  async deleteListing(listingId: string, userId: string, userRole: string) {
    const supabase = getSupabaseAdmin();

    const { data: listing } = await supabase
      .from('market_listings')
      .select('seller_id')
      .eq('id', listingId)
      .single();

    if (!listing) {
      throw new NotFoundError('Listing');
    }

    if (listing.seller_id !== userId && userRole !== 'ADMIN') {
      throw new ForbiddenError('You can only delete your own listings');
    }

    const { error } = await supabase
      .from('market_listings')
      .update({ deleted_at: new Date().toISOString() })
      .eq('id', listingId);

    if (error) throw error;

    return { message: 'Listing deleted successfully' };
  }

  async sendRequest(listingId: string, userId: string, requestData: any) {
    const supabase = getSupabaseAdmin();

    const { data: listing } = await supabase
      .from('market_listings')
      .select('seller_id, status, price')
      .eq('id', listingId)
      .single();

    if (!listing) {
      throw new NotFoundError('Listing');
    }

    if (listing.seller_id === userId) {
      throw new ForbiddenError('You cannot request your own listing');
    }

    if (listing.status !== 'ACTIVE') {
      throw new ConflictError('Listing is not available');
    }

    const { data: existingRequest } = await supabase
      .from('market_listing_requests')
      .select('id, status')
      .eq('listing_id', listingId)
      .eq('buyer_id', userId)
      .in('status', ['PENDING', 'ACCEPTED'])
      .single();

    if (existingRequest) {
      throw new ConflictError('You already have a pending or accepted request for this listing');
    }

    const { data: request, error } = await supabase
      .from('market_listing_requests')
      .insert({
        listing_id: listingId,
        buyer_id: userId,
        message: requestData.message,
        offered_price: requestData.offered_price,
        preferred_date: requestData.preferred_date,
        status: 'PENDING',
      })
      .select()
      .single();

    if (error) throw error;

    return request;
  }

  async saveListing(listingId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { data: existing } = await supabase
      .from('market_listing_saved')
      .select('id')
      .eq('listing_id', listingId)
      .eq('user_id', userId)
      .single();

    if (existing) {
      throw new ConflictError('Listing already saved');
    }

    const { error } = await supabase
      .from('market_listing_saved')
      .insert({ listing_id: listingId, user_id: userId });

    if (error) throw error;

    return { message: 'Listing saved successfully' };
  }

  async unsaveListing(listingId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { error } = await supabase
      .from('market_listing_saved')
      .delete()
      .eq('listing_id', listingId)
      .eq('user_id', userId);

    if (error) throw error;

    return { message: 'Listing unsaved successfully' };
  }

  async getListingRequests(listingId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { data: listing } = await supabase
      .from('market_listings')
      .select('seller_id')
      .eq('id', listingId)
      .single();

    if (!listing) {
      throw new NotFoundError('Listing');
    }

    if (listing.seller_id !== userId) {
      throw new ForbiddenError('Only the seller can view requests');
    }

    const { data: requests, error } = await supabase
      .from('market_listing_requests')
      .select(`*`)
      .eq('listing_id', listingId)
      .order('created_at', { ascending: false });

    if (error) throw error;

    return requests || [];
  }

  async updateRequest(requestId: string, userId: string, updateData: any) {
    const supabase = getSupabaseAdmin();

    const { data: request } = await supabase
      .from('market_listing_requests')
      .select('listing_id, buyer_id, status')
      .eq('id', requestId)
      .single();

    if (!request) {
      throw new NotFoundError('Request');
    }

    const { data: listing } = await supabase
      .from('market_listings')
      .select('seller_id')
      .eq('id', request.listing_id)
      .single();

    if (!listing || listing.seller_id !== userId) {
      throw new ForbiddenError('Only the seller can update requests');
    }

    if (request.status !== 'PENDING') {
      throw new ConflictError('Request has already been processed');
    }

    const { data: updatedRequest, error } = await supabase
      .from('market_listing_requests')
      .update({
        status: updateData.status,
        seller_response: updateData.seller_response,
        responded_at: new Date().toISOString(),
      })
      .eq('id', requestId)
      .select()
      .single();

    if (error) throw error;

    return updatedRequest;
  }

  async markAsSold(listingId: string, userId: string, soldData: any) {
    const supabase = getSupabaseAdmin();

    const { data: listing } = await supabase
      .from('market_listings')
      .select('seller_id, status')
      .eq('id', listingId)
      .single();

    if (!listing) {
      throw new NotFoundError('Listing');
    }

    if (listing.seller_id !== userId) {
      throw new ForbiddenError('Only the seller can mark as sold');
    }

    if (listing.status === 'SOLD') {
      throw new ConflictError('Listing is already marked as sold');
    }

    const { error } = await supabase
      .from('market_listings')
      .update({
        status: 'SOLD',
        sold_at: new Date().toISOString(),
        sold_to_user_id: soldData.sold_to_user_id,
        sold_price: soldData.sold_price,
      })
      .eq('id', listingId);

    if (error) throw error;

    return { message: 'Listing marked as sold successfully' };
  }

  async createReview(userId: string, reviewData: any) {
    const supabase = getSupabaseAdmin();

    const { data: request } = await supabase
      .from('market_listing_requests')
      .select('listing_id, buyer_id, status')
      .eq('id', reviewData.request_id)
      .single();

    if (!request) {
      throw new NotFoundError('Request');
    }

    const { data: listing } = await supabase
      .from('market_listings')
      .select('seller_id')
      .eq('id', request.listing_id)
      .single();

    if (!listing) {
      throw new NotFoundError('Listing');
    }

    const isSeller = listing.seller_id === userId;
    const isBuyer = request.buyer_id === userId;

    if (!isSeller && !isBuyer) {
      throw new ForbiddenError('Only buyer or seller can leave a review');
    }

    const { data: existingReview } = await supabase
      .from('market_listing_reviews')
      .select('id')
      .eq('request_id', reviewData.request_id)
      .eq('reviewer_id', userId)
      .single();

    if (existingReview) {
      throw new ConflictError('You have already reviewed this transaction');
    }

    const { data: review, error } = await supabase
      .from('market_listing_reviews')
      .insert({
        listing_id: request.listing_id,
        request_id: reviewData.request_id,
        reviewer_id: userId,
        reviewee_id: isSeller ? request.buyer_id : listing.seller_id,
        rating: reviewData.rating,
        comment: reviewData.comment,
      })
      .select()
      .single();

    if (error) throw error;

    return review;
  }

  async getCategories() {
    const supabase = getSupabaseAdmin();

    const { data: categories, error } = await supabase
      .from('categories')
      .select('*')
      .eq('category_type', 'MARKETPLACE')
      .order('name');

    if (error) throw error;

    return categories || [];
  }
}
