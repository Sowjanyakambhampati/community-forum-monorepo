import { z } from 'zod';

export const createPostSchema = z.object({
  title: z.string().min(3).max(255),
  content: z.string().min(10).max(10000),
  category: z.enum(['SERVICE', 'ISSUE', 'QUESTION', 'ANNOUNCEMENT']),
  neighborhood_id: z.string().uuid(),
  location_name: z.string().max(255).optional(),
  location_latitude: z.number().min(-90).max(90).optional(),
  location_longitude: z.number().min(-180).max(180).optional(),
  tags: z.array(z.string()).max(10).optional(),
  images: z.array(z.string().url()).max(5).optional(),
  attachments: z.array(z.object({
    url: z.string().url(),
    name: z.string(),
    size: z.number(),
    type: z.string(),
  })).max(5).optional(),
});

export const updatePostSchema = createPostSchema.partial();

export const createCommentSchema = z.object({
  content: z.string().min(1).max(2000),
  parent_comment_id: z.string().uuid().optional(),
});

export const reactToPostSchema = z.object({
  reaction_type: z.enum(['LIKE', 'HELPFUL', 'THANKS', 'LOVE', 'CELEBRATE']),
});

export const reactToCommentSchema = z.object({
  reaction_type: z.enum(['LIKE', 'HELPFUL', 'THANKS', 'LOVE', 'CELEBRATE']),
});

export const listPostsQuerySchema = z.object({
  page: z.string().optional().transform(val => parseInt(val || '1', 10)),
  limit: z.string().optional().transform(val => parseInt(val || '20', 10)),
  category: z.enum(['SERVICE', 'ISSUE', 'QUESTION', 'ANNOUNCEMENT']).optional(),
  neighborhood_id: z.string().uuid().optional(),
  search: z.string().optional(),
  sort_by: z.enum(['created_at', 'updated_at', 'reaction_count', 'comment_count']).optional().default('created_at'),
  sort_order: z.enum(['asc', 'desc']).optional().default('desc'),
  has_solution: z.string().optional().transform(val => val === 'true'),
});
