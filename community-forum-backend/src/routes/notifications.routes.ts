import { Router } from 'express';
import { NotificationsController } from '../controllers/notifications.controller';
import { authenticate } from '../middleware/auth';
import { validate, validateQuery } from '../middleware/validator';
import {
  listNotificationsQuerySchema,
  subscribePushSchema,
} from '../validators/notification.validator';

const router = Router();
const controller = new NotificationsController();

router.get(
  '/unread/count',
  authenticate,
  controller.getUnreadCount
);

router.get(
  '/',
  authenticate,
  validateQuery(listNotificationsQuerySchema),
  controller.getNotifications
);

router.put(
  '/read-all',
  authenticate,
  controller.markAllAsRead
);

router.put(
  '/:id/read',
  authenticate,
  controller.markAsRead
);

router.delete(
  '/clear',
  authenticate,
  controller.clearAllNotifications
);

router.delete(
  '/:id',
  authenticate,
  controller.deleteNotification
);

router.post(
  '/subscribe',
  authenticate,
  validate(subscribePushSchema),
  controller.subscribeToPush
);

router.delete(
  '/unsubscribe',
  authenticate,
  controller.unsubscribeFromPush
);

export default router;
