# frozen_string_literal: true

require 'spec_helper'
require_relative '../../core_business_rules/usecase/dto/output_dto'
require_relative '../../core_business_rules/entity/square'
require_relative '../../core_business_rules/entity/circle'

RSpec.describe 'CoreBusinessRules::Usecase::Dto Output DTOs' do
  describe CoreBusinessRules::Usecase::Dto::SquareOutputDto do
    let(:circle1) do
      CoreBusinessRules::Entity::Circle.new(
        id: 1,
        center_x: 25,
        center_y: 25,
        diameter: 20,
        square_id: 1
      )
    end

    let(:circle2) do
      CoreBusinessRules::Entity::Circle.new(
        id: 2,
        center_x: 75,
        center_y: 75,
        diameter: 30,
        square_id: 1
      )
    end

    let(:square_without_circles) do
      CoreBusinessRules::Entity::Square.new(
        id: 1,
        center_x: 50,
        center_y: 50,
        width: 100,
        height: 100,
        circles: []
      )
    end

    let(:square_with_circles) do
      CoreBusinessRules::Entity::Square.new(
        id: 1,
        center_x: 50,
        center_y: 50,
        width: 100,
        height: 100,
        circles: [circle1, circle2]
      )
    end

    context 'basic initialization' do
      it 'creates DTO from square without circles' do
        dto = described_class.new(square: square_without_circles)

        expect(dto.id).to eq(1)
        expect(dto.center_x).to eq(50)
        expect(dto.center_y).to eq(50)
        expect(dto.width).to eq(100)
        expect(dto.height).to eq(100)
        expect(dto.area).to eq(10000.0)
        expect(dto.circles_total_area).to eq(0.0)
        expect(dto.available_area).to eq(10000.0)
        expect(dto.area_usage_percentage).to eq(0.0)
        expect(dto.has_space_for_more_circles).to be true
        expect(dto.circles).to be_nil
        expect(dto.metrics).to be_nil
        expect(dto.success?).to be true
      end

      it 'creates DTO from square with circles' do
        dto = described_class.new(square: square_with_circles)

        expected_circle1_area = Math::PI * (10**2) # radius = 10
        expected_circle2_area = Math::PI * (15**2) # radius = 15
        expected_total_area = expected_circle1_area + expected_circle2_area

        expect(dto.id).to eq(1)
        expect(dto.circles_total_area).to be_within(0.01).of(expected_total_area.round(2))
        expect(dto.available_area).to be_within(0.01).of((10000 - expected_total_area).round(2))
        expect(dto.area_usage_percentage).to be > 0
        expect(dto.success?).to be true
      end
    end

    context 'with include_circles flag' do
      it 'includes circles data when flag is true' do
        dto = described_class.new(square: square_with_circles, include_circles: true)

        expect(dto.circles).to be_an(Array)
        expect(dto.circles.size).to eq(2)
        expect(dto.circles.first).to be_a(CoreBusinessRules::Usecase::Dto::CircleOutputDto)
        expect(dto.circles.first.id).to eq(1)
        expect(dto.circles.last.id).to eq(2)
      end

      it 'does not include circles data when flag is false' do
        dto = described_class.new(square: square_with_circles, include_circles: false)

        expect(dto.circles).to be_nil
      end
    end

    context 'with include_metrics flag' do
      it 'includes metrics when flag is true' do
        # Mock the circle_metrics method on the square
        allow(square_with_circles).to receive(:circle_metrics).and_return({ total_circles: 2, avg_diameter: 25 })
        
        dto = described_class.new(square: square_with_circles, include_metrics: true)

        expect(dto.metrics).to eq({ total_circles: 2, avg_diameter: 25 })
      end

      it 'does not include metrics when flag is false' do
        dto = described_class.new(square: square_with_circles, include_metrics: false)

        expect(dto.metrics).to be_nil
      end
    end

    context 'data precision' do
      it 'rounds area values to 2 decimal places' do
        # Create a square with dimensions that would produce many decimal places
        square_with_decimals = CoreBusinessRules::Entity::Square.new(
          id: 1,
          center_x: 33.333,
          center_y: 44.444,
          width: 77.777,
          height: 88.888,
          circles: []
        )

        dto = described_class.new(square: square_with_decimals)

        # Check that values are properly rounded
        expect(dto.area).to be_a(Float)
        expect(dto.area.to_s.split('.').last.length).to be <= 2
        expect(dto.circles_total_area).to be_a(Numeric) # Can be Integer 0 or Float
        expect(dto.available_area).to be_a(Float)
      end
    end
  end

  describe CoreBusinessRules::Usecase::Dto::CircleOutputDto do
    let(:circle) do
      CoreBusinessRules::Entity::Circle.new(
        id: 42,
        center_x: 30.5,
        center_y: 45.7,
        diameter: 25.6,
        square_id: 1
      )
    end

    context 'initialization' do
      it 'creates DTO from circle entity' do
        dto = described_class.new(circle: circle)

        expect(dto.id).to eq(42)
        expect(dto.center_x).to eq(30.5)
        expect(dto.center_y).to eq(45.7)
        expect(dto.diameter).to eq(25.6)
        expect(dto.radius).to eq(12.8) # diameter / 2
        expect(dto.area).to be_within(0.01).of((Math::PI * (12.8**2)).round(2))
        expect(dto.success?).to be true
      end

      it 'rounds area to 2 decimal places' do
        dto = described_class.new(circle: circle)

        expect(dto.area).to be_a(Float)
        # Check that area is properly rounded
        expect(dto.area.to_s.split('.').last.length).to be <= 2
      end
    end

    context 'calculated properties' do
      it 'correctly calculates radius from diameter' do
        dto = described_class.new(circle: circle)

        expect(dto.radius).to eq(circle.diameter / 2.0)
      end

      it 'correctly calculates area using circle entity formula' do
        dto = described_class.new(circle: circle)
        expected_area = circle.area.round(2)

        expect(dto.area).to eq(expected_area)
      end
    end
  end

  describe CoreBusinessRules::Usecase::Dto::ErrorOutputDto do
    let(:validation_error) do
      CoreBusinessRules::Usecase::Dto::ValidationError.new(
        field: 'width',
        message: 'Width must be positive',
        code: 'INVALID_WIDTH'
      )
    end

    let(:business_error) do
      CoreBusinessRules::Usecase::Dto::BusinessRuleError.new(
        message: 'Square exceeds maximum allowed area',
        code: 'MAX_AREA_EXCEEDED',
        context: { max_area: 1000, current_area: 1200 }
      )
    end

    context 'initialization with arrays' do
      it 'creates error DTO with array of errors' do
        dto = described_class.new(errors: [validation_error, business_error])

        expect(dto.errors).to be_an(Array)
        expect(dto.errors.size).to eq(2)
        expect(dto.errors.first).to eq(validation_error)
        expect(dto.errors.last).to eq(business_error)
        expect(dto.message).to be_nil
        expect(dto.success?).to be false
      end

      it 'creates error DTO with message' do
        dto = described_class.new(
          errors: [validation_error],
          message: 'Operation failed due to validation errors'
        )

        expect(dto.message).to eq('Operation failed due to validation errors')
        expect(dto.errors.size).to eq(1)
        expect(dto.success?).to be false
      end
    end

    context 'initialization with single error' do
      it 'converts single error to array' do
        dto = described_class.new(errors: validation_error)

        expect(dto.errors).to be_an(Array)
        expect(dto.errors.size).to eq(1)
        expect(dto.errors.first).to eq(validation_error)
      end
    end

    context 'error management' do
      it 'allows adding errors dynamically' do
        dto = described_class.new(errors: [validation_error])
        dto.add_error(business_error)

        expect(dto.errors.size).to eq(2)
        expect(dto.errors).to include(validation_error)
        expect(dto.errors).to include(business_error)
      end

      it 'handles empty errors array' do
        dto = described_class.new(errors: [])

        expect(dto.errors).to be_an(Array)
        expect(dto.errors).to be_empty
        expect(dto.success?).to be false
      end
    end

    context 'default values' do
      it 'initializes with default empty errors array' do
        dto = described_class.new

        expect(dto.errors).to be_an(Array)
        expect(dto.errors).to be_empty
        expect(dto.message).to be_nil
        expect(dto.success?).to be false
      end
    end
  end

  describe CoreBusinessRules::Usecase::Dto::ValidationError do
    context 'initialization' do
      it 'creates validation error with all parameters' do
        error = described_class.new(
          field: 'diameter',
          message: 'Diameter must be positive',
          code: 'POSITIVE_DIAMETER_REQUIRED'
        )

        expect(error.field).to eq('diameter')
        expect(error.message).to eq('Diameter must be positive')
        expect(error.code).to eq('POSITIVE_DIAMETER_REQUIRED')
      end

      it 'creates validation error without code' do
        error = described_class.new(
          field: 'center_x',
          message: 'Center X coordinate is required'
        )

        expect(error.field).to eq('center_x')
        expect(error.message).to eq('Center X coordinate is required')
        expect(error.code).to be_nil
      end
    end

    context 'serialization' do
      it 'converts to hash with all fields' do
        error = described_class.new(
          field: 'height',
          message: 'Height cannot be zero',
          code: 'NON_ZERO_HEIGHT'
        )

        hash = error.to_h

        expect(hash).to eq({
          field: 'height',
          message: 'Height cannot be zero',
          code: 'NON_ZERO_HEIGHT'
        })
      end

      it 'converts to hash excluding nil values' do
        error = described_class.new(
          field: 'width',
          message: 'Width is invalid'
        )

        hash = error.to_h

        expect(hash).to eq({
          field: 'width',
          message: 'Width is invalid'
        })
        expect(hash.key?(:code)).to be false
      end
    end
  end

  describe CoreBusinessRules::Usecase::Dto::BusinessRuleError do
    context 'initialization' do
      it 'creates business error with all parameters' do
        error = described_class.new(
          message: 'Cannot place overlapping circles',
          code: 'CIRCLE_OVERLAP_DETECTED',
          context: { 
            circle1_id: 1, 
            circle2_id: 2, 
            overlap_area: 15.5 
          }
        )

        expect(error.message).to eq('Cannot place overlapping circles')
        expect(error.code).to eq('CIRCLE_OVERLAP_DETECTED')
        expect(error.context).to eq({
          circle1_id: 1,
          circle2_id: 2,
          overlap_area: 15.5
        })
      end

      it 'creates business error with minimal parameters' do
        error = described_class.new(message: 'Operation not allowed')

        expect(error.message).to eq('Operation not allowed')
        expect(error.code).to be_nil
        expect(error.context).to eq({})
      end

      it 'handles nil context gracefully' do
        error = described_class.new(
          message: 'Business rule violation',
          code: 'RULE_VIOLATION',
          context: nil
        )

        expect(error.context).to be_nil
      end
    end

    context 'serialization' do
      it 'converts to hash with all fields' do
        error = described_class.new(
          message: 'Maximum area usage exceeded',
          code: 'MAX_USAGE_EXCEEDED',
          context: { current_usage: 95, max_allowed: 90 }
        )

        hash = error.to_h

        expect(hash).to eq({
          message: 'Maximum area usage exceeded',
          code: 'MAX_USAGE_EXCEEDED',
          context: { current_usage: 95, max_allowed: 90 }
        })
      end

      it 'converts to hash excluding nil values' do
        error = described_class.new(message: 'Generic business error')

        hash = error.to_h

        expect(hash).to eq({
          message: 'Generic business error',
          context: {}
        })
        expect(hash.key?(:code)).to be false
        expect(hash.key?(:context)).to be true
      end

      it 'includes empty context in hash' do
        error = described_class.new(
          message: 'Error with empty context',
          code: 'EMPTY_CONTEXT',
          context: {}
        )

        hash = error.to_h

        expect(hash).to eq({
          message: 'Error with empty context',
          code: 'EMPTY_CONTEXT',
          context: {}
        })
        expect(hash.key?(:context)).to be true
      end
    end
  end
end