# frozen_string_literal: true

class CleanCirclesController < ApplicationController
  include CleanArchitectureHelper
  
  # POST /clean_circles
  def create
    input_dto = create_circle_input_dto(circle_params)
    return render_validation_error("Invalid input parameters") unless input_dto
    
    result = business_facade.circle_management.create_circle(input_dto)
    resp_presentation = business_facade.rest_output_adapter.format_circle_response(result, status: :created)
    
    render resp_presentation
  rescue StandardError => e
    render_internal_error("Failed to create circle: #{e.message}")
  end

  # GET /clean_circles/:id
  def show
    result = business_facade.circle_management.get_circle(params[:id])
    resp_presentation = business_facade.rest_output_adapter.format_circle_response(result)
    
    render resp_presentation
  rescue StandardError => e
    render_internal_error("Failed to retrieve circle: #{e.message}")
  end

  # PUT /clean_circles/:id
  def update
    input_dto = update_circle_input_dto(params[:id], circle_update_params)
    return render_validation_error("Invalid input parameters") unless input_dto
    
    result = business_facade.circle_management.update_circle(input_dto)
    resp_presentation = business_facade.rest_output_adapter.format_circle_response(result)
    
    render resp_presentation
  rescue StandardError => e
    render_internal_error("Failed to update circle: #{e.message}")
  end

  # DELETE /clean_circles/:id
  def destroy
    result = business_facade.circle_management.delete_circle(params[:id])
    
    if result.success?
      head :no_content
    else
      resp_presentation = business_facade.rest_output_adapter.format_circle_response(result)
      render resp_presentation
    end
  rescue StandardError => e
    render_internal_error("Failed to delete circle: #{e.message}")
  end

  # GET /clean_circles - Lista círculos com filtros (conforme especificação)
  # GET /frames/:frame_id/circles - Lista círculos de um frame específico
  def index
    # Se chamado via /frames/:frame_id/circles
    if params[:clean_frame_id].present?
      result = business_facade.circle_management.list_circles_by_square(params[:clean_frame_id])
      
      # Verificar se result é um ErrorOutputDto
      if result.respond_to?(:success?) && !result.success?
        resp_presentation = business_facade.rest_output_adapter.format_circle_response(result)
      else
        resp_presentation = business_facade.rest_output_adapter.format_circle_list_response(result)
      end
      
      render resp_presentation
      return
    end
    
    # Se chamado via /clean_circles com filtros (implementa especificação original)
    input_dto = create_circle_filter_dto
    return render_validation_error("Invalid filter parameters") unless input_dto
    
    result = business_facade.circle_management.list_circles_with_filters(input_dto)
    resp_presentation = business_facade.rest_output_adapter.format_circle_list_response(result)
    
    render resp_presentation
  rescue StandardError => e
    render_internal_error("Failed to list circles: #{e.message}")
  end

  private

  def circle_params
    params.require(:circle).permit(:frame_id, :center_x, :center_y, :diameter)
  end

  def circle_update_params
    params.require(:circle).permit(:center_x, :center_y, :diameter)
  end

  def create_circle_input_dto(params)
    # frame_id pode vir dos parâmetros do círculo ou da rota (clean_frame_id)
    frame_id = params[:frame_id] || 
                params[:clean_frame_id] || 
                request.path_parameters[:clean_frame_id] ||
                request.env['action_dispatch.request.path_parameters'][:clean_frame_id]
    
    CoreBusinessRules::Usecase::Dto::CreateCircleInputDto.new(
      square_id: frame_id,
      center_x: params[:center_x],
      center_y: params[:center_y],
      diameter: params[:diameter]
    )
  rescue ArgumentError => e
    Rails.logger.error "Invalid input parameters: #{e.message}"
    nil
  end

  def create_circle_filter_dto
    CoreBusinessRules::Usecase::Dto::CircleFilterInputDto.new(
      center_x: params[:center_x],
      center_y: params[:center_y],
      radius: params[:radius],
      frame_id: params[:frame_id]
    )
  rescue ArgumentError => e
    Rails.logger.error "Invalid filter parameters: #{e.message}"
    nil
  end

  def update_circle_input_dto(id, params)
    CoreBusinessRules::Usecase::Dto::UpdateCircleInputDto.new(
      id: id,
      center_x: params[:center_x],
      center_y: params[:center_y],
      diameter: params[:diameter]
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