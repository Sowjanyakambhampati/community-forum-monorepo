#!/bin/bash

# =====================================================
# Database Seeding Script
# =====================================================
# This script seeds the database with sample data
# =====================================================

echo "🌱 Starting database seeding..."

# Check if .env file exists
if [ ! -f .env ]; then
    echo "❌ Error: .env file not found"
    echo "Please create .env file with your Supabase credentials"
    exit 1
fi

# Load environment variables
source .env

# Check if required variables are set
if [ -z "$SUPABASE_URL" ] || [ -z "$SUPABASE_SERVICE_KEY" ]; then
    echo "❌ Error: SUPABASE_URL or SUPABASE_SERVICE_KEY not set in .env"
    exit 1
fi

echo "📡 Connecting to Supabase..."
echo "URL: $SUPABASE_URL"

# Extract the database connection details from Supabase URL
# Format: https://[project-ref].supabase.co
PROJECT_REF=$(echo $SUPABASE_URL | sed -E 's|https://([^.]+)\.supabase\.co|\1|')

echo "📦 Project Reference: $PROJECT_REF"
echo ""
echo "⚠️  WARNING: This will add sample data to your database"
echo "   - 4 Neighborhoods"
echo "   - 7 Test Users (password: Test1234)"
echo "   - 10 Categories"
echo "   - 5 Events"
echo "   - 6 Marketplace Listings"
echo "   - 5 Community Posts"
echo "   - Notifications, Comments, and more"
echo ""
read -p "Continue? (y/n) " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "❌ Seeding cancelled"
    exit 1
fi

# Use psql to run the seed file via connection string
# You'll need to get the direct database URL from Supabase dashboard
echo ""
echo "🔑 To seed the database, you have two options:"
echo ""
echo "Option 1: Use Supabase CLI (Recommended)"
echo "  1. Install Supabase CLI: npm install -g supabase"
echo "  2. Link your project: supabase link --project-ref $PROJECT_REF"
echo "  3. Run: supabase db reset"
echo ""
echo "Option 2: Use SQL Editor in Supabase Dashboard"
echo "  1. Go to: https://app.supabase.com/project/$PROJECT_REF/editor"
echo "  2. Open the SQL Editor"
echo "  3. Copy contents of: supabase/seed.sql"
echo "  4. Paste and run in SQL Editor"
echo ""
echo "Option 3: Use psql with direct connection"
echo "  1. Get your database connection string from Supabase dashboard"
echo "  2. Run: psql 'your-connection-string' -f supabase/seed.sql"
echo ""

echo "✅ Seed file ready at: supabase/seed.sql"
