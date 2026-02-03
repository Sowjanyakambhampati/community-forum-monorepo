import { Request, Response, NextFunction } from 'express';
import { EventsService } from '../services/events.service';
import { ApiResponse } from '../utils/response';

const eventsService = new EventsService();

export class EventsController {
  async createEvent(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const event = await eventsService.createEvent(userId, req.body);
      ApiResponse.success(res, event, 201);
    } catch (error) {
      next(error);
    }
  }

  async getEvents(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user?.id;
      const result = await eventsService.getEvents(req.query, userId);
      ApiResponse.successWithPagination(res, result.events, result.pagination);
    } catch (error) {
      next(error);
    }
  }

  async getEventById(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user?.id;
      const event = await eventsService.getEventById(req.params.id, userId);
      ApiResponse.success(res, event);
    } catch (error) {
      next(error);
    }
  }

  async updateEvent(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const userRole = req.user!.role;
      const event = await eventsService.updateEvent(
        req.params.id,
        userId,
        userRole,
        req.body
      );
      ApiResponse.success(res, event);
    } catch (error) {
      next(error);
    }
  }

  async deleteEvent(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const userRole = req.user!.role;
      const result = await eventsService.deleteEvent(req.params.id, userId, userRole);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async registerForEvent(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const registration = await eventsService.registerForEvent(
        req.params.id,
        userId,
        req.body
      );
      ApiResponse.success(res, registration, 201);
    } catch (error) {
      next(error);
    }
  }

  async cancelRegistration(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await eventsService.cancelRegistration(req.params.id, userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async saveEvent(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await eventsService.saveEvent(req.params.id, userId);
      ApiResponse.success(res, result, 201);
    } catch (error) {
      next(error);
    }
  }

  async unsaveEvent(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await eventsService.unsaveEvent(req.params.id, userId);
      ApiResponse.success(res, result);
    } catch (error) {
      next(error);
    }
  }

  async getEventComments(req: Request, res: Response, next: NextFunction) {
    try {
      const comments = await eventsService.getEventComments(req.params.id);
      ApiResponse.success(res, comments);
    } catch (error) {
      next(error);
    }
  }

  async addComment(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const comment = await eventsService.addComment(req.params.id, userId, req.body);
      ApiResponse.success(res, comment, 201);
    } catch (error) {
      next(error);
    }
  }

  async getMyRegistrations(req: Request, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const registrations = await eventsService.getMyRegistrations(userId);
      ApiResponse.success(res, registrations);
    } catch (error) {
      next(error);
    }
  }

  async getCategories(req: Request, res: Response, next: NextFunction) {
    try {
      const categories = await eventsService.getCategories();
      ApiResponse.success(res, categories);
    } catch (error) {
      next(error);
    }
  }
}
