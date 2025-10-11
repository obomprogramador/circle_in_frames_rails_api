# frozen_string_literal: true

module CoreBusinessRules
  module Usecase
    module Dto
      # Input DTOs - Contratos de entrada para use cases
      
      class CreateSquareInputDto
        attr_reader :center_x, :center_y, :width, :height, :circles
        
        def initialize(center_x:, center_y:, width:, height:, circles: [])
          @center_x = center_x
          @center_y = center_y
          @width = width
          @height = height
          @circles = circles || []
          
          validate!
        end
        
        private
        
        def validate!
          raise ArgumentError, "center_x is required" if @center_x.nil?
          raise ArgumentError, "center_y is required" if @center_y.nil?
          raise ArgumentError, "width is required" if @width.nil?
          raise ArgumentError, "height is required" if @height.nil?
          raise ArgumentError, "width must be greater than 0" unless @width.to_f > 0
          raise ArgumentError, "height must be greater than 0" unless @height.to_f > 0
        end
      end
      
      class CreateCircleInputDto
        attr_reader :square_id, :center_x, :center_y, :diameter
        
        def initialize(square_id:, center_x:, center_y:, diameter:)
          @square_id = square_id
          @center_x = center_x
          @center_y = center_y
          @diameter = diameter
          
          validate!
        end
        
        private
        
        def validate!
          raise ArgumentError, "square_id is required" if @square_id.nil?
          raise ArgumentError, "center_x is required" if @center_x.nil?
          raise ArgumentError, "center_y is required" if @center_y.nil?
          raise ArgumentError, "diameter is required" if @diameter.nil?
          raise ArgumentError, "diameter must be greater than 0" unless @diameter.to_f > 0
        end
      end
      
      class GetSquareInputDto
        attr_reader :id
        
        def initialize(id:)
          @id = id
          validate!
        end
        
        private
        
        def validate!
          raise ArgumentError, "id is required" if @id.nil?
        end
      end
      
      class DeleteSquareInputDto
        attr_reader :id
        
        def initialize(id:)
          @id = id
          validate!
        end
        
        private
        
        def validate!
          raise ArgumentError, "id is required" if @id.nil?
        end
      end
      
      class UpdateCircleInputDto
        attr_reader :id, :center_x, :center_y, :diameter
        
        def initialize(id:, center_x: nil, center_y: nil, diameter: nil)
          @id = id
          @center_x = center_x
          @center_y = center_y
          @diameter = diameter
          
          validate!
        end
        
        private
        
        def validate!
          raise ArgumentError, "id is required" if @id.nil?
          raise ArgumentError, "diameter must be greater than 0" if @diameter && @diameter.to_f <= 0
        end
      end
      
      class CircleFilterInputDto
        attr_reader :center_x, :center_y, :radius, :frame_id
        
        def initialize(center_x: nil, center_y: nil, radius: nil, frame_id: nil)
          @center_x = center_x&.to_f
          @center_y = center_y&.to_f
          @radius = radius&.to_f
          @frame_id = frame_id
          
          validate!
        end
        
        def has_spatial_filter?
          [@center_x, @center_y, @radius].all? { |value| !value.nil? }
        end
        
        def has_frame_filter?
          !@frame_id.nil?
        end
        
        private
        
        def validate!
          # Se filtro espacial está parcialmente preenchido, todos os campos são obrigatórios
          if (@center_x || @center_y || @radius) && !(@center_x && @center_y && @radius)
            raise ArgumentError, "center_x, center_y and radius must all be provided for spatial filtering"
          end
          
          raise ArgumentError, "radius must be greater than 0" if @radius && @radius <= 0
        end
      end
    end
  end
end