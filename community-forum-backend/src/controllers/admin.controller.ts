import { Request, Response, NextFunction } from 'express';
import { AdminService } from '../services/admin.service';
import { ApiResponse } from '../utils/response';

const adminService = new AdminService();

export class AdminController {
  async listUsers(req: Request, res: Response, next: NextFunction) {
    try {
      const result = await adminService.listUsers(req.query);
      ApiResponse.successWithPagination(res, result.users, result.pagination);
    } catch (error) {
      next(error);
    }
  }

  async getUserById(req: Request, res: Response, next: NextFunction) {
    try {
      const user = await adminService.getUserById(req.params.id);
      ApiResponse.success(res, user);
    } catch (error) {
      next(error);
    }
  }

  async updateUserRole(req: Request, res: Response, next: NextFunction) {
    try {
      const adminId = req.user!.id;
      const result = await adminService.updateUserRole(adminId, req.params.id, req.body.role);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async updateUserStatus(req: Request, res: Response, next: NextFunction) {
    try {
      const result = await adminService.updateUserStatus(req.params.id, req.body);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async listReportedContent(req: Request, res: Response, next: NextFunction) {
    try {
      const result = await adminService.listReportedContent(req.query);
      ApiResponse.successWithPagination(res, result.reported_content, result.pagination);
    } catch (error) {
      next(error);
    }
  }

  async moderateContent(req: Request, res: Response, next: NextFunction) {
    try {
      const { contentType } = req.params;
      const result = await adminService.moderateContent(req.params.id, contentType, req.body);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async listVerifications(req: Request, res: Response, next: NextFunction) {
    try {
      const result = await adminService.listVerifications(req.query);
      ApiResponse.successWithPagination(res, result.verifications, result.pagination);
    } catch (error) {
      next(error);
    }
  }

  async reviewVerification(req: Request, res: Response, next: NextFunction) {
    try {
      const result = await adminService.reviewVerification(req.params.id, req.body);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async listNeighborhoods(req: Request, res: Response, next: NextFunction) {
    try {
      const result = await adminService.listNeighborhoods(req.query);
      ApiResponse.successWithPagination(res, result.neighborhoods, result.pagination);
    } catch (error) {
      next(error);
    }
  }

  async createNeighborhood(req: Request, res: Response, next: NextFunction) {
    try {
      const neighborhood = await adminService.createNeighborhood(req.body);
      ApiResponse.success(res, neighborhood, 201);
    } catch (error) {
      next(error);
    }
  }

  async updateNeighborhood(req: Request, res: Response, next: NextFunction) {
    try {
      const neighborhood = await adminService.updateNeighborhood(req.params.id, req.body);
      ApiResponse.success(res, neighborhood);
    } catch (error) {
      next(error);
    }
  }

  async deleteNeighborhood(req: Request, res: Response, next: NextFunction) {
    try {
      const result = await adminService.deleteNeighborhood(req.params.id);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }
}
