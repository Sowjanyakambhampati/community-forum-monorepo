import { Request, Response, NextFunction } from 'express';
import { AnalyticsService } from '../services/analytics.service';
import { ApiResponse } from '../utils/response';

const analyticsService = new AnalyticsService();

export class AnalyticsController {
  async getDashboard(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const dashboard = await analyticsService.getDashboard(userId);
      ApiResponse.success(res, dashboard);
    } catch (error) {
      next(error);
    }
  }

  async getTrends(req: Request, res: Response, next: NextFunction) {
    try {
      const trends = await analyticsService.getTrends(req.query);
      ApiResponse.success(res, trends);
    } catch (error) {
      next(error);
    }
  }

  async getUserActivity(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const activity = await analyticsService.getUserActivity(userId, req.query);
      ApiResponse.success(res, activity);
    } catch (error) {
      next(error);
    }
  }

  async getAdminUserAnalytics(req: Request, res: Response, next: NextFunction) {
    try {
      const analytics = await analyticsService.getAdminUserAnalytics(req.query);
      ApiResponse.success(res, analytics);
    } catch (error) {
      next(error);
    }
  }

  async getAdminEngagementMetrics(req: Request, res: Response, next: NextFunction) {
    try {
      const metrics = await analyticsService.getAdminEngagementMetrics(req.query);
      ApiResponse.success(res, metrics);
    } catch (error) {
      next(error);
    }
  }

  async getAdminContentAnalytics(req: Request, res: Response, next: NextFunction) {
    try {
      const analytics = await analyticsService.getAdminContentAnalytics(req.query);
      ApiResponse.success(res, analytics);
    } catch (error) {
      next(error);
    }
  }

  async getAdminModerationStats(req: Request, res: Response, next: NextFunction) {
    try {
      const stats = await analyticsService.getAdminModerationStats(req.query);
      ApiResponse.success(res, stats);
    } catch (error) {
      next(error);
    }
  }
}
