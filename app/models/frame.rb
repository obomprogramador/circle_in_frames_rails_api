# frozen_string_literal: true

# Regras de negócio foram movidas para: core_business_rules/entity/square.rb
# Use Cases estão em: core_business_rules/usecase/
class Frame < ApplicationRecord
  validates :center_x, :center_y, :width, :height, presence: true
  validates :width, :height, numericality: { greater_than: 0 }
  
  has_many :circles, dependent: :destroy
end