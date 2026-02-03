import swaggerJsdoc from 'swagger-jsdoc';
import { config } from './env';

const options: swaggerJsdoc.Options = {
  definition: {
    openapi: '3.0.0',
    info: {
      title: 'Community Forum API',
      version: '1.0.0',
      description: 'A comprehensive community platform API for neighborhood engagement, events, marketplace, and social interactions.',
      contact: {
        name: 'API Support',
        email: 'support@communityforum.com',
      },
    },
    servers: [
      {
        url: `http://127.0.0.1:${config.port}/api/${config.apiVersion}`,
        description: 'Development server',
      },
    ],
    components: {
      securitySchemes: {
        bearerAuth: {
          type: 'http',
          scheme: 'bearer',
          bearerFormat: 'JWT',
          description: 'Enter your JWT token',
        },
      },
      schemas: {
        Error: {
          type: 'object',
          properties: {
            success: { type: 'boolean', example: false },
            error: {
              type: 'object',
              properties: {
                code: { type: 'string', example: 'VALIDATION_ERROR' },
                message: { type: 'string', example: 'Validation failed' },
                timestamp: { type: 'string', format: 'date-time' },
              },
            },
          },
        },
        Pagination: {
          type: 'object',
          properties: {
            page: { type: 'integer', example: 1 },
            limit: { type: 'integer', example: 20 },
            total: { type: 'integer', example: 100 },
            total_pages: { type: 'integer', example: 5 },
            has_next: { type: 'boolean', example: true },
            has_prev: { type: 'boolean', example: false },
          },
        },
      },
    },
    tags: [
      { name: 'Authentication', description: 'User authentication and account management' },
      { name: 'Events', description: 'Event creation, management, and registration' },
      { name: 'Marketplace', description: 'Buy, sell, and trade items in your community' },
      { name: 'Posts', description: 'Community posts, discussions, and questions' },
      { name: 'Neighborhoods', description: 'Browse and explore neighborhoods' },
      { name: 'Notifications', description: 'User notifications and push subscriptions' },
      { name: 'Analytics', description: 'Platform and user analytics' },
      { name: 'Admin', description: 'Administrative functions (requires admin/moderator role)' },
    ],
  },
  apis: ['./src/routes/*.ts'],
};

export const swaggerSpec = swaggerJsdoc(options);
