# frozen_string_literal: true

require 'spec_helper'
require_relative '../../core_business_rules/usecase/dto/input_dto'

RSpec.describe 'CoreBusinessRules::Usecase::Dto Input DTOs' do
  describe CoreBusinessRules::Usecase::Dto::CreateSquareInputDto do
    context 'with valid parameters' do
      it 'creates DTO successfully' do
        dto = described_class.new(
          center_x: 50,
          center_y: 60,
          width: 100,
          height: 80
        )

        expect(dto.center_x).to eq(50)
        expect(dto.center_y).to eq(60)
        expect(dto.width).to eq(100)
        expect(dto.height).to eq(80)
        expect(dto.circles).to eq([])
      end

      it 'accepts optional circles parameter' do
        dto = described_class.new(
          center_x: 50,
          center_y: 60,
          width: 100,
          height: 80,
          circles: ['circle1']
        )

        expect(dto.circles).to eq(['circle1'])
      end
    end

    context 'with invalid parameters' do
      it 'raises error for missing center_x' do
        expect {
          described_class.new(
            center_x: nil,
            center_y: 60,
            width: 100,
            height: 80
          )
        }.to raise_error(ArgumentError, "center_x is required")
      end

      it 'raises error for missing center_y' do
        expect {
          described_class.new(
            center_x: 50,
            center_y: nil,
            width: 100,
            height: 80
          )
        }.to raise_error(ArgumentError, "center_y is required")
      end

      it 'raises error for zero width' do
        expect {
          described_class.new(
            center_x: 50,
            center_y: 60,
            width: 0,
            height: 80
          )
        }.to raise_error(ArgumentError, "width must be greater than 0")
      end

      it 'raises error for negative height' do
        expect {
          described_class.new(
            center_x: 50,
            center_y: 60,
            width: 100,
            height: -10
          )
        }.to raise_error(ArgumentError, "height must be greater than 0")
      end
    end
  end

  describe CoreBusinessRules::Usecase::Dto::CreateCircleInputDto do
    context 'with valid parameters' do
      it 'creates DTO successfully' do
        dto = described_class.new(
          square_id: 1,
          center_x: 25,
          center_y: 25,
          diameter: 20
        )

        expect(dto.square_id).to eq(1)
        expect(dto.center_x).to eq(25)
        expect(dto.center_y).to eq(25)
        expect(dto.diameter).to eq(20)
      end
    end

    context 'with invalid parameters' do
      it 'raises error for missing square_id' do
        expect {
          described_class.new(
            square_id: nil,
            center_x: 25,
            center_y: 25,
            diameter: 20
          )
        }.to raise_error(ArgumentError, "square_id is required")
      end

      it 'raises error for zero diameter' do
        expect {
          described_class.new(
            square_id: 1,
            center_x: 25,
            center_y: 25,
            diameter: 0
          )
        }.to raise_error(ArgumentError, "diameter must be greater than 0")
      end
    end
  end

  describe CoreBusinessRules::Usecase::Dto::GetSquareInputDto do
    it 'creates DTO with id' do
      dto = described_class.new(id: 123)
      expect(dto.id).to eq(123)
    end

    it 'raises error for missing id' do
      expect {
        described_class.new(id: nil)
      }.to raise_error(ArgumentError, "id is required")
    end
  end

  describe CoreBusinessRules::Usecase::Dto::DeleteSquareInputDto do
    it 'creates DTO with id' do
      dto = described_class.new(id: 123)
      expect(dto.id).to eq(123)
    end

    it 'raises error for missing id' do
      expect {
        described_class.new(id: nil)
      }.to raise_error(ArgumentError, "id is required")
    end
  end

  describe CoreBusinessRules::Usecase::Dto::UpdateCircleInputDto do
    context 'with valid parameters' do
      it 'creates DTO with all parameters' do
        dto = described_class.new(
          id: 1,
          center_x: 30,
          center_y: 35,
          diameter: 25
        )

        expect(dto.id).to eq(1)
        expect(dto.center_x).to eq(30)
        expect(dto.center_y).to eq(35)
        expect(dto.diameter).to eq(25)
      end

      it 'creates DTO with optional parameters' do
        dto = described_class.new(id: 1, center_x: 30)

        expect(dto.id).to eq(1)
        expect(dto.center_x).to eq(30)
        expect(dto.center_y).to be_nil
        expect(dto.diameter).to be_nil
      end
    end

    context 'with invalid parameters' do
      it 'raises error for missing id' do
        expect {
          described_class.new(id: nil)
        }.to raise_error(ArgumentError, "id is required")
      end

      it 'raises error for zero diameter' do
        expect {
          described_class.new(id: 1, diameter: 0)
        }.to raise_error(ArgumentError, "diameter must be greater than 0")
      end
    end
  end

  describe CoreBusinessRules::Usecase::Dto::CircleFilterInputDto do
    context 'with valid parameters' do
      it 'creates filter with spatial parameters' do
        dto = described_class.new(
          center_x: 50,
          center_y: 50,
          radius: 25
        )

        expect(dto.center_x).to eq(50.0)
        expect(dto.center_y).to eq(50.0)
        expect(dto.radius).to eq(25.0)
        expect(dto.has_spatial_filter?).to be true
      end

      it 'creates filter with frame parameter' do
        dto = described_class.new(frame_id: 1)

        expect(dto.frame_id).to eq(1)
        expect(dto.has_frame_filter?).to be true
        expect(dto.has_spatial_filter?).to be false
      end

      it 'creates empty filter' do
        dto = described_class.new

        expect(dto.has_spatial_filter?).to be false
        expect(dto.has_frame_filter?).to be false
      end
    end

    context 'with invalid parameters' do
      it 'raises error for partial spatial filter' do
        expect {
          described_class.new(center_x: 50, center_y: 50)
        }.to raise_error(ArgumentError, "center_x, center_y and radius must all be provided for spatial filtering")
      end

      it 'raises error for zero radius' do
        expect {
          described_class.new(
            center_x: 50,
            center_y: 50,
            radius: 0
          )
        }.to raise_error(ArgumentError, "radius must be greater than 0")
      end
    end
  end
end