# frozen_string_literal: true

require_relative '../entity/square'
require_relative '../entity/circle'
require_relative 'dto/input_dto'
require_relative 'dto/output_dto'

module CoreBusinessRules
  module Usecase
    class SquareManagementUsecase
      def initialize(square_repository:, circle_repository:)
        @square_repository = square_repository
        @circle_repository = circle_repository
      end
      
      def create_square(input_dto)
        return create_validation_error("Invalid input") unless valid_input?(input_dto, Dto::CreateSquareInputDto)
        
        begin
          square = build_square_entity(input_dto)
          
          overlap_result = check_square_overlaps(square)
          return overlap_result if overlap_result
          
          saved_square = @square_repository.save(square)
          
          circles_result = process_circles_creation(saved_square, input_dto.circles)
          return circles_result unless circles_result.nil?
          
          final_square = @square_repository.find_by_id(saved_square.id)
          
          create_success_response(final_square)
          
        rescue ArgumentError => e
          create_validation_error(e.message)
        rescue StandardError => e
          create_error("Failed to create square: #{e.message}")
        end
      end
      
      def get_square(input_dto)
        return create_validation_error("Invalid input") unless valid_input?(input_dto, Dto::GetSquareInputDto)
        
        begin
          square = @square_repository.find_by_id(input_dto.id)
          return create_error("Square not found", "SQUARE_NOT_FOUND") unless square
          
          # Retornar com métricas detalhadas conforme especificação
          create_success_response(square, include_metrics: true)
          
        rescue StandardError => e
          create_error("Failed to retrieve square: #{e.message}")
        end
      end
      
      def delete_square(input_dto)
        return create_validation_error("Invalid input") unless valid_input?(input_dto, Dto::DeleteSquareInputDto)
        
        begin
          # Verificar se quadrado existe
          square = @square_repository.find_by_id(input_dto.id)
          return create_error("Square not found", "SQUARE_NOT_FOUND") unless square
          
          # Regra de negócio: não pode deletar quadrado com círculos
          if @square_repository.has_circles?(input_dto.id)
            return create_business_rule_error(
              "Cannot delete square with associated circles",
              "SQUARE_HAS_CIRCLES"
            )
          end
          
          # Deletar quadrado
          @square_repository.delete(input_dto.id)
          
          create_success_response(square)
          
        rescue StandardError => e
          create_error("Failed to delete square: #{e.message}")
        end
      end
      
      private
      
      # Métodos auxiliares para refatoração de complexidade
      def valid_input?(input_dto, expected_class)
        input_dto.is_a?(expected_class)
      end
      
      def build_square_entity(input_dto)
        Entity::Square.new(
          center_x: input_dto.center_x,
          center_y: input_dto.center_y,
          width: input_dto.width,
          height: input_dto.height
        )
      end
      
      def check_square_overlaps(square)
        overlapping_squares = @square_repository.find_overlapping_squares(square)
        return nil unless overlapping_squares.any?
        
        create_business_rule_error(
          "Square overlaps with existing squares",
          "SQUARE_OVERLAP",
          { overlapping_count: overlapping_squares.count }
        )
      end
      
      def process_circles_creation(saved_square, circles_data)
        return nil if circles_data.empty?
        
        circles_data.each do |circle_data|
          circle_result = create_circle_for_square(saved_square, circle_data)
          return circle_result unless circle_result.success?
        end
        
        nil # Sucesso
      end
      
      def create_success_response(square, include_metrics: false)
        Dto::SquareOutputDto.new(
          square: square, 
          include_circles: true, 
          include_metrics: include_metrics
        )
      end
      
      def create_circle_for_square(square, circle_data)
        circle = Entity::Circle.new(
          center_x: circle_data[:center_x] || circle_data['center_x'],
          center_y: circle_data[:center_y] || circle_data['center_y'],
          diameter: circle_data[:diameter] || circle_data['diameter']
        )
        
        # Validar se círculo cabe no quadrado
        unless square.can_fit_circle?(circle)
          return create_business_rule_error(
            "Circle doesn't fit within square boundaries or collides with existing circles",
            "CIRCLE_DOES_NOT_FIT"
          )
        end
        
        # Adicionar círculo ao quadrado (validação de domínio)
        square.add_circle(circle)
        
        # Persistir círculo
        saved_circle = @circle_repository.save(circle, square.id)
        
        Dto::CircleOutputDto.new(circle: saved_circle)
      end
      
      def create_validation_error(message, field = "base")
        error = Dto::ValidationError.new(field: field, message: message)
        Dto::ErrorOutputDto.new(errors: [error], message: message)
      end
      
      def create_business_rule_error(message, code = nil, context = {})
        error = Dto::BusinessRuleError.new(message: message, code: code, context: context)
        Dto::ErrorOutputDto.new(errors: [error], message: message)
      end
      
      def create_error(message, code = nil)
        if code
          error = Dto::BusinessRuleError.new(message: message, code: code)
          Dto::ErrorOutputDto.new(errors: [error], message: message)
        else
          Dto::ErrorOutputDto.new(message: message)
        end
      end
    end
  end
end