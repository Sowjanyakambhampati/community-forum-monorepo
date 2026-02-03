import { z } from 'zod';

export const listNeighborhoodsQuerySchema = z.object({
  page: z.string().optional().transform(val => parseInt(val || '1', 10)),
  limit: z.string().optional().transform(val => parseInt(val || '20', 10)),
  city: z.string().optional(),
  search: z.string().optional(),
  sort_by: z.enum(['name', 'city', 'member_count', 'created_at']).optional().default('name'),
  sort_order: z.enum(['asc', 'desc']).optional().default('asc'),
});

export const searchNeighborhoodsQuerySchema = z.object({
  q: z.string().min(1),
  limit: z.string().optional().transform(val => parseInt(val || '10', 10)),
});

export const nearbyNeighborhoodsQuerySchema = z.object({
  distance: z.string().optional().transform(val => parseInt(val || '10', 10)), // km
  limit: z.string().optional().transform(val => parseInt(val || '10', 10)),
});
