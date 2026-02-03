# Community Forum API Documentation

## 📚 Interactive API Documentation

Access the full interactive Swagger documentation at:

```
http://127.0.0.1:3001/api-docs/
```

The Swagger UI provides:
- **Interactive testing** - Try out all endpoints directly from your browser
- **Complete schemas** - View request/response structures for all endpoints
- **Authentication** - Test authenticated endpoints using JWT tokens
- **Examples** - See example requests and responses

## 🚀 Quick Start

### 1. Start the Server

```bash
npm run dev
```

Server will be available at `http://127.0.0.1:3001`

### 2. Register a User

```bash
curl -X POST http://127.0.0.1:3001/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "SecurePass123",
    "full_name": "John Doe",
    "phone": "+31612345678"
  }'
```

### 3. Login

```bash
curl -X POST http://127.0.0.1:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "SecurePass123"
  }'
```

Save the returned `token` for authenticated requests.

### 4. Make Authenticated Requests

```bash
curl -H "Authorization: Bearer YOUR_TOKEN_HERE" \
  http://127.0.0.1:3001/api/v1/auth/me
```

## 📖 API Modules

### 1. Authentication & Users (12 endpoints)
- User registration and login
- Profile management
- Password reset
- Email verification
- Privacy and notification settings
- Identity verification

**Base URL**: `/api/v1/auth`

### 2. Events (16 endpoints)
- Create and manage events
- Event registration and waitlist
- Event comments and categories
- My events and registrations

**Base URL**: `/api/v1/events`

### 3. Marketplace (10 endpoints)
- Create and browse listings
- Search and filter items
- Send inquiries and offers
- Save listings
- Mark items as sold
- Leave reviews

**Base URL**: `/api/v1/marketplace`

### 4. Community Posts (11 endpoints)
- Create discussions and questions
- Comment with nested replies (up to 5 levels)
- React to posts and comments (5 reaction types)
- Follow posts for updates
- Mark solutions for questions
- Pin posts (admin)

**Base URL**: `/api/v1/posts`

### 5. Neighborhoods (5 endpoints)
- Browse neighborhoods
- Search by location
- View statistics
- Find nearby neighborhoods

**Base URL**: `/api/v1/neighborhoods`

### 6. Notifications (8 endpoints)
- Get user notifications
- Mark as read
- Push notification subscriptions
- Filter by type and status

**Base URL**: `/api/v1/notifications`

### 7. Analytics (7 endpoints)
- User dashboard
- Platform trends (public)
- User activity stats
- Admin analytics (users, engagement, content, moderation)

**Base URL**: `/api/v1/analytics`

### 8. Admin (13 endpoints)
- User management (roles, status)
- Content moderation
- Verification reviews
- Neighborhood management

**Base URL**: `/api/v1/admin`

**Note**: Admin endpoints require ADMIN or MODERATOR role.

## 🔐 Authentication

### JWT Bearer Token

All authenticated endpoints require a JWT token in the Authorization header:

```
Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

### Using Swagger UI for Authentication

1. Click the **"Authorize"** button at the top right
2. Enter your JWT token (without "Bearer" prefix)
3. Click "Authorize"
4. All subsequent requests will include the token

## 📊 Response Format

### Success Response

```json
{
  "success": true,
  "data": {
    // Response data
  },
  "meta": {
    "timestamp": "2026-02-02T16:00:00.000Z"
  }
}
```

### Success with Pagination

```json
{
  "success": true,
  "data": [...],
  "pagination": {
    "page": 1,
    "limit": 20,
    "total": 100,
    "total_pages": 5,
    "has_next": true,
    "has_prev": false
  },
  "meta": {
    "timestamp": "2026-02-02T16:00:00.000Z"
  }
}
```

### Error Response

```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid input data",
    "timestamp": "2026-02-02T16:00:00.000Z"
  }
}
```

## 🔍 Common Query Parameters

### Pagination
- `page` - Page number (default: 1)
- `limit` - Items per page (default: 20)

### Sorting
- `sort_by` - Field to sort by
- `sort_order` - `asc` or `desc`

### Filtering
- `search` - Search query
- `category_id` - Filter by category
- `status` - Filter by status
- Various module-specific filters

## 📝 Example Workflows

### Creating an Event

```bash
# 1. Login and get token
TOKEN=$(curl -s -X POST http://127.0.0.1:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "user@example.com", "password": "SecurePass123"}' \
  | jq -r '.data.token')

