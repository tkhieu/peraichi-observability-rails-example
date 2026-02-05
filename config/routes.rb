Rails.application.routes.draw do
  # Demo endpoints for peraichi-logging
  get "health", to: "demo#health"
  get "users/:id", to: "demo#show_user"
  post "signup", to: "demo#signup"
  get "error", to: "demo#error_demo"
  get "slow", to: "demo#slow_operation"
  get "trigger_active_job", to: "demo#trigger_active_job"
  get "trigger_sidekiq_job", to: "demo#trigger_sidekiq_job"

  # Rails default health check
  get "up" => "rails/health#show", as: :rails_health_check
end
