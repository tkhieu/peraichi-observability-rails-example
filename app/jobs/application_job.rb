class ApplicationJob < ActiveJob::Base
  # Use Sidekiq as the queue adapter
  self.queue_adapter = :sidekiq

  # Default queue name (can be overridden in individual jobs)
  queue_as :default

  # Automatically retry jobs that encountered a deadlock
  retry_on ActiveRecord::Deadlocked, wait: 5.seconds, attempts: 3

  # Most jobs are safe to ignore if the underlying records are no longer available
  discard_on ActiveJob::DeserializationError

  # Log job lifecycle with correlation ID tracking
  before_perform do |job|
    correlation_id = Peraichi::Logging::CorrelationId.current_id
    SemanticLogger[self.class.name].info(
      message: "Job starting",
      job_id: job.job_id,
      job_class: job.class.name,
      queue: job.queue_name,
      correlation_id: correlation_id
    )
  end

  after_perform do |job|
    correlation_id = Peraichi::Logging::CorrelationId.current_id
    SemanticLogger[self.class.name].info(
      message: "Job completed",
      job_id: job.job_id,
      job_class: job.class.name,
      queue: job.queue_name,
      correlation_id: correlation_id
    )
  end

  rescue_from(StandardError) do |exception|
    correlation_id = Peraichi::Logging::CorrelationId.current_id
    SemanticLogger[self.class.name].error(
      message: "Job failed with exception",
      exception: exception,
      job_id: job_id,
      job_class: self.class.name,
      correlation_id: correlation_id
    )
    raise exception
  end
end
