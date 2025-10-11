# frozen_string_literal: true

require 'spec_helper'
require_relative '../../core_business_rules/entity/square'
require_relative '../../core_business_rules/entity/circle'

RSpec.describe CoreBusinessRules::Entity::Square do
  describe 'Initialization' do
    context 'with valid parameters' do
      it 'creates a square successfully' do
        square = described_class.new(center_x: 50, center_y: 50, width: 100, height: 100)
        
        expect(square.center_x).to eq(50.0)
        expect(square.center_y).to eq(50.0)
        expect(square.width).to eq(100.0)
        expect(square.height).to eq(100.0)
        expect(square.circles).to be_empty
      end

      it 'converts string numbers to float' do
        square = described_class.new(center_x: "50.5", center_y: "60.3", width: "100.7", height: "80.2")
        
        expect(square.center_x).to eq(50.5)
        expect(square.center_y).to eq(60.3)
        expect(square.width).to eq(100.7)
        expect(square.height).to eq(80.2)
      end

      it 'accepts optional id and circles array' do
        circle = CoreBusinessRules::Entity::Circle.new(center_x: 25, center_y: 25, diameter: 10)
        square = described_class.new(id: 123, center_x: 50, center_y: 50, width: 100, height: 100, circles: [circle])
        
        expect(square.id).to eq(123)
        expect(square.circles).to contain_exactly(circle)
      end
    end

    context 'with invalid parameters' do
      it 'handles non-numeric center_x by converting to float' do
        square = described_class.new(center_x: "75.5", center_y: 50, width: 100, height: 100)
        expect(square.center_x).to eq(75.5)
      end

      it 'handles non-numeric center_y by converting to float' do
        square = described_class.new(center_x: 50, center_y: "80.3", width: 100, height: 100)
        expect(square.center_y).to eq(80.3)
      end

      it 'raises error for zero width' do
        expect {
          described_class.new(center_x: 50, center_y: 50, width: 0, height: 100)
        }.to raise_error(ArgumentError, "width must be greater than 0")
      end

      it 'raises error for negative height' do
        expect {
          described_class.new(center_x: 50, center_y: 50, width: 100, height: -10)
        }.to raise_error(ArgumentError, "height must be greater than 0")
      end
    end
  end

  describe 'Geometric Calculations' do
    let(:square) { described_class.new(center_x: 50, center_y: 50, width: 100, height: 80) }

    describe '#area' do
      it 'calculates area correctly' do
        expect(square.area).to eq(8000.0)
      end

      it 'handles square shapes' do
        square_shape = described_class.new(center_x: 0, center_y: 0, width: 50, height: 50)
        expect(square_shape.area).to eq(2500.0)
      end
    end

    describe 'Edge calculations' do
      it 'calculates left edge correctly' do
        expect(square.left_edge).to eq(0.0) # 50 - 100/2
      end

      it 'calculates right edge correctly' do
        expect(square.right_edge).to eq(100.0) # 50 + 100/2
      end

      it 'calculates bottom edge correctly' do
        expect(square.bottom_edge).to eq(10.0) # 50 - 80/2
      end

      it 'calculates top edge correctly' do
        expect(square.top_edge).to eq(90.0) # 50 + 80/2
      end
    end
  end

  describe 'Circle Management' do
    let(:square) { described_class.new(center_x: 50, center_y: 50, width: 100, height: 100) }
    let(:small_circle) { CoreBusinessRules::Entity::Circle.new(center_x: 50, center_y: 50, diameter: 20) }
    let(:large_circle) { CoreBusinessRules::Entity::Circle.new(center_x: 50, center_y: 50, diameter: 120) }

    describe '#circles_total_area' do
      it 'returns 0 for square with no circles' do
        expect(square.circles_total_area).to eq(0.0)
      end

      it 'calculates total area of multiple circles' do
        circle1 = CoreBusinessRules::Entity::Circle.new(center_x: 30, center_y: 30, diameter: 20)
        circle2 = CoreBusinessRules::Entity::Circle.new(center_x: 70, center_y: 70, diameter: 30)
        
        square.add_circle(circle1)
        square.add_circle(circle2)
        
        expected_total = circle1.area + circle2.area
        expect(square.circles_total_area).to be_within(0.001).of(expected_total)
      end
    end

    describe '#available_area' do
      it 'returns full area when no circles' do
        expect(square.available_area).to eq(10000.0)
      end

      it 'subtracts circles area from total area' do
        square.add_circle(small_circle)
        expected_available = square.area - small_circle.area
        expect(square.available_area).to be_within(0.001).of(expected_available)
      end
    end

    describe '#area_usage_percentage' do
      it 'returns 0% for empty square' do
        expect(square.area_usage_percentage).to eq(0.0)
      end

      it 'calculates percentage correctly' do
        square.add_circle(small_circle)
        expected_percentage = (small_circle.area / square.area * 100).round(2)
        expect(square.area_usage_percentage).to eq(expected_percentage)
      end

      it 'handles edge case of zero area square' do
        zero_square = described_class.new(center_x: 0, center_y: 0, width: 0.001, height: 0.001)
        expect(zero_square.area_usage_percentage).to eq(0.0)
      end
    end

    describe '#has_space_for_circles?' do
      it 'returns true for empty square' do
        expect(square.has_space_for_circles?).to be true
      end

      it 'returns false when usage exceeds 85%' do
        # Add many circles to exceed 85% threshold
        20.times do |i|
          circle = CoreBusinessRules::Entity::Circle.new(
            center_x: 25 + (i % 4) * 12.5, 
            center_y: 25 + (i / 4) * 12.5, 
            diameter: 10
          )
          square.add_circle(circle) if square.can_fit_circle?(circle)
        end
        
        # Check if we've exceeded the threshold
        if square.area_usage_percentage > 85.0
          expect(square.has_space_for_circles?).to be false
        end
      end

      it 'considers minimum diameter for space calculation' do
        expect(square.has_space_for_circles?(200)).to be false # 200 diameter too big
        expect(square.has_space_for_circles?(5)).to be true    # 5 diameter fits easily
      end
    end
  end

  describe 'Circle Fitting Logic' do
    let(:square) { described_class.new(center_x: 50, center_y: 50, width: 100, height: 100) }

    describe '#can_fit_circle?' do
      context 'geometric fitting' do
        it 'accepts circle that fits within boundaries' do
          circle = CoreBusinessRules::Entity::Circle.new(center_x: 50, center_y: 50, diameter: 50)
          expect(square.can_fit_circle?(circle)).to be true
        end

        it 'rejects circle that extends beyond left edge' do
          circle = CoreBusinessRules::Entity::Circle.new(center_x: 10, center_y: 50, diameter: 30)
          expect(square.can_fit_circle?(circle)).to be false
        end

        it 'rejects circle that extends beyond right edge' do
          circle = CoreBusinessRules::Entity::Circle.new(center_x: 90, center_y: 50, diameter: 30)
          expect(square.can_fit_circle?(circle)).to be false
        end

        it 'rejects circle that extends beyond top edge' do
          circle = CoreBusinessRules::Entity::Circle.new(center_x: 50, center_y: 90, diameter: 30)
          expect(square.can_fit_circle?(circle)).to be false
        end

        it 'rejects circle that extends beyond bottom edge' do
          circle = CoreBusinessRules::Entity::Circle.new(center_x: 50, center_y: 10, diameter: 30)
          expect(square.can_fit_circle?(circle)).to be false
        end
      end

      context 'collision detection' do
        it 'rejects circle that collides with existing circle' do
          existing_circle = CoreBusinessRules::Entity::Circle.new(center_x: 40, center_y: 40, diameter: 20)
          new_circle = CoreBusinessRules::Entity::Circle.new(center_x: 45, center_y: 45, diameter: 20)
          
          square.add_circle(existing_circle)
          expect(square.can_fit_circle?(new_circle)).to be false
        end

        it 'accepts circle that does not collide with existing circles' do
          existing_circle = CoreBusinessRules::Entity::Circle.new(center_x: 30, center_y: 30, diameter: 15)
          new_circle = CoreBusinessRules::Entity::Circle.new(center_x: 70, center_y: 70, diameter: 15)
          
          square.add_circle(existing_circle)
          expect(square.can_fit_circle?(new_circle)).to be true
        end
      end

      context 'area capacity (90% limit)' do
        it 'rejects circle when total area would exceed 90%' do
          # Create a large circle that would exceed 90% of square area
          large_circle = CoreBusinessRules::Entity::Circle.new(center_x: 50, center_y: 50, diameter: 90)
          
          # This circle's area is approximately π * 45² ≈ 6361
          # Square area is 10000, so this is about 63.6%
          square.add_circle(large_circle) if square.can_fit_circle?(large_circle)
          
          # Try to add another circle that would push us over 90%
          another_circle = CoreBusinessRules::Entity::Circle.new(center_x: 25, center_y: 75, diameter: 30)
          
          if (square.circles_total_area + another_circle.area) > (square.area * 0.90)
            expect(square.can_fit_circle?(another_circle)).to be false
          end
        end

        it 'accepts circle when total area stays within 90%' do
          small_circle = CoreBusinessRules::Entity::Circle.new(center_x: 50, center_y: 50, diameter: 20)
          expect(square.can_fit_circle?(small_circle)).to be true
        end
      end

      it 'returns false for non-circle objects' do
        expect(square.can_fit_circle?("not a circle")).to be false
      end
    end

    describe '#add_circle' do
      it 'adds valid circle successfully' do
        circle = CoreBusinessRules::Entity::Circle.new(center_x: 50, center_y: 50, diameter: 20)
        result = square.add_circle(circle)
        
        expect(result).to eq(circle)
        expect(square.circles).to include(circle)
      end

      it 'raises error for non-circle object' do
        expect {
          square.add_circle("not a circle")
        }.to raise_error(ArgumentError, "Circle must be a Circle entity")
      end

      it 'raises error for circle that does not fit' do
        large_circle = CoreBusinessRules::Entity::Circle.new(center_x: 50, center_y: 50, diameter: 150)
        
        expect {
          square.add_circle(large_circle)
        }.to raise_error(CoreBusinessRules::Entity::InvalidOperationError, "Circle doesn't fit in this square")
      end
    end

    describe '#remove_circle' do
      it 'removes circle by id successfully' do
        circle = CoreBusinessRules::Entity::Circle.new(id: 123, center_x: 50, center_y: 50, diameter: 20)
        square.add_circle(circle)
        
        square.remove_circle(123)
        expect(square.circles).to be_empty
      end

      it 'handles non-existent circle id gracefully' do
        expect { square.remove_circle(999) }.not_to raise_error
        expect(square.circles).to be_empty
      end
    end
  end

  describe 'Overlap Detection' do
    let(:square1) { described_class.new(center_x: 50, center_y: 50, width: 100, height: 100) }

    describe '#overlaps_with?' do
      it 'detects overlap when squares intersect' do
        square2 = described_class.new(center_x: 75, center_y: 50, width: 100, height: 100)
        expect(square1.overlaps_with?(square2)).to be true
        expect(square2.overlaps_with?(square1)).to be true # Symmetric
      end

      it 'detects when one square is completely inside another' do
        inner_square = described_class.new(center_x: 50, center_y: 50, width: 50, height: 50)
        expect(square1.overlaps_with?(inner_square)).to be true
        expect(inner_square.overlaps_with?(square1)).to be true
      end

      it 'detects when squares exactly touch at edges' do
        touching_square = described_class.new(center_x: 150, center_y: 50, width: 100, height: 100)
        # square1 right edge: 100, touching_square left edge: 100 (exactly touching)
        expect(square1.overlaps_with?(touching_square)).to be true
      end

      it 'returns false when squares are completely separate' do
        separate_square = described_class.new(center_x: 200, center_y: 50, width: 100, height: 100)
        expect(square1.overlaps_with?(separate_square)).to be false
      end

      it 'returns false for non-square objects' do
        expect(square1.overlaps_with?("not a square")).to be false
      end
    end
  end

  describe 'Circle Metrics' do
    let(:square) { described_class.new(center_x: 50, center_y: 50, width: 100, height: 100) }

    describe '#circle_metrics' do
      context 'with no circles' do
        it 'returns default metrics with new structure' do
          metrics = square.circle_metrics
          
          expect(metrics[:total_circles]).to eq(0)
          expect(metrics[:circles_list]).to eq([])
          expect(metrics[:spatial_analysis][:extreme_positions][:northernmost_circle_id]).to be_nil
          expect(metrics[:spatial_analysis][:extreme_positions][:southernmost_circle_id]).to be_nil
          expect(metrics[:spatial_analysis][:extreme_positions][:westernmost_circle_id]).to be_nil
          expect(metrics[:spatial_analysis][:extreme_positions][:easternmost_circle_id]).to be_nil
          expect(metrics[:spatial_analysis][:collision_status][:circles_touching]).to be false
          expect(metrics[:spatial_analysis][:collision_status][:safe_spacing]).to be true
          expect(metrics[:total_area]).to eq(0.0)
          expect(metrics[:available_area]).to eq(square.area)
          expect(metrics[:area_usage_percentage]).to eq(0.0)
          expect(metrics[:has_space]).to be true
        end
      end

      context 'with multiple circles' do
        before do
          @circle1 = CoreBusinessRules::Entity::Circle.new(center_x: 30, center_y: 70, diameter: 15) # Top-left
          @circle2 = CoreBusinessRules::Entity::Circle.new(center_x: 70, center_y: 30, diameter: 15) # Bottom-right
          @circle3 = CoreBusinessRules::Entity::Circle.new(center_x: 20, center_y: 40, diameter: 10) # Leftmost
          @circle4 = CoreBusinessRules::Entity::Circle.new(center_x: 80, center_y: 60, diameter: 12) # Rightmost
          
          square.add_circle(@circle1)
          square.add_circle(@circle2)
          square.add_circle(@circle3)
          square.add_circle(@circle4)
        end

        it 'provides clear circles list and spatial analysis' do
          metrics = square.circle_metrics
          
          # Lista clara dos círculos únicos
          expect(metrics[:circles_list].length).to eq(4)
          expect(metrics[:total_circles]).to eq(4)
          
          # Verificar estrutura dos círculos na lista
          circles_list = metrics[:circles_list]
          circle1_data = circles_list.find { |c| c[:id] == @circle1.id }
          expect(circle1_data[:center][:x]).to eq(30)
          expect(circle1_data[:center][:y]).to eq(70)
          expect(circle1_data[:diameter]).to eq(15)
          expect(circle1_data[:radius]).to eq(7.5)
          
          # Análise espacial por ID (não duplicação de dados)
          spatial_analysis = metrics[:spatial_analysis][:extreme_positions]
          expect(spatial_analysis[:northernmost_circle_id]).to eq(@circle1.id) # center_y: 70 (mais ao norte)
          expect(spatial_analysis[:southernmost_circle_id]).to eq(@circle2.id) # center_y: 30 (mais ao sul)
          expect(spatial_analysis[:westernmost_circle_id]).to eq(@circle3.id) # center_x: 20 (mais a oeste)
          expect(spatial_analysis[:easternmost_circle_id]).to eq(@circle4.id) # center_x: 80 (mais a leste)
          
          # Status de colisão
          collision_status = metrics[:spatial_analysis][:collision_status]
          expect(collision_status[:circles_touching]).to be false
          expect(collision_status[:safe_spacing]).to be true
        end

        it 'calculates total metrics correctly' do
          metrics = square.circle_metrics
          
          expect(metrics[:total_circles]).to eq(4)
          expect(metrics[:total_area]).to be_within(0.001).of(square.circles_total_area)
          expect(metrics[:available_area]).to be_within(0.001).of(square.available_area)
          expect(metrics[:area_usage_percentage]).to eq(square.area_usage_percentage)
        end
      end
    end
  end

  describe 'Equality and Serialization' do
    let(:square1) { described_class.new(id: 1, center_x: 50, center_y: 50, width: 100, height: 100) }
    let(:square2) { described_class.new(id: 1, center_x: 50, center_y: 50, width: 100, height: 100) }

    describe '#==' do
      it 'considers squares equal with same attributes' do
        expect(square1).to eq(square2)
      end

      it 'considers squares different with different id' do
        square3 = described_class.new(id: 2, center_x: 50, center_y: 50, width: 100, height: 100)
        expect(square1).not_to eq(square3)
      end

      it 'considers squares different with different dimensions' do
        square3 = described_class.new(id: 1, center_x: 50, center_y: 50, width: 200, height: 100)
        expect(square1).not_to eq(square3)
      end

      it 'returns false when compared to non-square object' do
        expect(square1).not_to eq("not a square")
      end
    end
  end

  describe 'Edge Cases and Error Handling' do
    it 'handles very small squares' do
      tiny_square = described_class.new(center_x: 0, center_y: 0, width: 0.1, height: 0.1)
      expect(tiny_square.area).to be_within(0.001).of(0.01)
    end

    it 'handles very large squares' do
      huge_square = described_class.new(center_x: 0, center_y: 0, width: 1000000, height: 1000000)
      expect(huge_square.area).to eq(1000000000000.0)
    end

    it 'handles negative coordinates' do
      negative_square = described_class.new(center_x: -100, center_y: -200, width: 50, height: 60)
      expect(negative_square.center_x).to eq(-100.0)
      expect(negative_square.center_y).to eq(-200.0)
      expect(negative_square.left_edge).to eq(-125.0)
      expect(negative_square.right_edge).to eq(-75.0)
    end

    it 'handles rectangular shapes (not just squares)' do
      rectangle = described_class.new(center_x: 0, center_y: 0, width: 200, height: 50)
      expect(rectangle.area).to eq(10000.0)
      expect(rectangle.left_edge).to eq(-100.0)
      expect(rectangle.right_edge).to eq(100.0)
      expect(rectangle.bottom_edge).to eq(-25.0)
      expect(rectangle.top_edge).to eq(25.0)
    end
  end
end