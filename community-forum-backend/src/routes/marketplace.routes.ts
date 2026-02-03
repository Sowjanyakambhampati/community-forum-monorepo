import { Router } from 'express';
import { MarketplaceController } from '../controllers/marketplace.controller';
import { authenticate, optionalAuth } from '../middleware/auth';
import { validate, validateQuery } from '../middleware/validator';
import {
  createListingSchema,
  updateListingSchema,
  sendRequestSchema,
  updateRequestSchema,
  markAsSoldSchema,
  reviewSchema,
  listMarketplaceQuerySchema,
} from '../validators/marketplace.validator';

const router = Router();
const controller = new MarketplaceController();

router.get('/categories', controller.getCategories);

router.get(
  '/',
  optionalAuth,
  validateQuery(listMarketplaceQuerySchema),
  controller.getListings
);

router.get('/:id', optionalAuth, controller.getListingById);

router.post(
  '/',
  authenticate,
  validate(createListingSchema),
  controller.createListing
);

router.put(
  '/:id',
  authenticate,
  validate(updateListingSchema),
  controller.updateListing
);

router.delete('/:id', authenticate, controller.deleteListing);

router.post(
  '/:id/request',
  authenticate,
  validate(sendRequestSchema),
  controller.sendRequest
);

router.post('/:id/save', authenticate, controller.saveListing);

router.delete('/:id/save', authenticate, controller.unsaveListing);

router.get('/:id/requests', authenticate, controller.getListingRequests);

router.put(
  '/requests/:requestId',
  authenticate,
  validate(updateRequestSchema),
  controller.updateRequest
);

router.post(
  '/:id/complete',
  authenticate,
  validate(markAsSoldSchema),
  controller.markAsSold
);

router.post(
  '/review',
  authenticate,
  validate(reviewSchema),
  controller.createReview
);

export default router;