# 2. Get event categories
curl -s -H "Authorization: Bearer $TOKEN" \
  http://127.0.0.1:3001/api/v1/events/categories

# 3. Create event
curl -X POST http://127.0.0.1:3001/api/v1/events \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Community Cleanup Day",
    "description": "Join us for a neighborhood cleanup!",
    "event_date": "2026-03-15T10:00:00Z",
    "category_id": "CATEGORY_UUID",
    "location_name": "Central Park",
    "max_participants": 50
  }'
```

### Creating a Marketplace Listing

```bash
curl -X POST http://127.0.0.1:3001/api/v1/marketplace \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Vintage Bicycle",
    "description": "Well-maintained vintage bike",
    "category_id": "CATEGORY_UUID",
    "condition": "GOOD",
    "price": 150,
    "currency": "EUR",
    "is_negotiable": true
  }'
```

### Creating a Community Post

```bash
curl -X POST http://127.0.0.1:3001/api/v1/posts \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Looking for gardening tips",
    "content": "Anyone have advice for growing tomatoes?",
    "category": "QUESTION",
    "neighborhood_id": "NEIGHBORHOOD_UUID"
  }'
```

## ⚙️ Environment Variables

Required environment variables (see `.env.example`):

```env
# Server
PORT=3001
NODE_ENV=development

# Supabase
SUPABASE_URL=your_supabase_url
SUPABASE_ANON_KEY=your_anon_key
SUPABASE_SERVICE_KEY=your_service_role_key

# JWT
JWT_SECRET=your_jwt_secret
JWT_EXPIRES_IN=7d

# Frontend
FRONTEND_URL=http://localhost:3000
```

## 🛠️ Rate Limiting

- **General endpoints**: 100 requests per minute
- **Auth endpoints**: 5 requests per hour (failed attempts)

## 📦 Dependencies

Key packages:
- `express` - Web framework
- `@supabase/supabase-js` - Database client
- `jsonwebtoken` - JWT authentication
- `bcrypt` - Password hashing
- `zod` - Request validation
- `swagger-ui-express` - API documentation

## 🐛 Error Codes

- `VALIDATION_ERROR` - Invalid request data
- `UNAUTHORIZED` - Missing or invalid authentication
- `FORBIDDEN` - Insufficient permissions
- `NOT_FOUND` - Resource not found
- `CONFLICT` - Resource conflict (e.g., duplicate email)
- `INTERNAL_SERVER_ERROR` - Server error

## 📞 Support

For issues or questions:
- Check the Swagger documentation at `/api-docs/`
- Review this documentation
- Check server logs for detailed error messages

## 🎯 Testing Tips

1. **Use Swagger UI** for quick endpoint testing
2. **Save your JWT token** for authenticated requests
3. **Check response status codes** for debugging
4. **Enable dev tools** to see full request/response details
5. **Test with different roles** (USER, MODERATOR, ADMIN)

## 🔄 API Versioning

Current version: `v1`

All endpoints are prefixed with `/api/v1/`

## 📈 Health Check

Monitor API health:

```bash
curl http://127.0.0.1:3001/health
```

Response:
```json
{
  "status": "ok",
  "timestamp": "2026-02-02T16:00:00.000Z",
  "uptime": 12345.67
}
```

---

**Total Endpoints**: 82 across 8 modules

**Documentation URL**: http://127.0.0.1:3001/api-docs/
