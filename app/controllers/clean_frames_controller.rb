# frozen_string_literal: true

class CleanFramesController < ApplicationController
  include CleanArchitectureHelper
  
  # POST /clean_frames
  def create
    input_dto = create_square_input_dto(frame_params)
    return render_validation_error("Invalid input parameters") unless input_dto
    
    result = business_facade.square_management.create_square(input_dto)
    resp_presentation = business_facade.rest_output_adapter.format_square_response(result, status: :created)
    
    render resp_presentation
  rescue StandardError => e
    render_internal_error("Failed to create square: #{e.message}")
  end

  # GET /clean_frames/:id
  def show
    input_dto = CoreBusinessRules::Usecase::Dto::GetSquareInputDto.new(id: params[:id])
    
    result = business_facade.square_management.get_square(input_dto)
    resp_presentation = business_facade.rest_output_adapter.format_square_response(result)
    
    render resp_presentation
  rescue StandardError => e
    render_internal_error("Failed to retrieve square: #{e.message}")
  end

  # DELETE /clean_frames/:id
  def destroy
    input_dto = CoreBusinessRules::Usecase::Dto::DeleteSquareInputDto.new(id: params[:id])
    
    result = business_facade.square_management.delete_square(input_dto)
    
    if result.success?
      head :no_content
    else
      resp_presentation = business_facade.rest_output_adapter.format_square_response(result)
      render resp_presentation
    end
  rescue StandardError => e
    render_internal_error("Failed to delete square: #{e.message}")
  end

  private

  def frame_params
    params.require(:frame).permit(:center_x, :center_y, :width, :height, circles: [:center_x, :center_y, :diameter])
  end

  def create_square_input_dto(params)
    circles_data = params[:circles] || []
    
    CoreBusinessRules::Usecase::Dto::CreateSquareInputDto.new(
      center_x: params[:center_x],
      center_y: params[:center_y],
      width: params[:width],
      height: params[:height],
      circles: circles_data
    )
  rescue ArgumentError => e
    Rails.logger.error "Invalid input parameters: #{e.message}"
    nil
  end

  def business_facade
    CoreBusinessRules::BusinessFacade
  end

  def render_validation_error(message)
    render json: {
      success: false,
      message: message,
      errors: [{ field: "base", message: message }]
    }, status: :unprocessable_content
  end

  def render_internal_error(message)
    Rails.logger.error message
    render json: {
      success: false,
      message: "Internal server error",
      errors: [{ message: "An unexpected error occurred" }]
    }, status: :internal_server_error
  end
end