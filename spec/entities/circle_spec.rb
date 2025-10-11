# frozen_string_literal: true

require 'spec_helper'
require_relative '../../core_business_rules/entity/circle'
require_relative '../../core_business_rules/entity/square'

RSpec.describe CoreBusinessRules::Entity::Circle do
  describe 'Initialization' do
    context 'with valid parameters' do
      it 'creates a circle successfully' do
        circle = described_class.new(center_x: 10, center_y: 20, diameter: 30)
        
        expect(circle.center_x).to eq(10.0)
        expect(circle.center_y).to eq(20.0)
        expect(circle.diameter).to eq(30.0)
        expect(circle.radius).to eq(15.0)
      end

      it 'converts string numbers to float' do
        circle = described_class.new(center_x: "10.5", center_y: "20.3", diameter: "30.7")
        
        expect(circle.center_x).to eq(10.5)
        expect(circle.center_y).to eq(20.3)
        expect(circle.diameter).to eq(30.7)
      end

      it 'accepts optional id and square_id' do
        circle = described_class.new(id: 123, center_x: 10, center_y: 20, diameter: 30, square_id: 456)
        
        expect(circle.id).to eq(123)
        expect(circle.square_id).to eq(456)
        expect(circle.frame_id).to eq(456) # Alias test
      end
    end

    context 'with invalid parameters' do
      it 'handles non-numeric center_x by converting to float' do
        circle = described_class.new(center_x: "25.5", center_y: 20, diameter: 30)
        expect(circle.center_x).to eq(25.5)
      end

      it 'handles non-numeric center_y by converting to float' do
        circle = described_class.new(center_x: 10, center_y: "30.2", diameter: 30)
        expect(circle.center_y).to eq(30.2)
      end

      it 'raises error for zero diameter' do
        expect {
          described_class.new(center_x: 10, center_y: 20, diameter: 0)
        }.to raise_error(ArgumentError, "diameter must be greater than 0")
      end

      it 'raises error for negative diameter' do
        expect {
          described_class.new(center_x: 10, center_y: 20, diameter: -5)
        }.to raise_error(ArgumentError, "diameter must be greater than 0")
      end
    end
  end

  describe 'Geometric Calculations' do
    let(:circle) { described_class.new(center_x: 0, center_y: 0, diameter: 20) }

    describe '#radius' do
      it 'calculates radius correctly' do
        expect(circle.radius).to eq(10.0)
      end
    end

    describe '#area' do
      it 'calculates area using π × r²' do
        expected_area = Math::PI * (10 ** 2)
        expect(circle.area).to be_within(0.001).of(expected_area)
      end

      it 'calculates area for different sizes' do
        big_circle = described_class.new(center_x: 0, center_y: 0, diameter: 40)
        expected_area = Math::PI * (20 ** 2)
        expect(big_circle.area).to be_within(0.001).of(expected_area)
      end
    end

    describe '.area_for_diameter (class method)' do
      it 'calculates area for given diameter' do
        expected_area = Math::PI * (15 ** 2)
        expect(described_class.area_for_diameter(30)).to be_within(0.001).of(expected_area)
      end
    end
  end

  describe 'Distance and Collision Detection' do
    let(:circle1) { described_class.new(center_x: 0, center_y: 0, diameter: 20) }
    
    describe '#distance_to' do
      it 'calculates distance between circle centers correctly' do
        circle2 = described_class.new(center_x: 3, center_y: 4, diameter: 10)
        expected_distance = Math.sqrt(3**2 + 4**2) # 5.0
        expect(circle1.distance_to(circle2)).to be_within(0.001).of(expected_distance)
      end

      it 'returns zero for circles at same position' do
        circle2 = described_class.new(center_x: 0, center_y: 0, diameter: 15)
        expect(circle1.distance_to(circle2)).to eq(0.0)
      end

      it 'raises error when argument is not a circle' do
        expect {
          circle1.distance_to("not a circle")
        }.to raise_error(ArgumentError, "Argument must be a Circle")
      end
    end

    describe '#collides_with?' do
      context 'when circles overlap' do
        it 'detects collision when circles overlap significantly' do
          circle2 = described_class.new(center_x: 5, center_y: 0, diameter: 20)
          # Distance = 5, min_distance = 10 + 10 = 20, 5 < 20 = collision
          expect(circle1.collides_with?(circle2)).to be true
        end

        it 'detects collision when circles barely touch' do
          circle2 = described_class.new(center_x: 20, center_y: 0, diameter: 20)
          # Distance = 20, min_distance = 10 + 10 = 20, 20 <= 20 = collision (touching)
          expect(circle1.collides_with?(circle2)).to be true
        end
      end

      context 'when circles do not overlap' do
        it 'does not detect collision when circles are far apart' do
          circle2 = described_class.new(center_x: 25, center_y: 0, diameter: 20)
          # Distance = 25, min_distance = 10 + 10 = 20, 25 > 20 = no collision
          expect(circle1.collides_with?(circle2)).to be false
        end

        it 'handles different sized circles correctly' do
          circle2 = described_class.new(center_x: 20, center_y: 0, diameter: 10)
          # Distance = 20, min_distance = 10 + 5 = 15, 20 > 15 = no collision
          expect(circle1.collides_with?(circle2)).to be false
        end
      end

      it 'returns false when argument is not a circle' do
        expect(circle1.collides_with?("not a circle")).to be false
      end
    end

    describe '#touches?' do
      it 'detects when circles exactly touch (with tolerance)' do
        circle2 = described_class.new(center_x: 20, center_y: 0, diameter: 20)
        # Exactly touching: distance = 20, min_distance = 20
        expect(circle1.touches?(circle2)).to be true
      end

      it 'handles floating point precision with tolerance' do
        circle2 = described_class.new(center_x: 19.9999, center_y: 0, diameter: 20)
        # Very close to touching (within tolerance)
        expect(circle1.touches?(circle2)).to be true
      end

      it 'returns false when circles overlap significantly' do
        circle2 = described_class.new(center_x: 5, center_y: 0, diameter: 20)
        expect(circle1.touches?(circle2)).to be false
      end

      it 'returns false when argument is not a circle' do
        expect(circle1.touches?("not a circle")).to be false
      end
    end
  end

  describe 'Square Fitting Logic' do
    let(:circle) { described_class.new(center_x: 50, center_y: 50, diameter: 20) }
    
    # Mock square object for testing
    let(:square) do
      double('square',
        left_edge: 0, right_edge: 100,
        bottom_edge: 0, top_edge: 100
      )
    end

    describe '#fits_within_square?' do
      context 'when circle fits completely' do
        it 'returns true for circle in center' do
          expect(circle.fits_within_square?(square)).to be true
        end

        it 'returns true for circle at edge boundaries' do
          edge_circle = described_class.new(center_x: 10, center_y: 10, diameter: 20)
          expect(edge_circle.fits_within_square?(square)).to be true
        end
      end

      context 'when circle does not fit' do
        it 'returns false when circle extends beyond left edge' do
          left_circle = described_class.new(center_x: 5, center_y: 50, diameter: 20)
          expect(left_circle.fits_within_square?(square)).to be false
        end

        it 'returns false when circle extends beyond right edge' do
          right_circle = described_class.new(center_x: 95, center_y: 50, diameter: 20)
          expect(right_circle.fits_within_square?(square)).to be false
        end

        it 'returns false when circle extends beyond top edge' do
          top_circle = described_class.new(center_x: 50, center_y: 95, diameter: 20)
          expect(top_circle.fits_within_square?(square)).to be false
        end

        it 'returns false when circle extends beyond bottom edge' do
          bottom_circle = described_class.new(center_x: 50, center_y: 5, diameter: 20)
          expect(bottom_circle.fits_within_square?(square)).to be false
        end
      end

      it 'returns false when square does not respond to edge methods' do
        invalid_square = double('invalid_square')
        expect(circle.fits_within_square?(invalid_square)).to be false
      end
    end
  end

  describe 'Equality and Serialization' do
    let(:circle1) { described_class.new(id: 1, center_x: 10, center_y: 20, diameter: 30) }
    let(:circle2) { described_class.new(id: 1, center_x: 10, center_y: 20, diameter: 30) }

    describe '#==' do
      it 'considers circles equal with same attributes' do
        expect(circle1).to eq(circle2)
      end

      it 'considers circles different with different id' do
        circle3 = described_class.new(id: 2, center_x: 10, center_y: 20, diameter: 30)
        expect(circle1).not_to eq(circle3)
      end

      it 'considers circles different with different position' do
        circle3 = described_class.new(id: 1, center_x: 15, center_y: 20, diameter: 30)
        expect(circle1).not_to eq(circle3)
      end

      it 'considers circles different with different diameter' do
        circle3 = described_class.new(id: 1, center_x: 10, center_y: 20, diameter: 35)
        expect(circle1).not_to eq(circle3)
      end

      it 'returns false when compared to non-circle object' do
        expect(circle1).not_to eq("not a circle")
      end
    end

    describe '#to_h' do
      it 'serializes circle to hash with calculated values' do
        hash = circle1.to_h
        
        expect(hash[:id]).to eq(1)
        expect(hash[:center_x]).to eq(10.0)
        expect(hash[:center_y]).to eq(20.0)
        expect(hash[:diameter]).to eq(30.0)
        expect(hash[:radius]).to eq(15.0)
        expect(hash[:area]).to eq((Math::PI * 15**2).round(2))
      end
    end
  end

  describe 'Edge Cases and Error Handling' do
    it 'handles very small diameters' do
      tiny_circle = described_class.new(center_x: 0, center_y: 0, diameter: 0.001)
      expect(tiny_circle.radius).to eq(0.0005)
      expect(tiny_circle.area).to be > 0
    end

    it 'handles very large diameters' do
      huge_circle = described_class.new(center_x: 0, center_y: 0, diameter: 1000000)
      expect(huge_circle.radius).to eq(500000.0)
      expect(huge_circle.area).to be > 0
    end

    it 'handles negative coordinates' do
      negative_circle = described_class.new(center_x: -50, center_y: -100, diameter: 20)
      expect(negative_circle.center_x).to eq(-50.0)
      expect(negative_circle.center_y).to eq(-100.0)
    end
  end
end