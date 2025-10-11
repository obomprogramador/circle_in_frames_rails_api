# frozen_string_literal: true

require_relative '../entity/circle'
require_relative 'dto/input_dto'
require_relative 'dto/output_dto'

module CoreBusinessRules
  module Usecase
    class CircleManagementUsecase
      # Business Rule Constants
      DEFAULT_SEARCH_RADIUS = 50.0
      
      def initialize(square_repository:, circle_repository:)
        @square_repository = square_repository
        @circle_repository = circle_repository
      end
      
      def create_circle(input_dto)
        return create_validation_error("Invalid input") unless input_dto.is_a?(Dto::CreateCircleInputDto)
        
        begin
          # Verificar se quadrado existe
          square = @square_repository.find_by_id(input_dto.square_id)
          return create_error("Square not found", "SQUARE_NOT_FOUND") unless square
          
          # Criar entidade círculo
          circle = Entity::Circle.new(
            center_x: input_dto.center_x,
            center_y: input_dto.center_y,
            diameter: input_dto.diameter
          )
          
          # Aplicar regras de negócio
          validation_result = validate_circle_for_square(circle, square)
          return validation_result unless validation_result.success?
          
          # Adicionar círculo ao quadrado
          square.add_circle(circle)
          
          # Persistir círculo
          saved_circle = @circle_repository.save(circle, square.id)
          
          Dto::CircleOutputDto.new(circle: saved_circle)
          
        rescue ArgumentError => e
          create_validation_error(e.message)
        rescue Entity::InvalidOperationError => e
          create_business_rule_error(e.message, "INVALID_CIRCLE_OPERATION")
        rescue StandardError => e
          create_error("Failed to create circle: #{e.message}")
        end
      end
      
      def get_circle(id)
        begin
          circle = @circle_repository.find_by_id(id)
          return create_error("Circle not found", "CIRCLE_NOT_FOUND") unless circle
          
          Dto::CircleOutputDto.new(circle: circle)
          
        rescue StandardError => e
          create_error("Failed to retrieve circle: #{e.message}")
        end
      end
      
      def delete_circle(id)
        begin
          circle = @circle_repository.find_by_id(id)
          return create_error("Circle not found", "CIRCLE_NOT_FOUND") unless circle
          
          @circle_repository.delete(id)
          
          Dto::CircleOutputDto.new(circle: circle)
          
        rescue StandardError => e
          create_error("Failed to delete circle: #{e.message}")
        end
      end
      
      def list_circles_by_square(square_id)
        begin
          # Verificar se quadrado existe
          square = @square_repository.find_by_id(square_id)
          return create_error("Square not found", "SQUARE_NOT_FOUND") unless square
          
          circles = @circle_repository.find_by_square_id(square_id)
          circle_dtos = circles.map { |circle| Dto::CircleOutputDto.new(circle: circle) }
          
          {
            success: true,
            circles: circle_dtos,
            count: circle_dtos.length
          }
          
        rescue StandardError => e
          create_error("Failed to list circles: #{e.message}")
        end
      end
      
      def update_circle(input_dto)
        return create_validation_error("Invalid input") unless input_dto.is_a?(Dto::UpdateCircleInputDto)
        
        begin
          # Buscar círculo existente
          existing_circle = @circle_repository.find_by_id(input_dto.id)
          return create_error("Circle not found", "CIRCLE_NOT_FOUND") unless existing_circle
          
          # Buscar quadrado associado
          square = @square_repository.find_by_id(existing_circle.square_id || existing_circle.frame_id)
          return create_error("Square not found", "SQUARE_NOT_FOUND") unless square
          
          # Criar círculo temporário com novos valores
          updated_circle = Entity::Circle.new(
            id: existing_circle.id,
            center_x: input_dto.center_x || existing_circle.center_x,
            center_y: input_dto.center_y || existing_circle.center_y,
            diameter: input_dto.diameter || existing_circle.diameter
          )
          
          # Remover círculo atual temporariamente para validação
          square.remove_circle(existing_circle.id)
          
          # Validar nova posição
          validation_result = validate_circle_for_square(updated_circle, square)
          
          if validation_result.success?
            # Atualizar círculo na persistência
            saved_circle = @circle_repository.update(input_dto.id, updated_circle)
            
            # Recriar quadrado com círculo atualizado
            square.add_circle(updated_circle)
            
            Dto::CircleOutputDto.new(circle: saved_circle)
          else
            # Recolocar círculo original se validação falhar
            square.add_circle(existing_circle)
            validation_result
          end
          
        rescue ArgumentError => e
          create_validation_error(e.message)
        rescue Entity::InvalidOperationError => e
          create_business_rule_error(e.message, "INVALID_CIRCLE_OPERATION")
        rescue StandardError => e
          create_error("Failed to update circle: #{e.message}")
        end
      end
      
      def list_circles_with_filters(input_dto)
        return create_validation_error("Invalid input") unless input_dto.is_a?(Dto::CircleFilterInputDto)
        
        begin
          # Buscar todos os círculos ou filtrar por frame
          if input_dto.has_frame_filter?
            # Verificar se quadrado existe
            square = @square_repository.find_by_id(input_dto.frame_id)
            return create_error("Square not found", "SQUARE_NOT_FOUND") unless square
            
            circles = @circle_repository.find_by_square_id(input_dto.frame_id)
          else
            circles = @circle_repository.find_all
          end
          
          # Aplicar filtro espacial se especificado
          if input_dto.has_spatial_filter?
            circles = circles.select do |circle|
              distance = Math.sqrt(
                (circle.center_x - input_dto.center_x)**2 + 
                (circle.center_y - input_dto.center_y)**2
              )
              
              circle_radius = circle.diameter / 2.0
              # Círculo completamente dentro do raio: distância do centro + raio do círculo <= raio da área
              distance + circle_radius <= input_dto.radius
            end
          end
          
          circle_dtos = circles.map { |circle| Dto::CircleOutputDto.new(circle: circle) }
          
          {
            success: true,
            circles: circle_dtos,
            count: circle_dtos.length,
            filters: {
              spatial: input_dto.has_spatial_filter?,
              frame: input_dto.has_frame_filter?
            }
          }
          
        rescue StandardError => e
          create_error("Failed to list circles with filters: #{e.message}")
        end
      end
      
      private
      
      def validate_circle_for_square(circle, square)
        # Verificar se círculo cabe geometricamente no quadrado
        unless circle.fits_within_square?(square)
          return create_business_rule_error(
            "Circle must fit completely within the square boundaries",
            "CIRCLE_OUTSIDE_SQUARE"
          )
        end
        
        # Verificar colisões com círculos existentes
        square.circles.each do |existing_circle|
          if circle.collides_with?(existing_circle)
            return create_business_rule_error(
              "Circle cannot touch or overlap with existing circles",
              "CIRCLE_COLLISION"
            )
          end
        end
        
        # Verificar capacidade de área do quadrado
        total_area_after = square.circles_total_area + circle.area
        max_allowed_area = square.area * 0.90
        
        if total_area_after > max_allowed_area
          usage_percentage = ((total_area_after / square.area) * 100).round(2)
          return create_business_rule_error(
            "Adding this circle would exceed square capacity (#{usage_percentage}% of square area). Maximum allowed: 90%",
            "SQUARE_CAPACITY_EXCEEDED",
            { usage_percentage: usage_percentage, max_allowed: 90.0 }
          )
        end
        
        # Se chegou até aqui, circle é válido
        success_result
      end
      
      def create_validation_error(message, field = "base")
        error = Dto::ValidationError.new(field: field, message: message)
        Dto::ErrorOutputDto.new(errors: [error])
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
      
      def success_result
        Class.new do
          def success?
            true
          end
        end.new
      end
    end
  end
end