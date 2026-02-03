import { Router } from 'express';
import { EventsController } from '../controllers/events.controller';
import { authenticate, optionalAuth } from '../middleware/auth';
import { validate, validateQuery } from '../middleware/validator';
import {
  createEventSchema,
  updateEventSchema,
  registerEventSchema,
  commentEventSchema,
  listEventsQuerySchema,
} from '../validators/event.validator';

const router = Router();
const controller = new EventsController();

router.get('/categories', controller.getCategories);

router.get(
  '/',
  optionalAuth,
  validateQuery(listEventsQuerySchema),
  controller.getEvents
);

router.get('/my-registrations', authenticate, controller.getMyRegistrations);

router.get('/:id', optionalAuth, controller.getEventById);

router.post(
  '/',
  authenticate,
  validate(createEventSchema),
  controller.createEvent
);

router.put(
  '/:id',
  authenticate,
  validate(updateEventSchema),
  controller.updateEvent
);

router.delete('/:id', authenticate, controller.deleteEvent);

router.post(
  '/:id/register',
  authenticate,
  validate(registerEventSchema),
  controller.registerForEvent
);

router.delete('/:id/register', authenticate, controller.cancelRegistration);

router.post('/:id/save', authenticate, controller.saveEvent);

router.delete('/:id/save', authenticate, controller.unsaveEvent);

router.get('/:id/comments', controller.getEventComments);

router.post(
  '/:id/comments',
  authenticate,
  validate(commentEventSchema),
  controller.addComment
);

export default router;
