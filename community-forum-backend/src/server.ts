import app from './app';
import { config, validateEnv } from './config/env';
import { initDatabase } from './config/database';
import logger from './utils/logger';

validateEnv();

initDatabase();

const PORT = config.port;
const HOST = '127.0.0.1';

app.listen(PORT, HOST, () => {
  logger.info(`Server running on http://${HOST}:${PORT}`);
  logger.info(`Environment: ${config.nodeEnv}`);
  logger.info(`API Version: ${config.apiVersion}`);
  logger.info(`Health check: http://${HOST}:${PORT}/health`);
});

process.on('unhandledRejection', (error: Error) => {
  logger.error('Unhandled Rejection:', error);
  process.exit(1);
});

process.on('uncaughtException', (error: Error) => {
  logger.error('Uncaught Exception:', error);
  process.exit(1);
});
