# Community Forum Monorepo

A full-stack community forum application with separate frontend and backend deployments, organized as a monorepo.

## 📁 Project Structure

```
community-forum-monorepo/
├── community-forum-frontend/    # Next.js 13 frontend application
│   ├── app/                     # Next.js app router pages
│   ├── components/              # React components
│   ├── lib/                     # Utility functions and API clients
│   ├── types/                   # TypeScript type definitions
│   └── package.json
│
├── community-forum-backend/     # Express.js backend API
│   ├── src/                     # Source code
│   │   ├── controllers/         # Request handlers
│   │   ├── routes/              # API routes
│   │   ├── services/            # Business logic
│   │   ├── middleware/          # Express middleware
│   │   └── utils/               # Utility functions
│   ├── supabase/                # Database migrations
│   ├── api/                     # Vercel serverless entry point
│   └── package.json
│
├── package.json                 # Root workspace configuration
├── .gitignore                   # Git ignore rules
└── README.md                    # This file
```

## 🚀 Technology Stack

### Frontend
- **Framework**: Next.js 13 (App Router)
- **Language**: TypeScript
- **Styling**: Tailwind CSS
- **UI Components**: Radix UI
- **State Management**: React Hooks
- **Authentication**: Supabase Auth
- **API Client**: Axios

### Backend
- **Framework**: Express.js
- **Language**: TypeScript
- **Database**: PostgreSQL (Supabase)
- **Authentication**: JWT + Supabase Auth
- **API Documentation**: Swagger
- **Logging**: Winston
- **Validation**: Zod

## 📋 Prerequisites

- **Node.js**: >= 18.0.0
- **npm**: >= 9.0.0
- **Supabase Account**: For database and authentication
- **Vercel Account**: For deployment (optional for local development)

## 🛠️ Installation & Setup

### 1. Clone the Repository

```bash
git clone <repository-url>
cd community-forum-monorepo
```

### 2. Install Dependencies

Install all dependencies for both frontend and backend:

```bash
npm install
```

This will install dependencies in the root and all workspaces (frontend and backend).

### 3. Environment Configuration

#### Frontend Environment Variables

Create `community-forum-frontend/.env.local`:

```bash
cp community-forum-frontend/.env.example community-forum-frontend/.env.local
```

Edit the file with your values:
- `NEXT_PUBLIC_SUPABASE_URL`: Your Supabase project URL
- `NEXT_PUBLIC_SUPABASE_ANON_KEY`: Your Supabase anonymous key
- `NEXT_PUBLIC_API_URL`: Backend API URL (localhost for development, production URL for deployment)

#### Backend Environment Variables

Create `community-forum-backend/.env`:

```bash
cp community-forum-backend/.env.example community-forum-backend/.env
```

Edit the file with your values:
- `SUPABASE_URL`: Your Supabase project URL
- `SUPABASE_SERVICE_KEY`: Your Supabase service role key
- `JWT_SECRET`: A secure random string for JWT signing
- `PORT`: API server port (default: 3001)

### 4. Database Setup

Set up the Supabase database:

```bash
cd community-forum-backend/supabase
./deploy.sh
```

This will run all migrations in order and set up your database schema.

## 🏃 Running Locally

### Run Both Applications (Recommended)

```bash
npm run dev
```

This starts **both frontend and backend simultaneously** in development mode using `concurrently`:
- **Frontend**: `http://localhost:3002` (displayed in cyan)
- **Backend API**: `http://localhost:3001` (displayed in magenta)

The output from both apps will be shown in the same terminal with color-coded prefixes.

### Run Frontend Only

```bash
npm run dev:frontend
```

The frontend will be available at `http://localhost:3002`

### Run Backend Only

```bash
npm run dev:backend
```

The backend API will be available at `http://localhost:3001`

## 🏗️ Building for Production

### Build Both Applications

```bash
npm run build
```

### Build Individual Applications

```bash
# Frontend only
npm run build:frontend

# Backend only
npm run build:backend
```

## 🚢 Deployment to Vercel

Both applications are configured for separate Vercel deployments.

