# frozen_string_literal: true

module CleanArchitectureHelper
  extend ActiveSupport::Concern

  private

  def business_facade
    CoreBusinessRules::BusinessFacade
  end

  def render_validation_error(message, field = "base")
    render json: {
      success: false,
      message: message,
      errors: [ { field: field, message: message } ]
    }, status: :unprocessable_content
  end

  def render_internal_error(message)
    Rails.logger.error message
    render json: {
      success: false,
      message: "Internal server error",
      errors: [ { message: "An unexpected error occurred" } ]
    }, status: :internal_server_error
  end

  def render_not_found_error(resource_name = "Resource")
    render json: {
      success: false,
      message: "#{resource_name} not found",
      errors: [ { message: "The requested #{resource_name.downcase} was not found" } ]
    }, status: :not_found
  end
end
