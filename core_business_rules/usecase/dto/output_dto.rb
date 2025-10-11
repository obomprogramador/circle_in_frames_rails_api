# frozen_string_literal: true

module CoreBusinessRules
  module Usecase
    module Dto
      # Output DTOs - Contratos de saída dos use cases
      
      class SquareOutputDto
        attr_reader :id, :center_x, :center_y, :width, :height, :area, 
                    :circles_total_area, :available_area, :area_usage_percentage,
                    :has_space_for_more_circles, :circles, :metrics
        
        def initialize(square:, include_circles: false, include_metrics: false)
          @id = square.id
          @center_x = square.center_x
          @center_y = square.center_y
          @width = square.width
          @height = square.height
          @area = square.area.round(2)
          @circles_total_area = square.circles_total_area.round(2)
          @available_area = square.available_area.round(2)
          @area_usage_percentage = square.area_usage_percentage
          @has_space_for_more_circles = square.has_space_for_circles?
          
          if include_circles
            @circles = square.circles.map { |circle| CircleOutputDto.new(circle: circle) }
          end
          
          if include_metrics
            @metrics = square.circle_metrics
          end
        end
        
        def success?
          true
        end
      end
      
      class CircleOutputDto
        attr_reader :id, :center_x, :center_y, :diameter, :radius, :area
        
        def initialize(circle:)
          @id = circle.id
          @center_x = circle.center_x
          @center_y = circle.center_y
          @diameter = circle.diameter
          @radius = circle.radius
          @area = circle.area.round(2)
        end
        
        def success?
          true
        end
      end
      
      class ErrorOutputDto
        attr_reader :errors, :message
        
        def initialize(errors: [], message: nil)
          @errors = errors.is_a?(Array) ? errors : [errors]
          @message = message
        end
        
        def success?
          false
        end
        
        def add_error(error)
          @errors << error
        end
      end
      
      class ValidationError
        attr_reader :field, :message, :code
        
        def initialize(field:, message:, code: nil)
          @field = field
          @message = message
          @code = code
        end
        
        def to_h
          {
            field: @field,
            message: @message,
            code: @code
          }.compact
        end
      end
      
      class BusinessRuleError
        attr_reader :message, :code, :context
        
        def initialize(message:, code: nil, context: {})
          @message = message
          @code = code
          @context = context
        end
        
        def to_h
          {
            message: @message,
            code: @code,
            context: @context
          }.compact
        end
      end
    end
  end
end