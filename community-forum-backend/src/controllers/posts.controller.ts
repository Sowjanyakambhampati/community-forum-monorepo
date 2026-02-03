import { Request, Response, NextFunction } from 'express';
import { PostsService } from '../services/posts.service';
import { ApiResponse } from '../utils/response';

const postsService = new PostsService();

export class PostsController {
  async createPost(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const post = await postsService.createPost(userId, req.body);
      ApiResponse.success(res, post, 201);
    } catch (error) {
      next(error);
    }
  }

  async getPosts(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user?.id;
      const result = await postsService.getPosts(req.query, userId);
      ApiResponse.successWithPagination(res, result.posts, result.pagination);
    } catch (error) {
      next(error);
    }
  }

  async getPostById(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user?.id;
      const post = await postsService.getPostById(req.params.id, userId);
      ApiResponse.success(res, post);
    } catch (error) {
      next(error);
    }
  }

  async updatePost(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const userRole = req.user!.role;
      const post = await postsService.updatePost(req.params.id, userId, userRole, req.body);
      ApiResponse.success(res, post);
    } catch (error) {
      next(error);
    }
  }

  async deletePost(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const userRole = req.user!.role;
      const result = await postsService.deletePost(req.params.id, userId, userRole);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async getComments(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user?.id;
      const comments = await postsService.getComments(req.params.id, userId);
      ApiResponse.success(res, comments);
    } catch (error) {
      next(error);
    }
  }

  async addComment(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const comment = await postsService.addComment(req.params.id, userId, req.body);
      ApiResponse.success(res, comment, 201);
    } catch (error) {
      next(error);
    }
  }

  async reactToPost(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await postsService.reactToPost(
        req.params.id,
        userId,
        req.body.reaction_type
      );
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async reactToComment(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await postsService.reactToComment(
        req.params.commentId,
        userId,
        req.body.reaction_type
      );
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async followPost(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await postsService.followPost(req.params.id, userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async unfollowPost(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await postsService.unfollowPost(req.params.id, userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async markSolution(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await postsService.markSolution(req.params.commentId, userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async pinPost(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await postsService.pinPost(req.params.id, userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }
}
