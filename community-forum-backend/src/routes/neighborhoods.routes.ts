import { Router } from 'express';
import { NeighborhoodsController } from '../controllers/neighborhoods.controller';
import { validateQuery } from '../middleware/validator';
import {
  listNeighborhoodsQuerySchema,
  searchNeighborhoodsQuerySchema,
  nearbyNeighborhoodsQuerySchema,
} from '../validators/neighborhood.validator';

const router = Router();
const controller = new NeighborhoodsController();

router.get(
  '/',
  validateQuery(listNeighborhoodsQuerySchema),
  controller.getNeighborhoods
);

router.get(
  '/search',
  validateQuery(searchNeighborhoodsQuerySchema),
  controller.searchNeighborhoods
);

router.get('/:id', controller.getNeighborhoodById);

router.get('/:id/stats', controller.getNeighborhoodStats);

router.get(
  '/:id/nearby',
  validateQuery(nearbyNeighborhoodsQuerySchema),
  controller.getNearbyNeighborhoods
);

export default router;
