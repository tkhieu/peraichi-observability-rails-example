# frozen_string_literal: true

# Sidekiq Configuration
# https://github.com/sidekiq/sidekiq/wiki/Advanced-Options

require "peraichi/logging/sidekiq"
require "active_job/queue_adapters/sidekiq_adapter"

# Redis connection configuration
redis_url = ENV.fetch('REDIS_URL', 'redis://localhost:6379/1')

Sidekiq.configure_server do |config|
  # Redis connection pool for server
  config.redis = {
    url: redis_url,
    network_timeout: 5,
    pool_timeout: 5
  }

  # Configure logging to work with SemanticLogger
  config.logger = SemanticLogger['Sidekiq']
  config.logger.level = :info

  # Enable job lifecycle logging with correlation ID
  config.on(:startup) do
    SemanticLogger['Sidekiq'].info('Sidekiq server started')
  end

  config.on(:shutdown) do
    SemanticLogger['Sidekiq'].info('Sidekiq server shutting down')
  end

  # Log job lifecycle events with correlation tracking
  config.server_middleware do |chain|
    # Remove Sidekiq's default JobLogger to prevent text format logs
    # This allows SemanticLogger to handle all logging in JSON format
    chain.remove(Sidekiq::JobLogger) if defined?(Sidekiq::JobLogger)

    # Add trace context middleware for X-Ray distributed tracing
    chain.add Peraichi::Logging::Sidekiq::ServerMiddleware
  end
end

Sidekiq.configure_client do |config|
  # Redis connection pool for client (Rails app)
  config.redis = {
    url: redis_url,
    network_timeout: 5,
    pool_timeout: 5
  }

  # Configure client middleware for correlation ID propagation
  config.client_middleware do |chain|
    chain.add Peraichi::Logging::Sidekiq::ClientMiddleware
  end
end

# Job error handler with structured logging
# Sidekiq 8.x error handlers receive 3 arguments: (exception, context_hash, config)
Sidekiq.configure_server do |config|
  config.error_handlers << lambda do |exception, ctx_hash, _config = nil|
    # ctx_hash includes { job:, jobstr: } in Sidekiq 8.x
    job = ctx_hash[:job] || {}
    correlation_id = job['correlation_id']

    SemanticLogger['Sidekiq'].error(
      message: 'Job failed',
      exception: exception,
      correlation_id: correlation_id,
      job_class: job['class'],
      job_id: job['jid'],
      queue: job['queue'],
      retry_count: job['retry_count']
    )
  end
end
