# frozen_string_literal: true

module CoreBusinessRules
  module Entity
    class Square
      # Business Rule Constants
      MAX_AREA_USAGE_PERCENTAGE = 90.0
      SPACE_CHECK_THRESHOLD = 85.0
      DEFAULT_MIN_CIRCLE_DIAMETER = 10.0
      PERCENTAGE_PRECISION = 2
      
      attr_reader :id, :center_x, :center_y, :width, :height, :circles
      
      def initialize(id: nil, center_x:, center_y:, width:, height:, circles: [])
        @id = id
        @center_x = center_x.to_f
        @center_y = center_y.to_f
        @width = width.to_f
        @height = height.to_f
        @circles = circles || []
        
        validate_attributes
      end
      
      def area
        @width * @height
      end
      
      def circles_total_area
        @circles.sum(&:area)
      end
      
      def available_area
        area - circles_total_area
      end
      
      def area_usage_percentage
        return 0.0 if area.zero?
        
        (circles_total_area / area * 100).round(PERCENTAGE_PRECISION)
      end
      
      def has_space_for_circles?(min_diameter = DEFAULT_MIN_CIRCLE_DIAMETER)
        min_circle_area = Circle.area_for_diameter(min_diameter)
        available_area >= min_circle_area && area_usage_percentage < SPACE_CHECK_THRESHOLD
      end
      
      def can_fit_circle?(circle)
        return false unless circle.is_a?(Circle)
        
        # Verifica se o círculo cabe dentro do quadrado
        fits_geometrically = circle_fits_within_bounds?(circle)
        
        # Verifica se não toca em outros círculos
        no_collision = !collides_with_existing_circles?(circle)
        
        # Verifica capacidade de área (máximo 90%)
        within_area_limit = within_area_capacity?(circle)
        
        fits_geometrically && no_collision && within_area_limit
      end
      
      def add_circle(circle)
        raise ArgumentError, "Circle must be a Circle entity" unless circle.is_a?(Circle)
        raise InvalidOperationError, "Circle doesn't fit in this square" unless can_fit_circle?(circle)
        
        @circles << circle
        circle
      end
      
      def remove_circle(circle_id)
        @circles.reject! { |circle| circle.id == circle_id }
      end
      
      def left_edge
        @center_x - (@width / 2)
      end
      
      def right_edge
        @center_x + (@width / 2)
      end
      
      def top_edge
        @center_y + (@height / 2)
      end
      
      def bottom_edge
        @center_y - (@height / 2)
      end
      
      def overlaps_with?(other_square)
        return false unless other_square.is_a?(Square)
        
        !(right_edge < other_square.left_edge ||
          other_square.right_edge < left_edge ||
          top_edge < other_square.bottom_edge ||
          other_square.top_edge < bottom_edge)
      end
      
      def circle_metrics
        return default_metrics if @circles.empty?
        
        {
          total_circles: @circles.count,
          circles_list: @circles.map { |circle| 
            {
              id: circle.id,
              center: { x: circle.center_x, y: circle.center_y },
              diameter: circle.diameter,
              radius: circle.diameter / 2.0,
              area: circle.area
            }
          },
          spatial_analysis: {
            extreme_positions: {
              northernmost_circle_id: @circles.max_by(&:center_y)&.id,
              southernmost_circle_id: @circles.min_by(&:center_y)&.id,
              westernmost_circle_id: @circles.min_by(&:center_x)&.id,
              easternmost_circle_id: @circles.max_by(&:center_x)&.id
            },
            collision_status: {
              circles_touching: false, # Regra de negócio: círculos nunca se tocam
              safe_spacing: true
            }
          },
          total_area: circles_total_area,
          available_area: available_area,
          area_usage_percentage: area_usage_percentage,
          has_space: has_space_for_circles?
        }
      end
      
      def ==(other)
        return false unless other.is_a?(Square)
        
        id == other.id &&
          center_x == other.center_x &&
          center_y == other.center_y &&
          width == other.width &&
          height == other.height
      end
      
      private
      
      def validate_attributes
        raise ArgumentError, "center_x must be a number" unless @center_x.is_a?(Numeric)
        raise ArgumentError, "center_y must be a number" unless @center_y.is_a?(Numeric)
        raise ArgumentError, "width must be greater than 0" unless @width > 0
        raise ArgumentError, "height must be greater than 0" unless @height > 0
      end
      
      def circle_fits_within_bounds?(circle)
        r = circle.radius
        
        circle.center_x - r >= left_edge &&
          circle.center_x + r <= right_edge &&
          circle.center_y - r >= bottom_edge &&
          circle.center_y + r <= top_edge
      end
      
      def collides_with_existing_circles?(new_circle)
        @circles.any? do |existing_circle|
          distance = Math.sqrt(
            (new_circle.center_x - existing_circle.center_x)**2 +
            (new_circle.center_y - existing_circle.center_y)**2
          )
          
          min_distance = new_circle.radius + existing_circle.radius
          distance <= min_distance
        end
      end
      
      def within_area_capacity?(new_circle)
        total_area_after = circles_total_area + new_circle.area
        max_allowed_area = area * (MAX_AREA_USAGE_PERCENTAGE / 100.0)
        
        total_area_after <= max_allowed_area
      end
      
      def default_metrics
        {
          total_circles: 0,
          circles_list: [],
          spatial_analysis: {
            extreme_positions: {
              northernmost_circle_id: nil,
              southernmost_circle_id: nil,
              westernmost_circle_id: nil,
              easternmost_circle_id: nil
            },
            collision_status: {
              circles_touching: false,
              safe_spacing: true
            }
          },
          total_area: 0.0,
          available_area: area,
          area_usage_percentage: 0.0,
          has_space: true
        }
      end
    end
    
    class InvalidOperationError < StandardError; end
  end
end