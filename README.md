# Rails Example App

Demonstrates peraichi-logging v0.2.0 capabilities in a Rails API application.

## Features

- Correlation ID tracking across requests
- HTTP client logging with Faraday middleware
- PII sanitization (email, phone, credit card)
- Structured JSON logging with SemanticLogger
- Duration tracking for operations

## Setup

```bash
bundle install
rails s
```

## Docker Development

This project includes a complete Docker Compose setup for local development with Redis, Rails web server, and Sidekiq background jobs.

### Services Overview

The Docker environment includes three services:

- **redis**: Redis 7 Alpine - Used for caching, Action Cable (WebSockets), and Sidekiq job queue
- **web**: Rails application server (Puma) - Main web application on port 3000
- **sidekiq**: Background job processor - Handles asynchronous tasks

### Quick Start

#### Initial Setup

Run the automated setup script (first time only):

```bash
bin/docker-setup
```

This script will:
1. Create `.env.development` from `.env.example`
2. Build Docker images
3. Create necessary volumes
4. Start all services
5. Wait for health checks
6. Set up the database

#### Start Development Environment

After initial setup, start the services with:

```bash
bin/docker-dev
```

This will start all services and show live logs. The application will be available at:
- **Web Application**: http://localhost:3000
- **Redis**: localhost:6379

To stop the services, press `Ctrl+C` and run:
```bash
docker-compose down
```

### Common Commands

#### Open Rails Console

```bash
bin/docker-console
```

Access the Rails console inside the Docker container for debugging and testing.

#### Run Tests

```bash
# Run all tests
bin/docker-test

# Run specific test file
bin/docker-test test/controllers/demo_controller_test.rb

# Run specific test directory
bin/docker-test test/models/
```

The test script will automatically start services if they're not running and optionally stop them after tests complete.

#### View Logs

```bash
# View logs from all services
docker-compose logs -f

# View logs from specific service
docker-compose logs -f web
docker-compose logs -f sidekiq
docker-compose logs -f redis

# View last 100 lines
docker-compose logs --tail=100 -f web
```

#### Manage Services

```bash
# Check service status
docker-compose ps

# Restart specific service
docker-compose restart web

# Rebuild images
docker-compose build

# Stop all services
docker-compose down

# Stop and remove volumes (clean slate)
docker-compose down -v
```

#### Execute Commands

```bash
# Run any Rails command
docker-compose exec web rails db:migrate
docker-compose exec web rails routes
docker-compose exec web bundle install

# Run bash inside container
docker-compose exec web bash

# Access Redis CLI
docker-compose exec redis redis-cli
```

### Redis Usage

Redis is configured and ready to use for multiple purposes:

#### 1. Caching

Rails cache is configured to use Redis automatically:

```ruby
# In your Rails code
Rails.cache.write('key', 'value')
Rails.cache.read('key')
Rails.cache.fetch('expensive_operation') do
  # This will be cached in Redis
  perform_expensive_operation
end
```

#### 2. Action Cable (WebSockets)

Redis is used as the Action Cable adapter for real-time features:

```ruby
# config/cable.yml automatically uses REDIS_URL
development:
  adapter: redis
  url: <%= ENV.fetch("REDIS_URL") { "redis://localhost:6379/0" } %>
```

#### 3. Sidekiq (Background Jobs)

Sidekiq uses Redis for job queue management:

```ruby
# Queue a background job
MyWorker.perform_async(arg1, arg2)

# Monitor jobs in Sidekiq web UI (if enabled)
# Or check Redis directly
docker-compose exec redis redis-cli KEYS "sidekiq:*"
```

#### Debugging Redis

```bash
# Connect to Redis CLI
docker-compose exec redis redis-cli

# Inside Redis CLI:
redis-cli> PING                    # Test connection
redis-cli> KEYS *                  # List all keys (use carefully)
redis-cli> GET key_name           # Get a value
redis-cli> MONITOR                # Watch all commands in real-time
redis-cli> INFO                   # Server information
redis-cli> DBSIZE                 # Number of keys
```

### Environment Variables

The Docker environment uses `.env.development` for configuration. Key variables:

| Variable | Description | Default Value |
|----------|-------------|---------------|
| `REDIS_URL` | Redis connection URL | `redis://localhost:6379/0` |
| `RAILS_ENV` | Rails environment mode | `development` |
| `RAILS_MAX_THREADS` | Puma thread count | `5` |
| `RAILS_LOG_LEVEL` | Logging verbosity | `debug` |
| `RAILS_LOG_TO_STDOUT` | Enable stdout logging | `true` |

