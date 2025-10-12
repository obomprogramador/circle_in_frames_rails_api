# frozen_string_literal: true

require_relative '../repository/repository_interface'
require_relative '../../entity/circle'

module CoreBusinessRules
  module Adapter
    module Repository
      class ActiveRecordCircleRepository < CircleRepositoryInterface
        def save(circle, frame_id)
          circle_attributes = {
            frame_id: frame_id,
            center_x: circle.center_x,
            center_y: circle.center_y,
            diameter: circle.diameter
          }
          
          if circle.id
            # Update
            circle_record = Circle.find(circle.id)
            circle_record.update!(circle_attributes)
          else
            # Create
            circle_record = Circle.create!(circle_attributes)
          end
          
          # Converter de volta para entidade
          convert_circle_to_entity(circle_record)
        end
        
        def find_by_id(id)
          circle_record = Circle.find_by(id: id)
          return nil unless circle_record
          
          convert_circle_to_entity(circle_record)
        end
        
        def find_by_frame_id(frame_id)
          circle_records = Circle.where(frame_id: frame_id)
          circle_records.map { |circle_record| convert_circle_to_entity(circle_record) }
        end
        


        def find_all
          circle_records = Circle.all
          circle_records.map { |circle_record| convert_circle_to_entity(circle_record) }
        end

        def update(id, circle)
          circle_record = Circle.find(id)
          
          circle_attributes = {
            center_x: circle.center_x,
            center_y: circle.center_y,
            diameter: circle.diameter
          }
          
          circle_record.update!(circle_attributes)
          
          # Converter de volta para entidade
          convert_circle_to_entity(circle_record)
        rescue ActiveRecord::RecordNotFound
          nil
        end
        
        def delete(id)
          circle_record = Circle.find(id)
          circle_record.destroy!
          true
        rescue ActiveRecord::RecordNotFound
          false
        end
        
        def exists?(id)
          Circle.exists?(id)
        end
        
        def count_by_frame_id(frame_id)
          Circle.where(frame_id: frame_id).count
        end
        

        
        private
        
        def convert_circle_to_entity(circle_record)
          Entity::Circle.new(
            id: circle_record.id,
            center_x: circle_record.center_x,
            center_y: circle_record.center_y,
            diameter: circle_record.diameter,
            frame_id: circle_record.frame_id
          )
        end
      end
    end
  end
end