# frozen_string_literal: true

class DemoController < ApplicationController
  # Only set false if you are sure you don't need params wrapping
  # wrap_parameters false

  # GET /health - Basic logging with correlation ID
  def health
    logger.info "Health check requested", source: "demo"
    render json: {
      status: "ok",
      correlation_id: Peraichi::Logging::Current.correlation_id,
      timestamp: Time.current.iso8601
    }
  end

  # GET /users/:id - External API call with HttpClientLogger
  def show_user
    logger.info "Fetching user", user_id: params[:id]

    response = HTTP_CLIENT.get("/users/#{params[:id]}")
    user_data = JSON.parse(response.body)

    logger.info "User fetched successfully", user_id: params[:id]
    render json: user_data
  rescue Faraday::Error => e
    logger.error "Failed to fetch user", error: e.message, user_id: params[:id]
    render json: { error: e.message }, status: :bad_gateway
  end

  # POST /signup - PII sanitization demo
  def signup
    # Log raw params (PII will be sanitized)
    sanitized = Peraichi::Logging::PiiSanitizer.sanitize_hash(params.to_unsafe_h)
    logger.info "Signup attempt", data: sanitized

    # Simulate processing
    render json: {
      message: "Signup processed",
      correlation_id: Peraichi::Logging::Current.correlation_id,
      received: sanitized
    }
  end

  # GET /error - Error logging scenario
  def error_demo
    logger.warn "About to raise an error"
    raise StandardError, "Demo error for logging test"
  rescue StandardError => e
    logger.error "Caught demo error",
                 error_class: e.class.name,
                 error_message: e.message
    render json: {
      error: e.message,
      correlation_id: Peraichi::Logging::Current.correlation_id
    }, status: :internal_server_error
  end

  # GET /slow - Duration tracking demo
  def slow_operation
    logger.info "Starting slow operation"

    start_time = Time.current
    sleep(rand(0.5..1.5)) # Simulate slow operation
    duration_ms = ((Time.current - start_time) * 1000).round

    logger.info "Slow operation completed", duration_ms: duration_ms

    ::HardJob.perform_async("task_for_#{params[:id]}")

    render json: {
      message: "Slow operation completed",
      duration_ms: duration_ms,
      correlation_id: Peraichi::Logging::Current.correlation_id
    }
  end

  # GET /trigger_active_job - Duration tracking demo
  def trigger_active_job
    logger.info "Starting trigger_active_job operation"

    ::TweetNotifierJob.perform_later("Notify for user #{params[:email]}")

    render json: {
      message: "Active job triggered",
      correlation_id: Peraichi::Logging::Current.correlation_id
    }
  end

  # GET /trigger_sidekiq_job - Duration tracking demo
  def trigger_sidekiq_job
    logger.info "Starting trigger_sidekiq_job operation"

    ::HardJob.perform_async("Task for: #{params[:email]}")

    render json: {
      message: "Sidekiq job triggered",
      correlation_id: Peraichi::Logging::Current.correlation_id
    }
  end
end
