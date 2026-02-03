import { Request, Response, NextFunction } from 'express';
import { NeighborhoodsService } from '../services/neighborhoods.service';
import { ApiResponse } from '../utils/response';

const neighborhoodsService = new NeighborhoodsService();

export class NeighborhoodsController {
  async getNeighborhoods(req: Request, res: Response, next: NextFunction) {
    try {
      const result = await neighborhoodsService.getNeighborhoods(req.query);
      ApiResponse.successWithPagination(res, result.neighborhoods, result.pagination);
    } catch (error) {
      next(error);
    }
  }

  async getNeighborhoodById(req: Request, res: Response, next: NextFunction) {
    try {
      const neighborhood = await neighborhoodsService.getNeighborhoodById(req.params.id);
      ApiResponse.success(res, neighborhood);
    } catch (error) {
      next(error);
    }
  }

  async searchNeighborhoods(req: Request, res: Response, next: NextFunction) {
    try {
      const { q, limit } = req.query;
      const neighborhoods = await neighborhoodsService.searchNeighborhoods(
        q as string,
        limit ? parseInt(limit as string) : 10
      );
      ApiResponse.success(res, neighborhoods);
    } catch (error) {
      next(error);
    }
  }

  async getNeighborhoodStats(req: Request, res: Response, next: NextFunction) {
    try {
      const stats = await neighborhoodsService.getNeighborhoodStats(req.params.id);
      ApiResponse.success(res, stats);
    } catch (error) {
      next(error);
    }
  }

  async getNearbyNeighborhoods(req: Request, res: Response, next: NextFunction) {
    try {
      const { distance, limit } = req.query;
      const neighborhoods = await neighborhoodsService.getNearbyNeighborhoods(
        req.params.id,
        distance ? parseInt(distance as string) : 10,
        limit ? parseInt(limit as string) : 10
      );
      ApiResponse.success(res, neighborhoods);
    } catch (error) {
      next(error);
    }
  }
}
