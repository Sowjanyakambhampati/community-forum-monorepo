import { Request, Response, NextFunction } from 'express';
import { MarketplaceService } from '../services/marketplace.service';
import { ApiResponse } from '../utils/response';

const marketplaceService = new MarketplaceService();

export class MarketplaceController {
  async createListing(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const listing = await marketplaceService.createListing(userId, req.body);
      ApiResponse.success(res, listing, 201);
    } catch (error) {
      next(error);
    }
  }

  async getListings(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user?.id;
      const result = await marketplaceService.getListings(req.query, userId);
      ApiResponse.successWithPagination(res, result.listings, result.pagination);
    } catch (error) {
      next(error);
    }
  }

  async getListingById(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user?.id;
      const listing = await marketplaceService.getListingById(req.params.id, userId);
      ApiResponse.success(res, listing);
    } catch (error) {
      next(error);
    }
  }

  async updateListing(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const userRole = req.user!.role;
      const listing = await marketplaceService.updateListing(
        req.params.id,
        userId,
        userRole,
        req.body
      );
      ApiResponse.success(res, listing);
    } catch (error) {
      next(error);
    }
  }

  async deleteListing(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const userRole = req.user!.role;
      const result = await marketplaceService.deleteListing(req.params.id, userId, userRole);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async sendRequest(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const request = await marketplaceService.sendRequest(req.params.id, userId, req.body);
      ApiResponse.success(res, request, 201);
    } catch (error) {
      next(error);
    }
  }

  async saveListing(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await marketplaceService.saveListing(req.params.id, userId);
      ApiResponse.success(res, result, 201);
    } catch (error) {
      next(error);
    }
  }

  async unsaveListing(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await marketplaceService.unsaveListing(req.params.id, userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async getListingRequests(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const requests = await marketplaceService.getListingRequests(req.params.id, userId);
      ApiResponse.success(res, requests);
    } catch (error) {
      next(error);
    }
  }

  async updateRequest(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const request = await marketplaceService.updateRequest(
        req.params.requestId,
        userId,
        req.body
      );
      ApiResponse.success(res, request);
    } catch (error) {
      next(error);
    }
  }

  async markAsSold(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await marketplaceService.markAsSold(req.params.id, userId, req.body);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async createReview(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const review = await marketplaceService.createReview(userId, req.body);
      ApiResponse.success(res, review, 201);
    } catch (error) {
      next(error);
    }
  }

  async getCategories(req: Request, res: Response, next: NextFunction) {
    try {
      const categories = await marketplaceService.getCategories();
      ApiResponse.success(res, categories);
    } catch (error) {
      next(error);
    }
  }
}
