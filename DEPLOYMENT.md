# Deployment Guide

This guide covers deploying the Community Forum monorepo to Vercel with separate frontend and backend deployments.

## 📋 Pre-Deployment Checklist

- [ ] Supabase project created and configured
- [ ] Database migrations applied
- [ ] Environment variables prepared
- [ ] Vercel account ready
- [ ] Git repository pushed to GitHub/GitLab/Bitbucket

## 🎯 Deployment Strategy

This monorepo uses a **multi-project deployment** strategy:
- Frontend and backend are deployed as **separate Vercel projects**
- Each project points to the same Git repository but uses different root directories
- This allows independent scaling, monitoring, and deployment of each service

## 🗄️ Step 1: Set Up Supabase Database

### 1.1 Create Supabase Project

1. Go to [Supabase Dashboard](https://app.supabase.com)
2. Click "New Project"
3. Fill in project details and create

### 1.2 Run Database Migrations

```bash
cd community-forum-backend/supabase

# Make the deploy script executable
chmod +x deploy.sh

# Run migrations
./deploy.sh
```

### 1.3 Get Supabase Credentials

From your Supabase project settings:
- **URL**: Project Settings → API → Project URL
- **Anon Key**: Project Settings → API → Project API keys → anon public
- **Service Role Key**: Project Settings → API → Project API keys → service_role (keep secure!)

## 🎨 Step 2: Deploy Frontend to Vercel

### 2.1 Create New Vercel Project

1. Go to [Vercel Dashboard](https://vercel.com/dashboard)
2. Click **"Add New..."** → **"Project"**
3. Import your Git repository
4. Click **"Import"**

### 2.2 Configure Frontend Project

In the project configuration screen:

**Framework Preset**: `Next.js`

**Root Directory**: Click "Edit" and enter:
```
community-forum-frontend
```

**Build Settings**:
- Build Command: `npm run build`
- Output Directory: `.next` (auto-detected)
- Install Command: `npm install`

### 2.3 Add Environment Variables

Click on "Environment Variables" and add:

| Name | Value | Environment |
|------|-------|-------------|
| `NEXT_PUBLIC_SUPABASE_URL` | `https://your-project.supabase.co` | Production, Preview, Development |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | `your-anon-key` | Production, Preview, Development |
| `NEXT_PUBLIC_API_URL` | `https://your-backend.vercel.app` | Production |
| `NEXT_PUBLIC_API_URL` | `http://localhost:3001` | Development |

**Note**: You'll update `NEXT_PUBLIC_API_URL` after deploying the backend.

### 2.4 Deploy

1. Click **"Deploy"**
2. Wait for the build to complete
3. Note your frontend URL: `https://your-frontend.vercel.app`

## 🔧 Step 3: Deploy Backend to Vercel

### 3.1 Create New Vercel Project

1. Go back to [Vercel Dashboard](https://vercel.com/dashboard)
2. Click **"Add New..."** → **"Project"**
3. **Import the SAME Git repository** (yes, same repo!)
4. Click **"Import"**

### 3.2 Configure Backend Project

In the project configuration screen:

**Framework Preset**: `Other`

**Root Directory**: Click "Edit" and enter:
```
community-forum-backend
```

**Build Settings**:
- Build Command: `npm run build`
- Output Directory: `dist`
- Install Command: `npm install`

### 3.3 Add Environment Variables

Click on "Environment Variables" and add:

| Name | Value | Environment |
|------|-------|-------------|
| `SUPABASE_URL` | `https://your-project.supabase.co` | Production, Preview, Development |
| `SUPABASE_SERVICE_KEY` | `your-service-role-key` | Production, Preview, Development |
| `JWT_SECRET` | `your-secure-jwt-secret` | Production, Preview, Development |
| `NODE_ENV` | `production` | Production |
| `NODE_ENV` | `development` | Development |
| `FRONTEND_URL` | `https://your-frontend.vercel.app` | Production |

**Important**: Keep `SUPABASE_SERVICE_KEY` and `JWT_SECRET` secure!

### 3.4 Deploy

1. Click **"Deploy"**
2. Wait for the build to complete
3. Note your backend URL: `https://your-backend.vercel.app`

## 🔄 Step 4: Connect Frontend to Backend

Now that both are deployed, update the frontend to use the backend URL:

1. Go to your **Frontend Vercel Project**
2. Go to **Settings** → **Environment Variables**
3. Find `NEXT_PUBLIC_API_URL` for Production
4. Update value to: `https://your-backend.vercel.app`
5. Click **"Save"**
6. Go to **Deployments** tab
7. Click the three dots on the latest deployment
8. Click **"Redeploy"** to apply the new environment variable

## ✅ Step 5: Verify Deployment

### 5.1 Test Backend

Visit: `https://your-backend.vercel.app/health`

You should see:
```json
{
  "status": "ok",
  "timestamp": "..."
}
```

### 5.2 Test API Documentation

Visit: `https://your-backend.vercel.app/api-docs`

You should see the Swagger API documentation.

### 5.3 Test Frontend

1. Visit: `https://your-frontend.vercel.app`
2. Try registering a new account
3. Try logging in
4. Browse the forum

## 🔐 Step 6: Security Configuration

### 6.1 Configure CORS in Backend

The backend is already configured to use the `FRONTEND_URL` environment variable for CORS. Verify it's set correctly.

### 6.2 Enable Supabase Row Level Security

Ensure RLS policies are enabled on all tables. The migrations include RLS policies.

### 6.3 Update Supabase Auth Settings

1. Go to Supabase Dashboard → Authentication → URL Configuration
2. Add your frontend URL to **Site URL**: `https://your-frontend.vercel.app`
3. Add redirect URLs for authentication:
   - `https://your-frontend.vercel.app/auth/callback`
   - `https://your-frontend.vercel.app/login`

## 🚀 Continuous Deployment

Both projects are now set up for automatic deployment:

- **Push to `main` branch**: Triggers production deployment
- **Push to other branches**: Triggers preview deployments
- **Pull requests**: Automatic preview deployments with unique URLs

### Configure Branch Deployments (Optional)

In each Vercel project:
1. Go to **Settings** → **Git**
2. Configure production branch (usually `main`)
3. Enable/disable preview deployments for specific branches

## 📊 Monitoring and Logs

### Frontend Monitoring

1. Vercel Dashboard → Your Frontend Project
2. **Analytics**: View page views, top pages, etc.
3. **Logs**: Real-time function logs
4. **Speed Insights**: Performance metrics

### Backend Monitoring

1. Vercel Dashboard → Your Backend Project
2. **Functions**: Serverless function invocations
3. **Logs**: API request logs
4. **Monitoring**: Response times and errors

### Supabase Monitoring

1. Supabase Dashboard → Your Project
2. **Database**: Query performance
3. **API**: API usage stats
4. **Auth**: Authentication logs

## 🔄 Updating Deployments

### Deploy New Changes

Simply push to your Git repository:

```bash
git add .
git commit -m "Your changes"
git push origin main
```

Vercel will automatically detect changes and deploy.

### Manual Redeployment

In Vercel Dashboard:
1. Go to **Deployments**
2. Find the deployment to redeploy
3. Click three dots → **"Redeploy"**

### Rollback a Deployment

1. Go to **Deployments**
2. Find a previous successful deployment
3. Click three dots → **"Promote to Production"**

## 🐛 Troubleshooting

### Frontend Can't Connect to Backend

**Issue**: CORS errors or network failures

**Solution**:
- Verify `NEXT_PUBLIC_API_URL` is set correctly
- Check backend CORS configuration
- Ensure backend is running (visit `/health`)

### Backend Database Connection Errors

**Issue**: Can't connect to Supabase

**Solution**:
- Verify `SUPABASE_URL` and `SUPABASE_SERVICE_KEY`
- Check Supabase project is active
- Review Supabase connection settings

### Build Failures

**Issue**: Deployment fails during build

**Solution**:
- Check build logs in Vercel
- Verify all environment variables are set
- Ensure root directory is correct
- Test build locally: `npm run build`

### Environment Variables Not Working

**Issue**: Changes not reflecting

**Solution**:
- Environment variable changes require redeployment
- Go to Deployments → Redeploy
- Verify variables are set for correct environment (Production/Preview/Development)

### Function Timeout Errors

**Issue**: Serverless functions timing out

**Solution**:
- Optimize database queries
- Add pagination to large data fetches
- Consider upgrading Vercel plan for longer timeout limits
- Review backend logs for slow endpoints

## 💰 Cost Considerations

### Vercel Free Tier Limits

- 100 GB bandwidth per month
- 100 hours of serverless function execution
- Unlimited personal projects

### When to Upgrade

Consider upgrading if you exceed:
- High traffic (>100GB bandwidth)
- Long-running API functions
- Need team collaboration features
- Custom domains for multiple projects

### Supabase Free Tier

- 500 MB database space
- 1 GB file storage
- 2 GB bandwidth per month
- 50,000 monthly active users

## 📚 Additional Resources

- [Vercel Documentation](https://vercel.com/docs)
- [Next.js Deployment](https://nextjs.org/docs/deployment)
- [Supabase Documentation](https://supabase.com/docs)
- [Express on Vercel](https://vercel.com/guides/using-express-with-vercel)

## 🎉 Success!

Your Community Forum is now deployed and running on Vercel with:
- ✅ Frontend: Next.js application
- ✅ Backend: Express API
- ✅ Database: Supabase PostgreSQL
- ✅ Continuous deployment from Git
- ✅ Separate scaling and monitoring

Access your applications:
- **Frontend**: https://your-frontend.vercel.app
- **Backend API**: https://your-backend.vercel.app
- **API Docs**: https://your-backend.vercel.app/api-docs
