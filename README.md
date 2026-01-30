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
