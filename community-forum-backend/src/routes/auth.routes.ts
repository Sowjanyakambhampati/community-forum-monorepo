import { Router } from 'express';
import { AuthController } from '../controllers/auth.controller';
import { authenticate } from '../middleware/auth';
import { validate } from '../middleware/validator';
import {
  registerSchema,
  loginSchema,
  forgotPasswordSchema,
  resetPasswordSchema,
  verifyEmailSchema,
  updateProfileSchema,
  updatePrivacySchema,
  updateNotificationPreferencesSchema,
  submitVerificationSchema,
} from '../validators/auth.validator';

const router = Router();
const controller = new AuthController();

router.post('/register', validate(registerSchema), controller.register);
router.post('/login', validate(loginSchema), controller.login);
router.post('/forgot-password', validate(forgotPasswordSchema), controller.forgotPassword);
router.post('/reset-password', validate(resetPasswordSchema), controller.resetPassword);
router.post('/verify-email', validate(verifyEmailSchema), controller.verifyEmail);

router.get('/me', authenticate, controller.getCurrentUser);
router.post('/logout', authenticate, controller.logout);

router.put('/profile', authenticate, validate(updateProfileSchema), controller.updateProfile);
router.put('/privacy', authenticate, validate(updatePrivacySchema), controller.updatePrivacySettings);
router.put('/notifications', authenticate, validate(updateNotificationPreferencesSchema), controller.updateNotificationPreferences);
router.post('/avatar', authenticate, controller.updateAvatar);
router.post('/verification', authenticate, validate(submitVerificationSchema), controller.submitVerification);

export default router;
