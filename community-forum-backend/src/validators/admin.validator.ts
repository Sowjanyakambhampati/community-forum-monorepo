import { z } from 'zod';

export const listUsersQuerySchema = z.object({
  page: z.string().optional().transform(val => parseInt(val || '1', 10)),
  limit: z.string().optional().transform(val => parseInt(val || '20', 10)),
  role: z.enum(['USER', 'MODERATOR', 'ADMIN']).optional(),
  status: z.enum(['ACTIVE', 'SUSPENDED', 'BANNED']).optional(),
  is_verified: z.string().optional().transform(val => val === 'true'),
  search: z.string().optional(),
  sort_by: z.enum(['created_at', 'last_login_at', 'full_name']).optional().default('created_at'),
  sort_order: z.enum(['asc', 'desc']).optional().default('desc'),
});

export const updateUserRoleSchema = z.object({
  role: z.enum(['USER', 'MODERATOR', 'ADMIN']),
});

export const updateUserStatusSchema = z.object({
  status: z.enum(['ACTIVE', 'SUSPENDED', 'BANNED']),
  reason: z.string().min(10).max(500).optional(),
});

export const listReportedContentQuerySchema = z.object({
  page: z.string().optional().transform(val => parseInt(val || '1', 10)),
  limit: z.string().optional().transform(val => parseInt(val || '20', 10)),
  content_type: z.enum(['post', 'comment', 'listing', 'user']).optional(),
  status: z.enum(['pending', 'reviewed', 'actioned']).optional().default('pending'),
});

export const moderateContentSchema = z.object({
  action: z.enum(['approve', 'remove', 'warn']),
  reason: z.string().min(10).max(500).optional(),
  notes: z.string().max(1000).optional(),
});

export const listVerificationsQuerySchema = z.object({
  page: z.string().optional().transform(val => parseInt(val || '1', 10)),
  limit: z.string().optional().transform(val => parseInt(val || '20', 10)),
  status: z.enum(['PENDING', 'APPROVED', 'REJECTED']).optional().default('PENDING'),
});

export const reviewVerificationSchema = z.object({
  status: z.enum(['APPROVED', 'REJECTED']),
  notes: z.string().max(500).optional(),
});

export const createNeighborhoodSchema = z.object({
  name: z.string().min(2).max(255),
  city: z.string().min(2).max(100),
  district: z.string().max(100).optional(),
  postal_code: z.string().max(20).optional(),
  description: z.string().max(2000).optional(),
  short_description: z.string().max(500).optional(),
  boundary_coordinates: z.any().optional(),
  center_latitude: z.number().min(-90).max(90).optional(),
  center_longitude: z.number().min(-180).max(180).optional(),
  cover_image_url: z.string().url().optional(),
  thumbnail_url: z.string().url().optional(),
  requires_approval: z.boolean().optional().default(false),
});

export const updateNeighborhoodSchema = createNeighborhoodSchema.partial();
