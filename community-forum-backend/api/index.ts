import express, { Request, Response } from 'express';
import cors from 'cors';
import rateLimit from 'express-rate-limit';
import { initDatabase } from '../src/config/database';
import { errorHandler, notFoundHandler } from '../src/middleware/errorHandler';
import swaggerDocument from '../src/docs/swagger.json';
import authRoutes from '../src/routes/auth.routes';
import eventsRoutes from '../src/routes/events.routes';
import marketplaceRoutes from '../src/routes/marketplace.routes';
import postsRoutes from '../src/routes/posts.routes';
import neighborhoodsRoutes from '../src/routes/neighborhoods.routes';
import notificationsRoutes from '../src/routes/notifications.routes';
import analyticsRoutes from '../src/routes/analytics.routes';
import adminRoutes from '../src/routes/admin.routes';

// Initialize database
initDatabase();

const app = express();

// CORS
app.use(cors({
  origin: true,
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'PATCH', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
}));

// Body parsing
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 100,
  message: 'Too many requests, please try again later',
  standardHeaders: true,
  legacyHeaders: false,
});
app.use(limiter);

// Health check
app.get('/health', (_req: Request, res: Response) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Swagger JSON endpoint
app.get('/api-docs/swagger.json', (_req: Request, res: Response) => {
  res.json(swaggerDocument);
});

// Swagger UI using CDN (works with Vercel serverless)
app.get('/api-docs', (_req: Request, res: Response) => {
  const html = `
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Community Forum API Docs</title>
  <link rel="stylesheet" type="text/css" href="https://unpkg.com/swagger-ui-dist@5/swagger-ui.css">
</head>
<body>
  <div id="swagger-ui"></div>
  <script src="https://unpkg.com/swagger-ui-dist@5/swagger-ui-bundle.js"></script>
  <script>
    window.onload = function() {
      SwaggerUIBundle({
        url: '/api-docs/swagger.json',
        dom_id: '#swagger-ui',
        presets: [SwaggerUIBundle.presets.apis, SwaggerUIBundle.SwaggerUIStandalonePreset],
        layout: "BaseLayout"
      });
    }
  </script>
</body>
</html>`;
  res.setHeader('Content-Type', 'text/html');
  res.send(html);
});

// API routes
app.use('/api/v1/auth', authRoutes);
app.use('/api/v1/events', eventsRoutes);
app.use('/api/v1/marketplace', marketplaceRoutes);
app.use('/api/v1/posts', postsRoutes);
app.use('/api/v1/neighborhoods', neighborhoodsRoutes);
app.use('/api/v1/notifications', notificationsRoutes);
app.use('/api/v1/analytics', analyticsRoutes);
app.use('/api/v1/admin', adminRoutes);

// Error handling
app.use(notFoundHandler);
app.use(errorHandler);

export default app;
