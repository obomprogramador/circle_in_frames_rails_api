# frozen_string_literal: true

module CoreBusinessRules
  module Adapter
    module Repository
      # Interface agnóstica para persistência de quadrados
      class SquareRepositoryInterface
        def save(square)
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
        
        def find_overlapping_squares(square)
          raise NotImplementedError, "Subclasses must implement #find_overlapping_squares"
        end
        
        def has_circles?(square_id)
          raise NotImplementedError, "Subclasses must implement #has_circles?"
        end
      end
      
      # Interface agnóstica para persistência de círculos
      class CircleRepositoryInterface
        def save(circle, square_id)
          raise NotImplementedError, "Subclasses must implement #save"
        end
        
        def update(id, circle)
          raise NotImplementedError, "Subclasses must implement #update"
        end
        
        def find_by_id(id)
          raise NotImplementedError, "Subclasses must implement #find_by_id"
        end
        
        def find_by_square_id(square_id)
          raise NotImplementedError, "Subclasses must implement #find_by_square_id"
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
        
        def count_by_square_id(square_id)
          raise NotImplementedError, "Subclasses must implement #count_by_square_id"
        end
      end
    end
  end
end