import { z } from 'zod';

export const createEventSchema = z.object({
  title: z.string().min(3).max(100),
  description: z.string().min(10).max(2000),
  category_id: z.string().uuid(),
  neighborhood_id: z.string().uuid().optional(),
  start_date: z.string().datetime(),
  end_date: z.string().datetime().optional(),
  location_name: z.string().min(1).max(255),
  location_address: z.string().max(500).optional(),
  location_coordinates: z.object({
    lat: z.number().min(-90).max(90),
    lng: z.number().min(-180).max(180),
  }).optional(),
  capacity: z.number().int().positive().optional(),
  price: z.number().min(0).default(0),
  is_free: z.boolean().default(true),
  allow_guests: z.boolean().default(false),
  max_guests_per_registration: z.number().int().min(0).max(10).default(0),
  requires_approval: z.boolean().default(false),
  tags: z.array(z.string()).max(10).optional(),
});

export const updateEventSchema = createEventSchema.partial();

export const registerEventSchema = z.object({
  number_of_guests: z.number().int().min(0).default(0),
  dietary_requirements: z.string().max(500).optional(),
  special_needs: z.string().max(500).optional(),
});

export const commentEventSchema = z.object({
  content: z.string().min(1).max(1000),
  parent_comment_id: z.string().uuid().optional(),
});

export const listEventsQuerySchema = z.object({
  page: z.string().optional().transform(val => parseInt(val || '1', 10)),
  limit: z.string().optional().transform(val => parseInt(val || '20', 10)),
  category_id: z.string().uuid().optional(),
  neighborhood_id: z.string().uuid().optional(),
  status: z.enum(['DRAFT', 'PUBLISHED', 'CANCELLED']).optional(),
  is_free: z.string().optional().transform(val => val === 'true'),
  search: z.string().optional(),
  sort_by: z.enum(['start_date', 'created_at', 'title']).optional().default('start_date'),
  sort_order: z.enum(['asc', 'desc']).optional().default('asc'),
});
