# frozen_string_literal: true

require_relative '../../usecase/dto/output_dto'

module CoreBusinessRules
  module Adapter
    module Output
      class RestApiPresentationOutput
        def self.format_frame_response(output_dto, status: :ok)
          if output_dto.success?
            format_frame_success_response(output_dto, status)
          else
            format_error_response(output_dto)
          end
        end
        

        
        def self.format_circle_response(output_dto, status: :ok)
          if output_dto.success?
            format_circle_success_response(output_dto, status)
          else
            format_error_response(output_dto)
          end
        end
        
        def self.format_circle_list_response(result, status: :ok)
          if result[:success]
            {
              json: {
                success: true,
                data: {
                  circles: result[:circles].map { |circle_dto| format_circle_data(circle_dto) },
                  count: result[:count]
                }
              },
              status: status
            }
          else
            format_error_response(result)
          end
        end
        
        private
        
        def self.format_frame_success_response(output_dto, status)
          {
            json: {
              success: true,
              data: format_frame_data(output_dto)
            },
            status: status
          }
        end
        

        
        def self.format_circle_success_response(output_dto, status)
          {
            json: {
              success: true,
              data: format_circle_data(output_dto)
            },
            status: status
          }
        end
        
        def self.format_frame_data(output_dto)
          data = {
            id: output_dto.id,
            center_x: output_dto.center_x,
            center_y: output_dto.center_y,
            width: output_dto.width,
            height: output_dto.height,
            area: output_dto.area,
            circles_total_area: output_dto.circles_total_area,
            available_area: output_dto.available_area,
            area_usage_percentage: output_dto.area_usage_percentage,
            has_space_for_more_circles: output_dto.has_space_for_more_circles,
            circles_count: output_dto.circles ? output_dto.circles.count : 0
          }
          
          if output_dto.circles
            data[:circles] = output_dto.circles.map { |circle_dto| format_circle_data(circle_dto) }
          end
          
          data
        end
        

        
        def self.format_circle_data(circle_dto)
          {
            id: circle_dto.id,
            center_x: circle_dto.center_x,
            center_y: circle_dto.center_y,
            diameter: circle_dto.diameter,
            radius: circle_dto.radius,
            area: circle_dto.area
          }
        end
        
        def self.format_error_response(output_dto)
          {
            json: {
              success: false,
              message: output_dto.message,
              errors: format_errors(output_dto.errors)
            },
            status: determine_http_status(output_dto.errors)
          }
        end
        
        def self.format_errors(errors)
          return [] unless errors
          
          errors.map do |error|
            if error.respond_to?(:to_h)
              error.to_h
            elsif error.respond_to?(:field) && error.respond_to?(:message)
              { field: error.field, message: error.message }
            else
              { message: error.to_s }
            end
          end
        end
        
        def self.determine_http_status(errors)
          return :unprocessable_content if errors.any? { |e| e.respond_to?(:field) }
          return :not_found if errors.any? { |e| 
            (e.respond_to?(:code) && (e.code&.include?("NOT_FOUND") || e.code == "FRAME_NOT_FOUND" || e.code == "CIRCLE_NOT_FOUND")) ||
            (e.respond_to?(:message) && (e.message&.include?("not found") || e.message&.include?("Frame not found") || e.message&.include?("Circle not found")))
          }
          
          :unprocessable_content
        end
      end
    end
  end
end
