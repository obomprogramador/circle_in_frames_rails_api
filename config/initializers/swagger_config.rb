# frozen_string_literal: true

# Swagger Documentation Configuration

# This initializer sets up additional configurations for API documentation
Rails.application.configure do
  # Enable CORS for Swagger UI if needed
  config.middleware.insert_before 0, Rack::Cors do
    allow do
      origins "*"
      resource "/api-docs/*",
               headers: :any,
               methods: [ :get, :post, :options ]
    end
  end if Rails.env.development?
end

# Custom route for swagger documentation
Rails.application.routes.append do
  # Redirect common documentation paths to Swagger UI
  get "/swagger", to: redirect("/api-docs")
  get "/docs", to: redirect("/api-docs")
  get "/documentation", to: redirect("/api-docs")

  # API spec endpoint for external tools (Postman, etc.)
  get "/api/v1/swagger.yaml", to: proc {
    yaml_content = File.read(Rails.root.join("swagger/v1/swagger.yaml"))
    [ 200, { "Content-Type" => "application/x-yaml" }, [ yaml_content ] ]
  }

  get "/api/v1/swagger.json", to: proc {
    require "yaml"
    require "json"
    yaml_content = File.read(Rails.root.join("swagger/v1/swagger.yaml"))
    json_content = YAML.load(yaml_content).to_json
    [ 200, { "Content-Type" => "application/json" }, [ json_content ] ]
  }
end
