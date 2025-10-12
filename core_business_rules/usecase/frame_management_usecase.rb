# frozen_string_literal: true

require_relative '../entity/frame'
require_relative '../entity/circle'
require_relative 'dto/input_dto'
require_relative 'dto/output_dto'

module CoreBusinessRules
  module Usecase
    class FrameManagementUsecase
      def initialize(frame_repository:, circle_repository:)
        @frame_repository = frame_repository
        @circle_repository = circle_repository
      end
      
      def create_frame(input_dto)
        return create_validation_error("Invalid input") unless valid_input?(input_dto, Dto::CreateFrameInputDto)
        
        begin
          frame = build_frame_entity(input_dto)
          
          overlap_result = check_frame_overlaps(frame)
          return overlap_result if overlap_result
          
          saved_frame = @frame_repository.save(frame)
          
          circles_result = process_circles_creation(saved_frame, input_dto.circles)
          return circles_result unless circles_result.nil?
          
          final_frame = @frame_repository.find_by_id(saved_frame.id)
          
          create_success_response(final_frame)
          
        rescue ArgumentError => e
          create_validation_error(e.message)
        rescue StandardError => e
          create_error("Failed to create frame: #{e.message}")
        end
      end
      
      def get_frame(input_dto)
        return create_validation_error("Invalid input") unless valid_input?(input_dto, Dto::GetFrameInputDto)
        
        begin
          frame = @frame_repository.find_by_id(input_dto.id)
          return create_error("Frame not found", "FRAME_NOT_FOUND") unless frame
          
          # Retornar com métricas detalhadas conforme especificação
          create_success_response(frame, include_metrics: true)
          
        rescue StandardError => e
          create_error("Failed to retrieve frame: #{e.message}")
        end
      end
      
      def delete_frame(input_dto)
        return create_validation_error("Invalid input") unless valid_input?(input_dto, Dto::DeleteFrameInputDto)
        
        begin
          # Verificar se frame existe
          frame = @frame_repository.find_by_id(input_dto.id)
          return create_error("Frame not found", "FRAME_NOT_FOUND") unless frame
          
          # Regra de negócio: não pode deletar frame com círculos
          if @frame_repository.has_circles?(input_dto.id)
            return create_business_rule_error(
              "Cannot delete frame with associated circles",
              "FRAME_HAS_CIRCLES"
            )
          end
          
          # Deletar frame
          @frame_repository.delete(input_dto.id)
          
          create_success_response(frame)
          
        rescue StandardError => e
          create_error("Failed to delete frame: #{e.message}")
        end
      end
      
      private
      
      # Métodos auxiliares para refatoração de complexidade
      def valid_input?(input_dto, expected_class)
        input_dto.is_a?(expected_class)
      end
      
      def build_frame_entity(input_dto)
        Entity::Frame.new(
          center_x: input_dto.center_x,
          center_y: input_dto.center_y,
          width: input_dto.width,
          height: input_dto.height
        )
      end
      
      def check_frame_overlaps(frame)
        overlapping_frames = @frame_repository.find_overlapping_frames(frame)
        return nil unless overlapping_frames.any?
        
        create_business_rule_error(
          "Frame overlaps with existing frames",
          "FRAME_OVERLAP",
          { overlapping_count: overlapping_frames.count }
        )
      end
      
      def process_circles_creation(saved_frame, circles_data)
        return nil if circles_data.empty?
        
        circles_data.each do |circle_data|
          circle_result = create_circle_for_frame(saved_frame, circle_data)
          return circle_result unless circle_result.success?
        end
        
        nil # Sucesso
      end
      
      def create_success_response(frame, include_metrics: false)
        Dto::FrameOutputDto.new(
          frame: frame, 
          include_circles: true, 
          include_metrics: include_metrics
        )
      end
      
      def create_circle_for_frame(frame, circle_data)
        circle = Entity::Circle.new(
          center_x: circle_data[:center_x] || circle_data['center_x'],
          center_y: circle_data[:center_y] || circle_data['center_y'],
          diameter: circle_data[:diameter] || circle_data['diameter']
        )
        
        # Validar se círculo cabe no frame
        unless frame.can_fit_circle?(circle)
          return create_business_rule_error(
            "Circle doesn't fit within frame boundaries or collides with existing circles",
            "CIRCLE_DOES_NOT_FIT"
          )
        end
        
        # Adicionar círculo ao frame (validação de domínio)
        frame.add_circle(circle)
        
        # Persistir círculo
        saved_circle = @circle_repository.save(circle, frame.id)
        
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