import express, { Application } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import swaggerUi from 'swagger-ui-express';
import { config } from './config/env';
import { errorHandler, notFoundHandler } from './middleware/errorHandler';
import swaggerDocument from './docs/swagger.json';
import authRoutes from './routes/auth.routes';
import eventsRoutes from './routes/events.routes';
import marketplaceRoutes from './routes/marketplace.routes';
import postsRoutes from './routes/posts.routes';
import neighborhoodsRoutes from './routes/neighborhoods.routes';
import notificationsRoutes from './routes/notifications.routes';
import analyticsRoutes from './routes/analytics.routes';
import adminRoutes from './routes/admin.routes';

const app: Application = express();

// Helmet configuration - relaxed for Swagger UI
app.use(helmet({
  contentSecurityPolicy: false,
  crossOriginEmbedderPolicy: false,
}));

// CORS configuration - allow Swagger UI and frontend
app.use(cors({
  origin: function (origin, callback) {
    // Allow requests with no origin (like mobile apps, curl, Postman)
    if (!origin) return callback(null, true);
    
    // Allow localhost origins for development and Swagger UI
    if (origin.includes('localhost') || origin.includes('127.0.0.1')) {
      return callback(null, true);
    }
    
    // Allow configured frontend URL
    if (origin === config.frontend.url) {
      return callback(null, true);
    }
    
    // Allow the request
    return callback(null, true);
  },
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
}));

app.use(express.json());
app.use(express.urlencoded({ extended: true }));

const limiter = rateLimit({
  windowMs: 1 * 60 * 1000,
  max: 100,
  message: 'Too many requests, please try again later',
});
app.use(limiter);

const authLimiter = rateLimit({
  windowMs: 60 * 60 * 1000,
  max: 5,
  message: 'Too many authentication attempts, please try again later',
  skipSuccessfulRequests: true,
});

app.get('/health', (req, res) => {
  res.json({
    status: 'ok',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
  });
});

// Swagger API Documentation
app.use('/api-docs', swaggerUi.serve, swaggerUi.setup(swaggerDocument, {
  customCss: '.swagger-ui .topbar { display: none }',
  customSiteTitle: 'Community Forum API Docs',
}));

app.use(`/api/${config.apiVersion}/auth`, authLimiter, authRoutes);
app.use(`/api/${config.apiVersion}/events`, eventsRoutes);
app.use(`/api/${config.apiVersion}/marketplace`, marketplaceRoutes);
app.use(`/api/${config.apiVersion}/posts`, postsRoutes);
app.use(`/api/${config.apiVersion}/neighborhoods`, neighborhoodsRoutes);
app.use(`/api/${config.apiVersion}/notifications`, notificationsRoutes);
app.use(`/api/${config.apiVersion}/analytics`, analyticsRoutes);
app.use(`/api/${config.apiVersion}/admin`, adminRoutes);

app.use(notFoundHandler);
app.use(errorHandler);

// Export for Vercel serverless
module.exports = app;
export default app;
