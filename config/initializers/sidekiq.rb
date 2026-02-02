# frozen_string_literal: true

# Sidekiq Configuration
# https://github.com/sidekiq/sidekiq/wiki/Advanced-Options

# Middleware for correlation ID tracking
class SidekiqCorrelationMiddleware
  def call(_worker, job, _queue)
    # Extract correlation ID from job or current context
    correlation_id = job['correlation_id'] || Peraichi::Logging::CorrelationId.current_id

    # Set correlation ID in job metadata
    job['correlation_id'] = correlation_id

    # Execute job with correlation ID context
    Peraichi::Logging::CorrelationId.with_correlation_id(correlation_id) do
      SemanticLogger.tagged(correlation_id: correlation_id) do
        yield
      end
    end
  end
end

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
    chain.add SidekiqCorrelationMiddleware
  end
end

Sidekiq.configure_client do |config|
  # Redis connection pool for client (Rails app)
  config.redis = {
    url: redis_url,
    namespace: 'sidekiq',
    network_timeout: 5,
    pool_timeout: 5
  }

  # Configure client middleware for correlation ID propagation
  config.client_middleware do |chain|
    chain.add SidekiqCorrelationMiddleware
  end
end

# Job error handler with structured logging
Sidekiq.configure_server do |config|
  config.error_handlers << lambda do |exception, context|
    correlation_id = context[:job]['correlation_id'] rescue nil

    SemanticLogger['Sidekiq'].error(
      message: 'Job failed',
      exception: exception,
      correlation_id: correlation_id,
      job_class: context[:job]['class'],
      job_id: context[:job]['jid'],
      queue: context[:job]['queue'],
      retry_count: context[:job]['retry_count']
    )
  end
end
