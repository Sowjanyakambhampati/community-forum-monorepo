import { Response } from 'express';

export class ApiResponse {
  static success(res: Response, data: any, statusCode = 200) {
    return res.status(statusCode).json({
      success: true,
      data,
      meta: {
        timestamp: new Date().toISOString(),
      },
    });
  }

  static successWithPagination(
    res: Response,
    data: any[],
    pagination: {
      page: number;
      limit: number;
      total: number;
    }
  ) {
    return res.status(200).json({
      success: true,
      data,
      pagination: {
        page: pagination.page,
        limit: pagination.limit,
        total: pagination.total,
        total_pages: Math.ceil(pagination.total / pagination.limit),
        has_next: pagination.page * pagination.limit < pagination.total,
        has_prev: pagination.page > 1,
      },
      meta: {
        timestamp: new Date().toISOString(),
      },
    });
  }

  static error(
    res: Response,
    statusCode: number,
    code: string,
    message: string,
    details?: any
  ) {
    return res.status(statusCode).json({
      success: false,
      error: {
        code,
        message,
        details,
        timestamp: new Date().toISOString(),
      },
    });
  }
}
