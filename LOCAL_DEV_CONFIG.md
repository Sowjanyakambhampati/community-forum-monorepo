# Local Development Configuration

## ✅ Configuration Verified - Ready to Run!

### Port Configuration

| Application | Port | URL |
|------------|------|-----|
| **Frontend** (Next.js) | 3002 | http://localhost:3002 |
| **Backend** (Express API) | 3001 | http://localhost:3001 |

**Status**: ✅ No port conflicts (port 3000 is used by another user on this machine)

### Frontend Configuration (`community-forum-frontend/.env.local`)

```env
# API URL - Points to local backend
NEXT_PUBLIC_API_URL=http://localhost:3001/api/v1

# Supabase Configuration
NEXT_PUBLIC_SUPABASE_URL=https://vqgwpusutewpbvmhluri.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

**Status**: ✅ Configured for localhost

### Backend Configuration (`community-forum-backend/.env`)

```env
# Server
NODE_ENV=development
PORT=3001
API_VERSION=v1

# Frontend URL for CORS
FRONTEND_URL=http://localhost:3002

# Database (Supabase)
SUPABASE_URL=https://vqgwpusutewpbvmhluri.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
SUPABASE_SERVICE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...

# JWT Secret
JWT_SECRET=super-secret-jwt-key-change-this-in-production
```

**Status**: ✅ Configured for localhost

### CORS Configuration

The backend (`src/app.ts`) is configured to:
- ✅ Allow all `localhost` and `127.0.0.1` origins
- ✅ Allow credentials
- ✅ Support GET, POST, PUT, DELETE, OPTIONS methods
- ✅ Accept Content-Type and Authorization headers

**Status**: ✅ Properly configured for local development

## 🚀 Running Both Applications

### Start Both Simultaneously

```bash
npm run dev
```

This will start:
- Frontend on http://localhost:3002 (cyan output)
- Backend on http://localhost:3001 (magenta output)

### Start Individually

```bash
# Terminal 1 - Frontend
npm run dev:frontend

# Terminal 2 - Backend
npm run dev:backend
```

## 🔍 Verify Everything is Working

### 1. Check Backend Health

```bash
curl http://localhost:3001/health
```

Expected response:
```json
{
  "status": "ok",
  "timestamp": "2026-02-03T...",
  "uptime": 123.456
}
```

### 2. Check Backend API Documentation

Open in browser: http://localhost:3001/api-docs

You should see the Swagger API documentation.

### 3. Check Frontend

Open in browser: http://localhost:3002

You should see the Community Forum homepage.

### 4. Test Frontend → Backend Connection

Open browser console (F12) on http://localhost:3002 and check the Network tab:
- All API requests should go to `http://localhost:3001/api/v1/...`
- No CORS errors should appear

## 🐛 Troubleshooting

### Frontend Can't Connect to Backend

**Symptom**: Network errors or CORS errors in browser console

**Solutions**:
1. Verify backend is running: `curl http://localhost:3001/health`
2. Check frontend `.env.local` has: `NEXT_PUBLIC_API_URL=http://localhost:3001/api/v1`
3. Restart frontend after changing environment variables

### Port Already in Use

**Symptom**: `EADDRINUSE: address already in use :::3000` or `:::3001`

**Solution**:
```bash
# Kill processes on ports 3000-3010
./scripts/kill-ports.sh
```

### Environment Variables Not Loading

**Symptom**: App behaves unexpectedly or shows wrong URLs

**Solution**:
1. Stop both apps (Ctrl+C)
2. Verify `.env` files exist and have correct values
3. Restart: `npm run dev`

**Note**: Next.js requires restart after changing environment variables in `.env.local`

### Database Connection Errors

**Symptom**: Backend errors about Supabase connection

**Solution**:
1. Verify Supabase project is active
2. Check `SUPABASE_URL` and `SUPABASE_SERVICE_KEY` in `community-forum-backend/.env`
3. Ensure database migrations have been run: `cd community-forum-backend/supabase && ./deploy.sh`

## 📝 Environment Variables Checklist

### Frontend
- [x] `NEXT_PUBLIC_API_URL` points to `http://localhost:3001/api/v1`
- [x] `NEXT_PUBLIC_SUPABASE_URL` is set
- [x] `NEXT_PUBLIC_SUPABASE_ANON_KEY` is set

### Backend
- [x] `PORT=3001` (different from frontend)
- [x] `FRONTEND_URL=http://localhost:3000` (for CORS)
- [x] `SUPABASE_URL` is set
- [x] `SUPABASE_SERVICE_KEY` is set (not anon key!)
- [x] `JWT_SECRET` is set

## 🚢 Switching to Production

When deploying to Vercel, you'll use different environment variables:

### Frontend Production Variables
```env
NEXT_PUBLIC_API_URL=https://your-backend.vercel.app/api/v1
NEXT_PUBLIC_SUPABASE_URL=https://vqgwpusutewpbvmhluri.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
```

### Backend Production Variables
```env
NODE_ENV=production
FRONTEND_URL=https://your-frontend.vercel.app
SUPABASE_URL=https://vqgwpusutewpbvmhluri.supabase.co
SUPABASE_SERVICE_KEY=your-service-key
JWT_SECRET=your-production-jwt-secret
```

See `DEPLOYMENT.md` for detailed deployment instructions.

## 🔄 Quick Reference

```bash
# Start both apps
npm run dev

# Check if ports are free
lsof -i :3002
lsof -i :3001

# Kill processes on ports 3000-3010
./scripts/kill-ports.sh

# Check backend health
curl http://localhost:3001/health

# View API docs
open http://localhost:3001/api-docs

# View frontend
open http://localhost:3002
```

---

**Last Updated**: Configuration verified and ready for local development ✅
