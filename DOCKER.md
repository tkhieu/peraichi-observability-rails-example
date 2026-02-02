# Docker Setup Guide

This Rails application uses Docker Compose to orchestrate multiple services for local development.

## Services

### 1. Redis (redis:7-alpine)
- **Purpose**: Caching, Action Cable, and Sidekiq job queue
- **Port**: 6379 (exposed for development access)
- **Data Persistence**: Named volume `redis_data` with AOF (Append Only File) enabled
- **Health Check**: Redis CLI ping every 10 seconds

### 2. Web (Rails Application)
- **Purpose**: Main Rails API server
- **Port**: 3000
- **Environment**: Development mode with RAILS_ENV=development
- **Health Check**: Curls `/health` endpoint every 30 seconds
- **Database**: SQLite (local file in ./db)

### 3. Sidekiq (Background Worker)
- **Purpose**: Process background jobs
- **Dependencies**: Requires Redis and Web services to be healthy
- **Health Check**: Process check for Sidekiq daemon

## Quick Start

### Start all services
```bash
docker-compose up
```

### Start in detached mode
```bash
docker-compose up -d
```

### View logs
```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f web
docker-compose logs -f sidekiq
docker-compose logs -f redis
```

### Stop services
```bash
docker-compose down
```

### Stop and remove volumes
```bash
docker-compose down -v
```

## Development Workflow

### Code Changes
Code changes are immediately reflected due to bind mounts:
- Host `./` → Container `/rails`
- No need to rebuild or restart containers for code changes

### Install New Gems
```bash
# Install gems in the running container
docker-compose exec web bundle install

# Or rebuild the image
docker-compose build web
docker-compose up -d
```

### Run Rails Commands
```bash
# Database migrations
docker-compose exec web rails db:migrate

# Console
docker-compose exec web rails console

# Generate migration
docker-compose exec web rails generate migration AddFieldToModel

# Run tests
docker-compose exec web rails test
```

### Run Sidekiq Commands
```bash
# Check Sidekiq status
docker-compose exec sidekiq ps aux | grep sidekiq

# Restart Sidekiq
docker-compose restart sidekiq
```

### Redis Commands
```bash
# Connect to Redis CLI
docker-compose exec redis redis-cli

# Monitor Redis commands
docker-compose exec redis redis-cli monitor

# Check Redis info
docker-compose exec redis redis-cli info
```

## Environment Variables

Default environment variables (configurable in docker-compose.yml):

```yaml
RAILS_ENV: development
REDIS_URL: redis://localhost:6379/0
RAILS_MAX_THREADS: 5
RAILS_LOG_LEVEL: debug
RAILS_LOG_TO_STDOUT: true
```

### Override Environment Variables
Create a `.env` file in the project root:

```env
RAILS_LOG_LEVEL=info
RAILS_MAX_THREADS=10
```

## Volumes

### Named Volumes
- `redis_data`: Persistent Redis data (survives container restarts)
- `bundle_cache`: Cached Ruby gems (speeds up container rebuilds)

### Bind Mounts
- `.:/rails`: Live code changes
- `./db:/rails/db`: SQLite database files
- `./log:/rails/log`: Application logs
- `./storage:/rails/storage`: Active Storage files
- `./tmp:/rails/tmp`: Temporary files and cache

## Health Checks

All services include health checks for reliable startup:

### Redis
- Command: `redis-cli ping`
- Interval: 10s
- Timeout: 3s
- Retries: 3

### Web
- Command: `curl -f http://localhost:3000/health`
- Interval: 30s
- Timeout: 5s
- Retries: 3
- Start Period: 40s

### Sidekiq
- Command: Process check for sidekiq daemon
- Interval: 30s
- Timeout: 5s
- Retries: 3

## Networking

All services communicate via the `app-network` bridge network:
- Services can reference each other by service name (e.g., `redis`, `web`, `sidekiq`)
- Example: Rails connects to Redis using `redis://localhost:6379/0`

## Troubleshooting

### Service won't start
```bash
# Check service logs
docker-compose logs <service-name>

# Check service health status
docker-compose ps

# Restart specific service
docker-compose restart <service-name>
```

### Permission issues
```bash
# Fix ownership (if needed)
sudo chown -R $USER:$USER db log storage tmp
```

### Port conflicts
If port 3000 or 6379 is already in use, modify `docker-compose.yml`:
```yaml
ports:
  - "3001:3000"  # Use host port 3001 instead
```

### Database issues
```bash
# Reset database
docker-compose exec web rails db:reset

# Check database
docker-compose exec web rails db:version
```

### Clear everything and start fresh
```bash
# Stop all services and remove volumes
docker-compose down -v

# Remove all images
docker-compose down --rmi all

# Rebuild and start
docker-compose build --no-cache
docker-compose up
```

## Production Considerations

This docker-compose.yml is configured for **development only**. For production:

1. Use `RAILS_ENV=production`
2. Configure external Redis (not container-based)
3. Use PostgreSQL instead of SQLite
4. Remove bind mounts
5. Use pre-built images (not `build:`)
6. Configure proper secrets management
7. Set up load balancing and orchestration (Kubernetes/ECS)
8. Configure proper logging and monitoring
9. Use production-grade web server (not rails server)
10. Enable SSL/TLS termination

## Testing the Setup

### 1. Start services
```bash
docker-compose up -d
```

### 2. Check health
```bash
docker-compose ps
```

All services should show status as `Up (healthy)`.

### 3. Test endpoints
```bash
# Health check
curl http://localhost:3000/health

# External API call
curl http://localhost:3000/users/1

# PII sanitization
curl -X POST http://localhost:3000/signup \
  -H "Content-Type: application/json" \
  -d '{"email":"user@example.com","phone":"+81-90-1234-5678"}'
```

### 4. Check Redis connection
```bash
docker-compose exec redis redis-cli ping
# Should return: PONG
```

### 5. Verify logs
```bash
docker-compose logs web | grep "correlation_id"
```

## Additional Resources

- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Rails Docker Guide](https://guides.rubyonrails.org/docker.html)
- [Sidekiq Documentation](https://github.com/sidekiq/sidekiq/wiki)
- [Redis Documentation](https://redis.io/docs/)
