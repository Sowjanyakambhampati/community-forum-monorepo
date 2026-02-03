#!/bin/bash

# Community Forum - Supabase Migration Deployment Script
# This script deploys migrations to your Supabase database

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script configuration
MIGRATIONS_DIR="./migrations"
LOG_FILE="./deploy_$(date +%Y%m%d_%H%M%S).log"

# Function to print colored output
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check prerequisites
check_prerequisites() {
    print_info "Checking prerequisites..."
    
    # Check if Supabase CLI is installed
    if ! command -v supabase &> /dev/null; then
        print_error "Supabase CLI is not installed. Install it with:"
        echo "  npm install -g supabase"
        exit 1
    fi
    
    print_success "Supabase CLI found"
    
    # Check if migrations directory exists
    if [ ! -d "$MIGRATIONS_DIR" ]; then
        print_error "Migrations directory not found: $MIGRATIONS_DIR"
        exit 1
    fi
    
    print_success "Migrations directory found"
}

# Function to verify Supabase project is linked
verify_project() {
    print_info "Verifying Supabase project link..."
    
    if [ ! -f ".supabase/config.toml" ]; then
        print_error "Not linked to a Supabase project"
        print_info "Run: supabase link --project-ref your-project-ref"
        exit 1
    fi
    
    print_success "Project link verified"
}

# Function to list migrations
list_migrations() {
    print_info "Available migrations:"
    local count=0
    for file in "$MIGRATIONS_DIR"/*.sql; do
        if [ -f "$file" ]; then
            echo "  - $(basename "$file")"
            ((count++))
        fi
    done
    echo "Total: $count migrations"
}

# Function to deploy a single migration
deploy_migration() {
    local migration_file=$1
    local migration_name=$(basename "$migration_file")
    
    print_info "Deploying migration: $migration_name"
    
    if [ ! -f "$migration_file" ]; then
        print_error "Migration file not found: $migration_file"
        return 1
    fi
    
    # Execute the migration
    if supabase db execute --file "$migration_file" 2>&1 | tee -a "$LOG_FILE"; then
        print_success "Migration deployed: $migration_name"
        return 0
    else
        print_error "Failed to deploy migration: $migration_name"
        return 1
    fi
}

# Function to deploy all migrations
deploy_all_migrations() {
    print_info "Starting deployment of all migrations..."
    local failed=0
    local success=0
    
    # Sort and deploy migrations in order
    for file in "$MIGRATIONS_DIR"/*.sql; do
        if [ -f "$file" ]; then
            if deploy_migration "$file"; then
                ((success++))
            else
                ((failed++))
                print_warning "Continuing with remaining migrations..."
            fi
        fi
    done
    
    echo ""
    print_info "Deployment Summary:"
    echo "  ✓ Successful: $success"
    echo "  ✗ Failed: $failed"
    echo "  Log file: $LOG_FILE"
    
    if [ $failed -eq 0 ]; then
        print_success "All migrations deployed successfully!"
        return 0
    else
        print_error "Some migrations failed. Check the log file for details."
        return 1
    fi
}

# Function to verify deployment
verify_deployment() {
    print_info "Verifying deployment..."
    
    # Check if main tables exist
    local tables=(
        "users"
        "neighborhoods"
        "events"
        "market_listings"
        "community_posts"
        "notifications"
    )
    
    for table in "${tables[@]}"; do
        if supabase db execute --sql "SELECT 1 FROM $table LIMIT 1" &> /dev/null; then
            print_success "Table verified: $table"
        else
            print_warning "Table not found or not accessible: $table"
        fi
    done
}

# Function to run post-deployment tasks
post_deployment() {
    print_info "Running post-deployment tasks..."
    
    # Refresh materialized views
    print_info "Refreshing materialized views..."
    supabase db execute --sql "SELECT refresh_user_activity_summary();" 2>&1 | tee -a "$LOG_FILE" || print_warning "Failed to refresh user_activity_summary"
    supabase db execute --sql "SELECT refresh_neighborhood_statistics();" 2>&1 | tee -a "$LOG_FILE" || print_warning "Failed to refresh neighborhood_statistics"
    supabase db execute --sql "SELECT refresh_popular_tags();" 2>&1 | tee -a "$LOG_FILE" || print_warning "Failed to refresh popular_tags"
    
    print_success "Post-deployment tasks completed"
}

# Main deployment flow
main() {
    echo ""
    echo "=========================================="
    echo "  Community Forum - Database Deployment  "
    echo "=========================================="
    echo ""
    
    # Check prerequisites
    check_prerequisites
    
    # Verify project
    verify_project
    
    # List migrations
    list_migrations
    echo ""
    
    # Confirm deployment
    read -p "Do you want to proceed with deployment? (yes/no): " confirm
    if [ "$confirm" != "yes" ]; then
        print_warning "Deployment cancelled"
        exit 0
    fi
    
    echo ""
    print_info "Starting deployment at $(date)"
    echo "Log file: $LOG_FILE"
    echo ""
    
    # Deploy migrations
    if [ -z "$1" ]; then
        # Deploy all migrations
        deploy_all_migrations
    else
        # Deploy specific migration
        migration_file="$MIGRATIONS_DIR/$1"
        if [[ "$1" != *.sql ]]; then
            migration_file="${migration_file}.sql"
        fi
        deploy_migration "$migration_file"
    fi
    
    echo ""
    
    # Verify deployment
    verify_deployment
    
    echo ""
    
    # Run post-deployment tasks
    post_deployment
    
    echo ""
    print_success "Deployment completed at $(date)"
    echo ""
    echo "Next steps:"
    echo "  1. Create an admin user"
    echo "  2. Add initial neighborhoods"
    echo "  3. Test the application"
    echo ""
}

# Run main function
main "$@"
