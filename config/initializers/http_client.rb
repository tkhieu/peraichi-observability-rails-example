# frozen_string_literal: true

# HTTP Client with Peraichi Logging middleware
# Used for demo endpoints that call external APIs
HTTP_CLIENT = Faraday.new(url: "https://jsonplaceholder.typicode.com") do |f|
  f.use Peraichi::Logging::HttpClientLogger,
        log_headers: false,
        log_bodies: true
  f.adapter Faraday.default_adapter
end
