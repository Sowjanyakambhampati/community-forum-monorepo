import { z } from 'zod';

export const registerSchema = z.object({
  email: z.string().email('Invalid email address'),
  username: z.string().min(3).max(50).regex(/^[a-zA-Z0-9_]+$/, 'Username can only contain letters, numbers, and underscores'),
  full_name: z.string().min(2).max(255).optional(),
  fullName: z.string().min(2).max(255).optional(),
  password: z.string().min(8).max(100).regex(/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)/, 'Password must contain at least one uppercase letter, one lowercase letter, and one number'),
  phone: z.string().optional(),
  neighborhood_id: z.string().uuid().optional(),
  neighborhoodId: z.string().uuid().optional(),
  street_name: z.string().max(255).optional(),
}).refine(data => data.full_name || data.fullName, {
  message: 'Full name is required',
  path: ['full_name'],
});

export const loginSchema = z.object({
  email: z.string().email('Invalid email address'),
  password: z.string().min(1, 'Password is required'),
});

export const forgotPasswordSchema = z.object({
  email: z.string().email('Invalid email address'),
});

export const resetPasswordSchema = z.object({
  token: z.string().min(1, 'Reset token is required'),
  password: z.string().min(8).max(100).regex(/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)/, 'Password must contain at least one uppercase letter, one lowercase letter, and one number'),
});

export const verifyEmailSchema = z.object({
  token: z.string().min(1, 'Verification token is required'),
});

export const updateProfileSchema = z.object({
  full_name: z.string().min(2).max(255).optional(),
  username: z.string().min(3).max(50).regex(/^[a-zA-Z0-9_]+$/).optional(),
  phone: z.string().optional(),
  bio: z.string().max(500).optional(),
  street_name: z.string().max(255).optional(),
  neighborhood_id: z.string().uuid().optional(),
});

export const updatePrivacySchema = z.object({
  profile_visibility: z.enum(['PUBLIC', 'NEIGHBORS_ONLY', 'PRIVATE']).optional(),
  email_visible: z.boolean().optional(),
  phone_visible: z.boolean().optional(),
  activity_sharing: z.enum(['ALL', 'LIMITED', 'NONE']).optional(),
  show_last_active: z.boolean().optional(),
  location_precision: z.enum(['EXACT', 'APPROXIMATE', 'HIDDEN']).optional(),
  show_neighborhood: z.boolean().optional(),
  show_street: z.boolean().optional(),
});

export const updateNotificationPreferencesSchema = z.object({
  email_enabled: z.boolean().optional(),
  email_frequency: z.enum(['INSTANT', 'DAILY', 'WEEKLY']).optional(),
  push_enabled: z.boolean().optional(),
  sms_enabled: z.boolean().optional(),
  event_reminders: z.boolean().optional(),
  event_reminder_hours: z.number().int().min(1).max(168).optional(),
  registration_confirmations: z.boolean().optional(),
  waitlist_promotions: z.boolean().optional(),
  new_messages: z.boolean().optional(),
  post_replies: z.boolean().optional(),
  mentions: z.boolean().optional(),
  system_alerts: z.boolean().optional(),
  quiet_hours_enabled: z.boolean().optional(),
  quiet_hours_start: z.string().regex(/^\d{2}:\d{2}$/).optional(),
  quiet_hours_end: z.string().regex(/^\d{2}:\d{2}$/).optional(),
});

export const submitVerificationSchema = z.object({
  verification_type: z.enum(['ID_DOCUMENT', 'UTILITY_BILL', 'LEASE_AGREEMENT', 'OTHER']),
  document_url: z.string().url().optional(),
  notes: z.string().max(500).optional(),
});
