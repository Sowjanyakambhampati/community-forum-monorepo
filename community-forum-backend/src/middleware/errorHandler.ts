import { Request, Response, NextFunction } from 'express';
import { AppError } from '../utils/errors';
import { ApiResponse } from '../utils/response';
import logger from '../utils/logger';

export const errorHandler = (
  err: Error | AppError,
  req: Request,
  res: Response,
  next: NextFunction
) => {
  logger.error('Error:', {
    message: err.message,
    stack: err.stack,
    path: req.path,
    method: req.method,
  });

  if (err instanceof AppError) {
    return ApiResponse.error(
      res,
      err.statusCode,
      err.code,
      err.message,
      err.details
    );
  }

  return ApiResponse.error(
    res,
    500,
    'INTERNAL_SERVER_ERROR',
    'An unexpected error occurred'
  );
};

export const notFoundHandler = (
  req: Request,
  res: Response,
  next: NextFunction
) => {
  return ApiResponse.error(
    res,
    404,
    'NOT_FOUND',
    `Route ${req.method} ${req.path} not found`
  );
};
