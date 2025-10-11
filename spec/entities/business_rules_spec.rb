# frozen_string_literal: true

require 'spec_helper'

# Carregar as classes da Clean Architecture
require_relative '../../core_business_rules/entity/circle'
require_relative '../../core_business_rules/entity/square'

RSpec.describe CoreBusinessRules::Entity::Circle do
  describe 'Circle Business Rules' do
    let(:circle) do
      CoreBusinessRules::Entity::Circle.new(
        center_x: 10,
        center_y: 20,
        diameter: 30
      )
    end

    it 'calculates area correctly' do
      expected_area = Math::PI * (15 ** 2) # π * r²
      expect(circle.area).to be_within(0.01).of(expected_area)
    end

    it 'detects collision with another circle' do
      other_circle = CoreBusinessRules::Entity::Circle.new(
        center_x: 15,
        center_y: 20,
        diameter: 20
      )
      
      # Círculos estão muito próximos, devem colidir
      expect(circle.collides_with?(other_circle)).to be true
    end

    it 'does not detect collision when circles are far apart' do
      distant_circle = CoreBusinessRules::Entity::Circle.new(
        center_x: 100,
        center_y: 100,
        diameter: 20
      )
      
      expect(circle.collides_with?(distant_circle)).to be false
    end
  end
end

RSpec.describe CoreBusinessRules::Entity::Square do
  describe 'Square Business Rules' do
    let(:square) do
      CoreBusinessRules::Entity::Square.new(
        center_x: 50,
        center_y: 50,
        width: 100,
        height: 100
      )
    end

    it 'calculates area correctly' do
      expect(square.area).to eq(10000.0)
    end

    it 'accepts a circle that fits inside' do
      small_circle = CoreBusinessRules::Entity::Circle.new(
        center_x: 50,
        center_y: 50,
        diameter: 20
      )
      
      expect(square.can_fit_circle?(small_circle)).to be true
    end

    it 'rejects a circle that is too large' do
      huge_circle = CoreBusinessRules::Entity::Circle.new(
        center_x: 50,
        center_y: 50,
        diameter: 120  # Maior que o quadrado
      )
      
      expect(square.can_fit_circle?(huge_circle)).to be false
    end

    it 'calculates area usage percentage correctly' do
      circle = CoreBusinessRules::Entity::Circle.new(
        center_x: 50,
        center_y: 50,
        diameter: 20
      )
      
      square.add_circle(circle)
      expected_percentage = (circle.area / square.area * 100).round(2)
      
      expect(square.area_usage_percentage).to eq(expected_percentage)
    end
  end
end