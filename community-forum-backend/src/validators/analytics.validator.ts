import { z } from 'zod';

export const trendsQuerySchema = z.object({
  period: z.enum(['day', 'week', 'month', 'year']).optional().default('week'),
  metric: z.enum(['users', 'posts', 'events', 'listings', 'all']).optional().default('all'),
});

export const userActivityQuerySchema = z.object({
  period: z.enum(['day', 'week', 'month', 'year']).optional().default('month'),
});

export const adminUsersQuerySchema = z.object({
  period: z.enum(['day', 'week', 'month', 'year']).optional().default('month'),
  neighborhood_id: z.string().uuid().optional(),
});

export const adminEngagementQuerySchema = z.object({
  period: z.enum(['day', 'week', 'month', 'year']).optional().default('month'),
  content_type: z.enum(['posts', 'events', 'listings', 'all']).optional().default('all'),
});

export const adminContentQuerySchema = z.object({
  period: z.enum(['day', 'week', 'month', 'year']).optional().default('month'),
  content_type: z.enum(['posts', 'events', 'listings', 'comments', 'all']).optional().default('all'),
});

export const adminModerationQuerySchema = z.object({
  period: z.enum(['day', 'week', 'month', 'year']).optional().default('month'),
});
