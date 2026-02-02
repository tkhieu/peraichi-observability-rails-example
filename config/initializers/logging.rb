# frozen_string_literal: true

# Configure Peraichi Logging
Peraichi::Logging.configure do |config|
  config.application_name = "rails-example"
  config.log_level = :debug

  # Enable X-Ray (opt-in via environment variable)
  config.otel_enabled = ENV.fetch('OTEL_SDK_DISABLED', 'false') != 'true'
  # Optional: X-Ray compatibility
  config.otel_xray_compatible = true
end

# Configure SemanticLogger for JSON output
Peraichi::Logging::SemanticLoggerConfig.configure
