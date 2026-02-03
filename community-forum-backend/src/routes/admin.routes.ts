import { Router } from 'express';
import { AdminController } from '../controllers/admin.controller';
import { authenticate, requireRole } from '../middleware/auth';
import { validate, validateQuery } from '../middleware/validator';
import {
  listUsersQuerySchema,
  updateUserRoleSchema,
  updateUserStatusSchema,
  listReportedContentQuerySchema,
  moderateContentSchema,
  listVerificationsQuerySchema,
  reviewVerificationSchema,
  createNeighborhoodSchema,
  updateNeighborhoodSchema,
} from '../validators/admin.validator';

const router = Router();
const controller = new AdminController();

router.use(authenticate);
router.use(requireRole(['ADMIN', 'MODERATOR']));

router.get(
  '/users',
  validateQuery(listUsersQuerySchema),
  controller.listUsers
);

router.get('/users/:id', controller.getUserById);

router.put(
  '/users/:id/role',
  validate(updateUserRoleSchema),
  controller.updateUserRole
);

router.put(
  '/users/:id/status',
  validate(updateUserStatusSchema),
  controller.updateUserStatus
);

router.get(
  '/content/reported',
  validateQuery(listReportedContentQuerySchema),
  controller.listReportedContent
);

router.put(
  '/content/:contentType/:id/moderate',
  validate(moderateContentSchema),
  controller.moderateContent
);

router.get(
  '/verifications',
  validateQuery(listVerificationsQuerySchema),
  controller.listVerifications
);

router.put(
  '/verifications/:id',
  validate(reviewVerificationSchema),
  controller.reviewVerification
);

router.get('/neighborhoods', controller.listNeighborhoods);

router.post(
  '/neighborhoods',
  validate(createNeighborhoodSchema),
  controller.createNeighborhood
);

router.put(
  '/neighborhoods/:id',
  validate(updateNeighborhoodSchema),
  controller.updateNeighborhood
);

router.delete('/neighborhoods/:id', controller.deleteNeighborhood);

export default router;
