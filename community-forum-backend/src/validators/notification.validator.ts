import { z } from 'zod';

export const listNotificationsQuerySchema = z.object({
  page: z.string().optional().transform(val => parseInt(val || '1', 10)),
  limit: z.string().optional().transform(val => parseInt(val || '20', 10)),
  type: z.enum([
    'EVENT_REMINDER',
    'EVENT_REGISTRATION_CONFIRMATION',
    'EVENT_WAITLIST_PROMOTION',
    'EVENT_CANCELLED',
    'EVENT_UPDATED',
    'EVENT_COMMENT',
    'MARKETPLACE_REQUEST',
    'MARKETPLACE_OFFER_ACCEPTED',
    'MARKETPLACE_OFFER_REJECTED',
    'MARKETPLACE_MESSAGE',
    'POST_COMMENT',
    'POST_REPLY',
    'POST_MENTION',
    'POST_RESOLVED',
    'REVIEW_RECEIVED',
    'VERIFICATION_APPROVED',
    'VERIFICATION_REJECTED',
    'SYSTEM_ALERT',
    'ADMIN_MESSAGE'
  ]).optional(),
  is_read: z.string().optional().transform(val => val === 'true'),
});

export const subscribePushSchema = z.object({
  subscription: z.object({
    endpoint: z.string().url(),
    expirationTime: z.number().nullable().optional(),
    keys: z.object({
      p256dh: z.string(),
      auth: z.string(),
    }),
  }),
  device_type: z.enum(['WEB', 'IOS', 'ANDROID']).optional().default('WEB'),
});
