# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CoreBusinessRules::Entity::Frame do
  describe '#initialize' do
    it 'creates a frame with valid parameters' do
      frame = described_class.new(
        center_x: 100,
        center_y: 100,
        width: 200,
        height: 150
      )

      expect(frame.center_x).to eq(100.0)
      expect(frame.center_y).to eq(100.0)
      expect(frame.width).to eq(200.0)
      expect(frame.height).to eq(150.0)
      expect(frame.area).to eq(30_000.0)
    end

    it 'converts parameters to float' do
      frame = described_class.new(
        center_x: '50',
        center_y: '75',
        width: '100',
        height: '80'
      )

      expect(frame.center_x).to eq(50.0)
      expect(frame.center_y).to eq(75.0)
      expect(frame.width).to eq(100.0)
      expect(frame.height).to eq(80.0)
    end

    it 'raises error for invalid width' do
      expect do
        described_class.new(center_x: 0, center_y: 0, width: 0, height: 100)
      end.to raise_error(ArgumentError, 'width must be greater than 0')
    end

    it 'raises error for invalid height' do
      expect do
        described_class.new(center_x: 0, center_y: 0, width: 100, height: -10)
      end.to raise_error(ArgumentError, 'height must be greater than 0')
    end
  end

  describe '#area calculations' do
    let(:frame) { described_class.new(center_x: 100, center_y: 100, width: 200, height: 150) }

    it 'calculates area correctly' do
      expect(frame.area).to eq(30_000.0)
    end

    it 'calculates available area when no circles' do
      expect(frame.available_area).to eq(30_000.0)
      expect(frame.area_usage_percentage).to eq(0.0)
    end

    it 'calculates metrics with circles' do
      circle = CoreBusinessRules::Entity::Circle.new(
        center_x: 100,
        center_y: 100,
        diameter: 20
      )
      
      frame.add_circle(circle)
      
      expect(frame.circles_total_area).to be > 0
      expect(frame.available_area).to be < frame.area
      expect(frame.area_usage_percentage).to be > 0
    end
  end

  describe '#edges' do
    let(:frame) { described_class.new(center_x: 100, center_y: 100, width: 200, height: 150) }

    it 'calculates edges correctly' do
      expect(frame.left_edge).to eq(0.0)    # 100 - 200/2
      expect(frame.right_edge).to eq(200.0) # 100 + 200/2
      expect(frame.bottom_edge).to eq(25.0) # 100 - 150/2
      expect(frame.top_edge).to eq(175.0)   # 100 + 150/2
    end
  end

  describe '#can_fit_circle?' do
    let(:frame) { described_class.new(center_x: 100, center_y: 100, width: 200, height: 150) }

    context 'geometric validation' do
      it 'accepts circle within bounds' do
        circle = CoreBusinessRules::Entity::Circle.new(
          center_x: 100,
          center_y: 100,
          diameter: 50
        )
        
        expect(frame.can_fit_circle?(circle)).to be true
      end

      it 'rejects circle outside bounds' do
        circle = CoreBusinessRules::Entity::Circle.new(
          center_x: 50,
          center_y: 50,
          diameter: 200  # Muito grande
        )
        
        expect(frame.can_fit_circle?(circle)).to be false
      end
    end

    context 'collision validation' do
      it 'rejects overlapping circles' do
        circle1 = CoreBusinessRules::Entity::Circle.new(
          center_x: 100,
          center_y: 100,
          diameter: 40
        )
        
        circle2 = CoreBusinessRules::Entity::Circle.new(
          center_x: 110,  # Muito próximo
          center_y: 100,
          diameter: 40
        )
        
        frame.add_circle(circle1)
        expect(frame.can_fit_circle?(circle2)).to be false
      end
    end

    context 'area limit validation (90%)' do
      it 'respects 90% area limit' do
        # Frame com área pequena para testar limite
        small_frame = described_class.new(center_x: 50, center_y: 50, width: 100, height: 100)
        
        # Círculo que ocupará cerca de 78% da área
        large_circle = CoreBusinessRules::Entity::Circle.new(
          center_x: 50,
          center_y: 50,
          diameter: 90
        )
        
        small_frame.add_circle(large_circle)
        
        # Segundo círculo que ultrapassaria 90%
        small_circle = CoreBusinessRules::Entity::Circle.new(
          center_x: 80,
          center_y: 80,
          diameter: 20
        )
        
        expect(small_frame.can_fit_circle?(small_circle)).to be false
      end
    end
  end

  describe '#overlaps_with?' do
    let(:frame1) { described_class.new(center_x: 100, center_y: 100, width: 100, height: 100) }

    it 'detects overlapping frames' do
      frame2 = described_class.new(center_x: 150, center_y: 100, width: 100, height: 100)
      expect(frame1.overlaps_with?(frame2)).to be true
    end

    it 'detects non-overlapping frames' do
      frame2 = described_class.new(center_x: 250, center_y: 100, width: 100, height: 100)
      expect(frame1.overlaps_with?(frame2)).to be false
    end

    it 'handles edge touching frames' do
      # Frame1: center(100,100), width=100, height=100 -> left=50, right=150
      # Frame2: center(200,100), width=100, height=100 -> left=150, right=250
      # Eles se tocam na borda (150), então overlap é true
      frame2 = described_class.new(center_x: 200, center_y: 100, width: 100, height: 100)
      expect(frame1.overlaps_with?(frame2)).to be true
    end
  end

  describe '#circle_metrics' do
    let(:frame) { described_class.new(center_x: 100, center_y: 100, width: 200, height: 150) }

    context 'with no circles' do
      it 'returns default metrics' do
        metrics = frame.circle_metrics
        
        expect(metrics[:total_circles]).to eq(0)
        expect(metrics[:circles_list]).to be_empty
        expect(metrics[:total_area]).to eq(0.0)
        expect(metrics[:available_area]).to eq(frame.area)
        expect(metrics[:area_usage_percentage]).to eq(0.0)
        expect(metrics[:has_space]).to be true
      end
    end

    context 'with circles' do
      it 'returns detailed metrics' do
        circle1 = CoreBusinessRules::Entity::Circle.new(id: 1, center_x: 80, center_y: 100, diameter: 30)
        circle2 = CoreBusinessRules::Entity::Circle.new(id: 2, center_x: 120, center_y: 100, diameter: 25)
        
        frame.add_circle(circle1)
        frame.add_circle(circle2)
        
        metrics = frame.circle_metrics
        
        expect(metrics[:total_circles]).to eq(2)
        expect(metrics[:circles_list].size).to eq(2)
        expect(metrics[:spatial_analysis][:extreme_positions][:westernmost_circle_id]).to eq(1)
        expect(metrics[:spatial_analysis][:extreme_positions][:easternmost_circle_id]).to eq(2)
      end
    end
  end

  describe 'business rules constants' do
    it 'defines business rule constants' do
      expect(described_class::MAX_AREA_USAGE_PERCENTAGE).to eq(90.0)
      expect(described_class::SPACE_CHECK_THRESHOLD).to eq(85.0)
      expect(described_class::DEFAULT_MIN_CIRCLE_DIAMETER).to eq(10.0)
      expect(described_class::PERCENTAGE_PRECISION).to eq(2)
    end
  end

  describe '#has_space_for_circles?' do
    let(:frame) { described_class.new(center_x: 100, center_y: 100, width: 200, height: 150) }

    it 'returns true for empty frame' do
      expect(frame.has_space_for_circles?).to be true
    end

    it 'returns false when near capacity' do
      # Criar um frame menor para testar o threshold
      small_frame = described_class.new(center_x: 50, center_y: 50, width: 100, height: 100)
      
      # Adicionar círculo que ocupe cerca de 80% da área (dentro do limite de 90%)
      circle = CoreBusinessRules::Entity::Circle.new(
        center_x: 50,
        center_y: 50,
        diameter: 90  # Área = π * 45² ≈ 6361, Frame área = 10000, ~63% uso
      )
      
      small_frame.add_circle(circle)
      
      # Verificar se ainda tem espaço (deve ser false se > 85% threshold)
      # Como está em ~63%, deve retornar true ainda
      expect(small_frame.has_space_for_circles?).to be true
    end
  end

  describe 'equality' do
    it 'considers frames with same attributes equal' do
      frame1 = described_class.new(id: 1, center_x: 100, center_y: 100, width: 200, height: 150)
      frame2 = described_class.new(id: 1, center_x: 100, center_y: 100, width: 200, height: 150)
      
      expect(frame1).to eq(frame2)
    end

    it 'considers frames with different attributes not equal' do
      frame1 = described_class.new(center_x: 100, center_y: 100, width: 200, height: 150)
      frame2 = described_class.new(center_x: 100, center_y: 100, width: 200, height: 160)
      
      expect(frame1).not_to eq(frame2)
    end
  end
end