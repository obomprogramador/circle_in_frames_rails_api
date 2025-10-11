# frozen_string_literal: true

require_relative '../repository/repository_interface'
require_relative '../../entity/square'
require_relative '../../entity/circle'

module CoreBusinessRules
  module Adapter
    module Repository
      class ActiveRecordSquareRepository < SquareRepositoryInterface
        def save(square)
          # Converter entidade para modelo ActiveRecord
          frame_attributes = {
            center_x: square.center_x,
            center_y: square.center_y,
            width: square.width,
            height: square.height
          }
          
          if square.id
            # Update
            frame = Frame.find(square.id)
            frame.update!(frame_attributes)
          else
            # Create
            frame = Frame.create!(frame_attributes)
          end
          
          # Converter de volta para entidade
          convert_frame_to_square(frame)
        end
        
        def find_by_id(id)
          frame = Frame.includes(:circles).find_by(id: id)
          return nil unless frame
          
          convert_frame_to_square(frame)
        end
        
        def find_all
          frames = Frame.includes(:circles).all
          frames.map { |frame| convert_frame_to_square(frame) }
        end
        
        def delete(id)
          frame = Frame.find(id)
          frame.destroy!
          true
        rescue ActiveRecord::RecordNotFound
          false
        end
        
        def exists?(id)
          Frame.exists?(id)
        end
        
        def find_overlapping_squares(square)
          # Buscar quadrados que se sobrepõem usando SQL otimizado
          overlapping_frames = Frame.where.not(id: square.id).where(
            # Condição de sobreposição de retângulos
            "NOT (center_x + width/2 < ? OR ? < center_x - width/2 OR center_y + height/2 < ? OR ? < center_y - height/2)",
            square.center_x - square.width/2,  # left edge do novo quadrado
            square.center_x + square.width/2,  # right edge do novo quadrado  
            square.center_y - square.height/2, # bottom edge do novo quadrado
            square.center_y + square.height/2  # top edge do novo quadrado
          )
          
          overlapping_frames.map { |frame| convert_frame_to_square(frame) }
        end
        
        def has_circles?(square_id)
          Frame.joins(:circles).exists?(id: square_id)
        end
        
        private
        
        def convert_frame_to_square(frame)
          circles = frame.circles.map { |circle_record| convert_circle_to_entity(circle_record) }
          
          Entity::Square.new(
            id: frame.id,
            center_x: frame.center_x,
            center_y: frame.center_y,
            width: frame.width,
            height: frame.height,
            circles: circles
          )
        end
        
        def convert_circle_to_entity(circle_record)
          Entity::Circle.new(
            id: circle_record.id,
            center_x: circle_record.center_x,
            center_y: circle_record.center_y,
            diameter: circle_record.diameter
          )
        end
      end
    end
  end
end