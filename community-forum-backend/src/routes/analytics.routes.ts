import { Router } from 'express';
import { AnalyticsController } from '../controllers/analytics.controller';
import { authenticate, requireRole } from '../middleware/auth';
import { validateQuery } from '../middleware/validator';
import {
  trendsQuerySchema,
  userActivityQuerySchema,
  adminUsersQuerySchema,
  adminEngagementQuerySchema,
  adminContentQuerySchema,
  adminModerationQuerySchema,
} from '../validators/analytics.validator';

const router = Router();
const controller = new AnalyticsController();

router.get(
  '/dashboard',
  authenticate,
  controller.getDashboard
);

router.get(
  '/trends',
  validateQuery(trendsQuerySchema),
  controller.getTrends
);

router.get(
  '/user/activity',
  authenticate,
  validateQuery(userActivityQuerySchema),
  controller.getUserActivity
);

router.get(
  '/admin/users',
  authenticate,
  requireRole(['ADMIN', 'MODERATOR']),
  validateQuery(adminUsersQuerySchema),
  controller.getAdminUserAnalytics
);

router.get(
  '/admin/engagement',
  authenticate,
  requireRole(['ADMIN', 'MODERATOR']),
  validateQuery(adminEngagementQuerySchema),
  controller.getAdminEngagementMetrics
);

router.get(
  '/admin/content',
  authenticate,
  requireRole(['ADMIN', 'MODERATOR']),
  validateQuery(adminContentQuerySchema),
  controller.getAdminContentAnalytics
);

router.get(
  '/admin/moderation',
  authenticate,
  requireRole(['ADMIN', 'MODERATOR']),
  validateQuery(adminModerationQuerySchema),
  controller.getAdminModerationStats
);

export default router;
