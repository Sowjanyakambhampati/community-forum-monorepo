import { z } from 'zod';

export const createListingSchema = z.object({
  title: z.string().min(3).max(255),
  description: z.string().min(10).max(2000),
  category_id: z.string().uuid(),
  condition: z.enum(['NEW', 'LIKE_NEW', 'GOOD', 'FAIR', 'POOR']),
  price: z.number().min(0).max(999999).optional(),
  is_negotiable: z.boolean().default(true),
  is_free: z.boolean().default(false),
  currency: z.string().length(3).default('EUR').optional(),
  location_description: z.string().min(1).max(255).optional(),
  location_latitude: z.number().min(-90).max(90).optional(),
  location_longitude: z.number().min(-180).max(180).optional(),
  neighborhood_id: z.string().uuid().optional(),
  allow_messages: z.boolean().default(true).optional(),
  expires_at: z.string().datetime().optional(),
  tags: z.array(z.string()).max(10).optional(),
  images: z.array(z.string().url()).max(10).optional(),
});

export const updateListingSchema = createListingSchema.partial();

export const sendRequestSchema = z.object({
  message: z.string().min(1).max(500),
  offered_price: z.number().min(0).optional(),
  preferred_date: z.string().datetime().optional(),
});

export const updateRequestSchema = z.object({
  status: z.enum(['ACCEPTED', 'REJECTED']),
  seller_response: z.string().max(500).optional(),
});

export const markAsSoldSchema = z.object({
  sold_to_user_id: z.string().uuid().optional(),
  sold_price: z.number().min(0).optional(),
});

export const reviewSchema = z.object({
  request_id: z.string().uuid(),
  rating: z.number().int().min(1).max(5),
  comment: z.string().min(1).max(500).optional(),
});

export const listMarketplaceQuerySchema = z.object({
  page: z.string().optional().transform(val => parseInt(val || '1', 10)),
  limit: z.string().optional().transform(val => parseInt(val || '20', 10)),
  category_id: z.string().uuid().optional(),
  condition: z.enum(['NEW', 'LIKE_NEW', 'GOOD', 'FAIR', 'POOR']).optional(),
  is_free: z.string().optional().transform(val => val === 'true'),
  min_price: z.string().optional().transform(val => parseFloat(val || '0')),
  max_price: z.string().optional().transform(val => val ? parseFloat(val) : undefined),
  search: z.string().optional(),
  sort_by: z.enum(['created_at', 'price', 'title']).optional().default('created_at'),
  sort_order: z.enum(['asc', 'desc']).optional().default('desc'),
});
