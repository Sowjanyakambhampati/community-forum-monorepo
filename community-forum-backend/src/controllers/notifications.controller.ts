import { Request, Response, NextFunction } from 'express';
import { NotificationsService } from '../services/notifications.service';
import { ApiResponse } from '../utils/response';

const notificationsService = new NotificationsService();

export class NotificationsController {
  async getNotifications(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await notificationsService.getNotifications(userId, req.query);
      ApiResponse.successWithPagination(res, result.notifications, result.pagination);
    } catch (error) {
      next(error);
    }
  }

  async getUnreadCount(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await notificationsService.getUnreadCount(userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async markAsRead(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await notificationsService.markAsRead(userId, req.params.id);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async markAllAsRead(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await notificationsService.markAllAsRead(userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async deleteNotification(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await notificationsService.deleteNotification(userId, req.params.id);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async clearAllNotifications(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await notificationsService.clearAllNotifications(userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async subscribeToPush(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await notificationsService.subscribeToPush(userId, req.body);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async unsubscribeFromPush(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const endpoint = req.body.endpoint;
      const result = await notificationsService.unsubscribeFromPush(userId, endpoint);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }
}
