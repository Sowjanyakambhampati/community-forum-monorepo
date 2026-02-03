import { Router } from 'express';
import { PostsController } from '../controllers/posts.controller';
import { authenticate, optionalAuth, requireRole } from '../middleware/auth';
import { validate, validateQuery } from '../middleware/validator';
import {
  createPostSchema,
  updatePostSchema,
  createCommentSchema,
  reactToPostSchema,
  reactToCommentSchema,
  listPostsQuerySchema,
} from '../validators/post.validator';

const router = Router();
const controller = new PostsController();

router.get(
  '/',
  optionalAuth,
  validateQuery(listPostsQuerySchema),
  controller.getPosts
);

router.get('/:id', optionalAuth, controller.getPostById);

router.post(
  '/',
  authenticate,
  validate(createPostSchema),
  controller.createPost
);

router.put(
  '/:id',
  authenticate,
  validate(updatePostSchema),
  controller.updatePost
);

router.delete('/:id', authenticate, controller.deletePost);

router.get('/:id/comments', optionalAuth, controller.getComments);

router.post(
  '/:id/comments',
  authenticate,
  validate(createCommentSchema),
  controller.addComment
);

router.post(
  '/:id/react',
  authenticate,
  validate(reactToPostSchema),
  controller.reactToPost
);

router.post(
  '/comments/:commentId/react',
  authenticate,
  validate(reactToCommentSchema),
  controller.reactToComment
);

router.post('/:id/follow', authenticate, controller.followPost);

router.delete('/:id/follow', authenticate, controller.unfollowPost);

router.post(
  '/comments/:commentId/solution',
  authenticate,
  controller.markSolution
);

router.post(
  '/:id/pin',
  authenticate,
  requireRole(['ADMIN', 'MODERATOR']),
  controller.pinPost
);

export default router;