To modify these values:
1. Copy `.env.example` to `.env.development` (done by `bin/docker-setup`)
2. Edit `.env.development` with your custom values
3. Restart services: `docker-compose restart`

**Note**: For Docker, always use `redis://localhost:6379/0` (service name) not `localhost`.

### Volume Persistence

Data is preserved across container restarts using Docker volumes:

- **redis_data**: Redis database persistence
- **bundle_cache**: Bundler gem cache for faster rebuilds
- **./db**: SQLite database files
- **./log**: Application logs
- **./tmp**: Temporary files and PID files

To completely reset the environment:

```bash
# Stop and remove all volumes
docker-compose down -v

# Run setup again
bin/docker-setup
```

### Troubleshooting

#### Services won't start

```bash
# Check if Docker is running
docker info

# Check service status
docker-compose ps

# View error logs
docker-compose logs
```

#### Port conflicts

If port 3000 or 6379 is already in use:

```bash
# Find process using port 3000
lsof -ti:3000

# Kill the process
kill -9 $(lsof -ti:3000)
```

Or modify `docker-compose.yml` to use different ports:
```yaml
ports:
  - "3001:3000"  # Use port 3001 instead
```

#### Redis connection errors

Check Redis is healthy:

```bash
docker-compose exec redis redis-cli PING
# Should respond: PONG
```

Verify `REDIS_URL` in `.env.development`:
```bash
# For Docker, must use service name:
REDIS_URL=redis://localhost:6379/0

# NOT localhost:
# REDIS_URL=redis://localhost:6379/0  ❌
```

#### Permission errors

If you encounter permission issues with volumes:

```bash
# Fix ownership of local directories
sudo chown -R $(whoami):$(whoami) db log tmp storage

# Or run with sudo (not recommended for long-term)
sudo docker-compose up
```

#### Clean rebuild

If services are behaving unexpectedly:

```bash
# Stop everything
docker-compose down -v

# Remove images
docker-compose rm -f

# Rebuild from scratch
docker-compose build --no-cache

# Run setup again
bin/docker-setup
```

#### Database issues

```bash
# Reset database
docker-compose exec web rails db:reset

# Or manually
docker-compose exec web rails db:drop db:create db:migrate db:seed
```

#### Check health status

All services have health checks configured:

```bash
# View health status
docker inspect rails-example-web | grep -A 10 Health
docker inspect rails-example-redis | grep -A 10 Health
docker inspect rails-example-sidekiq | grep -A 10 Health
```

## Demo Endpoints

### 1. Health Check (Basic Logging)

```bash
curl http://localhost:3000/health
```

With custom correlation ID:
```bash
curl -H "X-Request-ID: my-trace-123" http://localhost:3000/health
```

### 2. External API Call (HttpClientLogger)

```bash
curl http://localhost:3000/users/1
```

Watch logs for:
- Outgoing HTTP request log
- Duration tracking
- Correlation ID propagation

### 3. PII Sanitization

```bash
curl -X POST http://localhost:3000/signup \
  -H "Content-Type: application/json" \
  -d '{"email":"user@example.com","phone":"+81-90-1234-5678","card_number":"4532-1234-5678-9010","name":"Tanaka"}'
```

Watch logs for sanitized values:
- email → [REDACTED-EMAIL]
- phone → [REDACTED-PHONE]
- card_number → [REDACTED-CARD]

### 4. Error Logging

```bash
curl http://localhost:3000/error
```

### 5. Slow Operation (Duration)

```bash
curl http://localhost:3000/slow
```

## Log Output

Logs are JSON formatted with SemanticLogger. Example:

```json
{
  "timestamp": "2026-01-30T10:30:00.000+09:00",
  "level": "info",
  "name": "DemoController",
  "message": "Health check requested",
  "correlation_id": "abc-123-def",
  "application": "rails-example"
}
```

## Features by Endpoint

| Feature | Endpoint |
|---------|----------|
| Correlation ID tracking | All endpoints |
| External API logging | /users/:id |
| PII sanitization | /signup |
| Error logging | /error |
| Duration tracking | /slow, /users/:id |

## Configuration Files

- `config/initializers/logging.rb` - Peraichi::Logging configuration
- `config/initializers/http_client.rb` - Faraday HTTP client with logging
- `config/application.rb` - CorrelationIdMiddleware
- `config/environments/development.rb` - SemanticLogger settings

## Dependencies

- peraichi-logging (local gem)
- rails_semantic_logger
- faraday
