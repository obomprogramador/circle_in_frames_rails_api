# frozen_string_literal: true

# Regras de negócio foram movidas para: core_business_rules/entity/circle.rb
# Use Cases estão em: core_business_rules/usecase/
class Circle < ApplicationRecord
  validates :center_x, :center_y, :diameter, presence: true
  validates :diameter, numericality: { greater_than: 0 }
  
  belongs_to :frame
end