# frozen_string_literal: true

module CoreBusinessRules
  module Entity
    class Circle
      attr_reader :id, :center_x, :center_y, :diameter, :square_id
      
      def initialize(id: nil, center_x:, center_y:, diameter:, square_id: nil)
        @id = id
        @center_x = center_x.to_f
        @center_y = center_y.to_f
        @diameter = diameter.to_f
        @square_id = square_id
        
        validate_attributes
      end
      
      # Alias para compatibilidade com ActiveRecord
      def frame_id
        @square_id
      end
      
      def radius
        @diameter / 2.0
      end
      
      def area
        Math::PI * (radius**2)
      end
      
      def self.area_for_diameter(diameter)
        radius = diameter / 2.0
        Math::PI * (radius**2)
      end
      
      def distance_to(other_circle)
        raise ArgumentError, "Argument must be a Circle" unless other_circle.is_a?(Circle)
        
        Math.sqrt(
          (@center_x - other_circle.center_x)**2 +
          (@center_y - other_circle.center_y)**2
        )
      end
      
      def collides_with?(other_circle)
        return false unless other_circle.is_a?(Circle)
        
        distance = distance_to(other_circle)
        min_distance = radius + other_circle.radius
        
        distance <= min_distance
      end
      
      def touches?(other_circle)
        return false unless other_circle.is_a?(Circle)
        
        distance = distance_to(other_circle)
        min_distance = radius + other_circle.radius
        
        (distance - min_distance).abs < 0.001 # Tolerância para ponto flutuante
      end
      
      def fits_within_square?(square)
        return false unless square.respond_to?(:left_edge)
        
        @center_x - radius >= square.left_edge &&
          @center_x + radius <= square.right_edge &&
          @center_y - radius >= square.bottom_edge &&
          @center_y + radius <= square.top_edge
      end
      
      def ==(other)
        return false unless other.is_a?(Circle)
        
        id == other.id &&
          center_x == other.center_x &&
          center_y == other.center_y &&
          diameter == other.diameter
      end
      
      def to_h
        {
          id: @id,
          center_x: @center_x,
          center_y: @center_y,
          diameter: @diameter,
          radius: radius,
          area: area.round(2)
        }
      end
      
      private
      
      def validate_attributes
        raise ArgumentError, "center_x must be a number" unless @center_x.is_a?(Numeric)
        raise ArgumentError, "center_y must be a number" unless @center_y.is_a?(Numeric)
        raise ArgumentError, "diameter must be greater than 0" unless @diameter > 0
      end
    end
  end
end