### Deploy Frontend

1. Go to [Vercel Dashboard](https://vercel.com/dashboard)
2. Click "Add New Project"
3. Import your Git repository
4. Configure the project:
   - **Framework Preset**: Next.js
   - **Root Directory**: `community-forum-frontend`
   - **Build Command**: `npm run build`
   - **Output Directory**: `.next`
5. Add environment variables:
   - `NEXT_PUBLIC_SUPABASE_URL`
   - `NEXT_PUBLIC_SUPABASE_ANON_KEY`
   - `NEXT_PUBLIC_API_URL` (your backend API URL)
6. Deploy

### Deploy Backend

1. Go to [Vercel Dashboard](https://vercel.com/dashboard)
2. Click "Add New Project"
3. Import your Git repository (same repo, different project)
4. Configure the project:
   - **Framework Preset**: Other
   - **Root Directory**: `community-forum-backend`
   - **Build Command**: `npm run build`
5. Add environment variables:
   - `SUPABASE_URL`
   - `SUPABASE_SERVICE_KEY`
   - `JWT_SECRET`
   - `NODE_ENV` (set to `production`)
6. Deploy

### Important Notes for Deployment

- The backend uses Vercel serverless functions via `api/index.ts`
- Make sure to update `NEXT_PUBLIC_API_URL` in frontend environment variables to point to your deployed backend URL
- Database migrations should be run manually on your Supabase project before deploying

## 📚 API Documentation

Once the backend is running, API documentation is available at:

- Development: `http://localhost:3001/api-docs`
- Production: `https://your-backend-url.vercel.app/api-docs`

## 🧪 Available Scripts

### Root Level

- `npm run dev` - **Run both applications simultaneously** (frontend + backend)
- `npm run dev:frontend` - Run frontend only (port 3002)
- `npm run dev:backend` - Run backend only (port 3001)
- `npm run build` - Build both applications
- `npm run build:frontend` - Build frontend only
- `npm run build:backend` - Build backend only
- `npm run clean` - Clean all dependencies and build artifacts

### Frontend (in community-forum-frontend/)

- `npm run dev` - Start development server
- `npm run build` - Build for production
- `npm run start` - Start production server
- `npm run lint` - Run ESLint

### Backend (in community-forum-backend/)

- `npm run dev` - Start development server with hot reload
- `npm run build` - Compile TypeScript to JavaScript
- `npm run start` - Start production server
- `npm run clean` - Remove build artifacts

## 🔒 Security Considerations

- Never commit `.env` files
- Use environment variables for all sensitive data
- Keep Supabase service role key secure (backend only)
- Use Supabase Row Level Security (RLS) policies
- Implement rate limiting on API endpoints (already configured)
- Regular dependency updates for security patches

## 📖 Key Features

- User authentication and authorization
- Thread creation and management
- Categories and tags
- Community posts
- Events management
- Marketplace functionality
- Neighborhood-based organization
- Real-time notifications
- User profiles and settings
- Admin dashboard and moderation tools
- Analytics and reporting

## 🤝 Contributing

1. Create a feature branch from `main`
2. Make your changes
3. Test locally using `npm run dev`
4. Commit with clear, descriptive messages
5. Push and create a pull request

## 📝 License

ISC

## 🆘 Troubleshooting

### Port Already in Use

If you get a port conflict error:
- Frontend: Change the port in `community-forum-frontend/package.json` dev script
- Backend: Change the `PORT` in `community-forum-backend/.env`

### Database Connection Issues

- Verify Supabase credentials in `.env` files
- Check if your IP is allowed in Supabase settings
- Ensure migrations have been run

### Build Failures

- Clear all build artifacts: `npm run clean`
- Reinstall dependencies: `npm install`
- Check TypeScript errors in both projects

### Deployment Issues

- Verify environment variables are set in Vercel dashboard
- Check build logs for specific errors
- Ensure Root Directory is set correctly for each project

## 📞 Support

For issues and questions:
- Check the API documentation at `/api-docs`
- Review the Business Requirements document in each project folder
- Check deployment logs in Vercel dashboard
