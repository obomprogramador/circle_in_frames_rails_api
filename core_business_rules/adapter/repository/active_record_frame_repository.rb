# frozen_string_literal: true

require_relative '../repository/repository_interface'
require_relative '../../entity/frame'
require_relative '../../entity/circle'

module CoreBusinessRules
  module Adapter
    module Repository
      class ActiveRecordFrameRepository < FrameRepositoryInterface
        def save(frame)
          # Converter entidade para modelo ActiveRecord
          frame_attributes = {
            center_x: frame.center_x,
            center_y: frame.center_y,
            width: frame.width,
            height: frame.height
          }
          
          if frame.id
            # Update
            frame_record = Frame.find(frame.id)
            frame_record.update!(frame_attributes)
          else
            # Create
            frame_record = Frame.create!(frame_attributes)
          end
          
          # Converter de volta para entidade
          convert_frame_record_to_entity(frame_record)
        end
        
        def find_by_id(id)
          frame_record = Frame.includes(:circles).find_by(id: id)
          return nil unless frame_record
          
          convert_frame_record_to_entity(frame_record)
        end
        
        def find_all
          frame_records = Frame.includes(:circles).all
          frame_records.map { |frame_record| convert_frame_record_to_entity(frame_record) }
        end
        
        def delete(id)
          frame_record = Frame.find(id)
          frame_record.destroy!
          true
        rescue ActiveRecord::RecordNotFound
          false
        end
        
        def exists?(id)
          Frame.exists?(id)
        end
        
        def find_overlapping_frames(frame)
          # Buscar frames que se sobrepõem usando SQL otimizado
          overlapping_frame_records = Frame.where.not(id: frame.id).where(
            # Condição de sobreposição de retângulos
            "NOT (center_x + width/2 < ? OR ? < center_x - width/2 OR center_y + height/2 < ? OR ? < center_y - height/2)",
            frame.center_x - frame.width/2,  # left edge do novo frame
            frame.center_x + frame.width/2,  # right edge do novo frame  
            frame.center_y - frame.height/2, # bottom edge do novo frame
            frame.center_y + frame.height/2  # top edge do novo frame
          )
          
          overlapping_frame_records.map { |frame_record| convert_frame_record_to_entity(frame_record) }
        end
        
        def has_circles?(frame_id)
          Frame.joins(:circles).exists?(id: frame_id)
        end
        
        private
        
        def convert_frame_record_to_entity(frame_record)
          circles = frame_record.circles.map { |circle_record| convert_circle_to_entity(circle_record) }
          
          Entity::Frame.new(
            id: frame_record.id,
            center_x: frame_record.center_x,
            center_y: frame_record.center_y,
            width: frame_record.width,
            height: frame_record.height,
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