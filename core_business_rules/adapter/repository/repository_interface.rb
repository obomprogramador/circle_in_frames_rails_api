# frozen_string_literal: true

module CoreBusinessRules
  module Adapter
    module Repository
      # Interface agnóstica para persistência de frames (retângulos)
      class FrameRepositoryInterface
        def save(frame)
          raise NotImplementedError, "Subclasses must implement #save"
        end
        
        def find_by_id(id)
          raise NotImplementedError, "Subclasses must implement #find_by_id"
        end
        
        def find_all
          raise NotImplementedError, "Subclasses must implement #find_all"
        end
        
        def delete(id)
          raise NotImplementedError, "Subclasses must implement #delete"
        end
        
        def exists?(id)
          raise NotImplementedError, "Subclasses must implement #exists?"
        end
        
        def find_overlapping_frames(frame)
          raise NotImplementedError, "Subclasses must implement #find_overlapping_frames"
        end
        
        def has_circles?(frame_id)
          raise NotImplementedError, "Subclasses must implement #has_circles?"
        end
      end
      

      
      # Interface agnóstica para persistência de círculos
      class CircleRepositoryInterface
        def save(circle, frame_id)
          raise NotImplementedError, "Subclasses must implement #save"
        end
        
        def update(id, circle)
          raise NotImplementedError, "Subclasses must implement #update"
        end
        
        def find_by_id(id)
          raise NotImplementedError, "Subclasses must implement #find_by_id"
        end
        
        def find_by_frame_id(frame_id)
          raise NotImplementedError, "Subclasses must implement #find_by_frame_id"
        end
        

        
        def find_all
          raise NotImplementedError, "Subclasses must implement #find_all"
        end
        
        def delete(id)
          raise NotImplementedError, "Subclasses must implement #delete"
        end
        
        def exists?(id)
          raise NotImplementedError, "Subclasses must implement #exists?"
        end
        
        def count_by_frame_id(frame_id)
          raise NotImplementedError, "Subclasses must implement #count_by_frame_id"
        end
        

      end
    end
  end
end