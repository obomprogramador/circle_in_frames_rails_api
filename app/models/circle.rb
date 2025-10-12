# frozen_string_literal: true

class Circle < ApplicationRecord
  validates :center_x, :center_y, :diameter, presence: true
  validates :diameter, numericality: { greater_than: 0 }
  
  belongs_to :frame
end