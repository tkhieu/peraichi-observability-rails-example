# frozen_string_literal: true

# Configure Peraichi Logging
Peraichi::Logging.configure do |config|
  config.application_name = "rails-example"
  config.log_level = :debug
end

# Configure SemanticLogger for JSON output
Peraichi::Logging::SemanticLoggerConfig.configure
