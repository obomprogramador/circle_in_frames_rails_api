# frozen_string_literal: true

require 'spec_helper'
require_relative '../../core_business_rules/usecase/circle_management_usecase'
require_relative '../../core_business_rules/usecase/dto/input_dto'
require_relative '../../core_business_rules/usecase/dto/output_dto'
require_relative '../../core_business_rules/entity/circle'
require_relative '../../core_business_rules/entity/square'

RSpec.describe CoreBusinessRules::Usecase::CircleManagementUsecase do
  let(:square_repository_mock) { double('SquareRepository') }
  let(:circle_repository_mock) { double('CircleRepository') }
  let(:usecase) { described_class.new(square_repository: square_repository_mock, circle_repository: circle_repository_mock) }

  let(:square) do
    CoreBusinessRules::Entity::Square.new(
      id: 1,
      center_x: 50,
      center_y: 50,
      width: 100,
      height: 100
    )
  end

  describe '#create_circle' do
    let(:dto) do
      CoreBusinessRules::Usecase::Dto::CreateCircleInputDto.new(
        square_id: 1,
        center_x: 50,
        center_y: 50,
        diameter: 20
      )
    end

    context 'with valid data' do
      it 'creates and saves circle successfully' do
        saved_circle = CoreBusinessRules::Entity::Circle.new(
          id: 123,
          center_x: 50,
          center_y: 50,
          diameter: 20,
          square_id: 1
        )

        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(square)
        expect(circle_repository_mock).to receive(:save).with(kind_of(CoreBusinessRules::Entity::Circle), 1).and_return(saved_circle)

        result = usecase.create_circle(dto)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::CircleOutputDto)
        expect(result.success?).to be true
        expect(result.id).to eq(123)
        expect(result.center_x).to eq(50)
        expect(result.center_y).to eq(50)
        expect(result.diameter).to eq(20)
      end

      it 'validates circle fits within square boundaries' do
        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(square)
        expect(circle_repository_mock).to receive(:save).and_return(
          CoreBusinessRules::Entity::Circle.new(
            id: 123,
            center_x: 50,
            center_y: 50,
            diameter: 20,
            square_id: 1
          )
        )

        result = usecase.create_circle(dto)
        expect(result.success?).to be true
      end

      it 'checks for collisions with existing circles' do
        existing_circle = CoreBusinessRules::Entity::Circle.new(
          id: 456,
          center_x: 50,
          center_y: 50,
          diameter: 15
        )
        square.add_circle(existing_circle)

        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(square)

        result = usecase.create_circle(dto)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("overlap")
      end
    end

    context 'with invalid data' do
      it 'returns validation error for invalid DTO type' do
        result = usecase.create_circle("invalid")
        
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.errors).not_to be_empty
      end

      it 'returns error when square does not exist' do
        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(nil)

        result = usecase.create_circle(dto)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("Square not found")
      end

      it 'validates DTO on creation' do
        expect {
          CoreBusinessRules::Usecase::Dto::CreateCircleInputDto.new(
            square_id: nil,
            center_x: 50,
            center_y: 50,
            diameter: 20
          )
        }.to raise_error(ArgumentError, "square_id is required")
      end

      it 'validates diameter must be positive' do
        expect {
          CoreBusinessRules::Usecase::Dto::CreateCircleInputDto.new(
            square_id: 1,
            center_x: 50,
            center_y: 50,
            diameter: 0
          )
        }.to raise_error(ArgumentError, "diameter must be greater than 0")
      end
    end

    context 'when circle does not fit in square' do
      let(:large_circle_dto) do
        CoreBusinessRules::Usecase::Dto::CreateCircleInputDto.new(
          square_id: 1,
          center_x: 50,
          center_y: 50,
          diameter: 120  # Too large for 100x100 square
        )
      end

      it 'returns business rule error' do
        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(square)

        result = usecase.create_circle(large_circle_dto)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("within the square boundaries")
      end
    end

    context 'when repository fails' do
      it 'propagates repository errors' do
        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(square)
        expect(circle_repository_mock).to receive(:save).and_raise(StandardError.new("Database error"))

        result = usecase.create_circle(dto)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("Database error")
      end
    end
  end

  describe '#get_circle' do
    context 'when circle exists' do
      it 'returns the circle' do
        expected_circle = CoreBusinessRules::Entity::Circle.new(
          id: 123,
          center_x: 50,
          center_y: 50,
          diameter: 20
        )

        expect(circle_repository_mock).to receive(:find_by_id).with(123).and_return(expected_circle)

        result = usecase.get_circle(123)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::CircleOutputDto)
        expect(result.success?).to be true
        expect(result.id).to eq(123)
      end
    end

    context 'when circle does not exist' do
      it 'returns error' do
        expect(circle_repository_mock).to receive(:find_by_id).with(999).and_return(nil)

        result = usecase.get_circle(999)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("not found")
      end
    end
  end

  describe '#delete_circle' do
    context 'when circle exists' do
      it 'deletes circle successfully' do
        existing_circle = CoreBusinessRules::Entity::Circle.new(
          id: 123,
          center_x: 50,
          center_y: 50,
          diameter: 20
        )

        expect(circle_repository_mock).to receive(:find_by_id).with(123).and_return(existing_circle)
        expect(circle_repository_mock).to receive(:delete).with(123).and_return(true)

        result = usecase.delete_circle(123)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::CircleOutputDto)
        expect(result.success?).to be true
        expect(result.id).to eq(123)
      end
    end

    context 'when circle does not exist' do
      it 'returns error' do
        expect(circle_repository_mock).to receive(:find_by_id).with(999).and_return(nil)

        result = usecase.delete_circle(999)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("not found")
      end
    end
  end

  describe '#list_circles_by_square' do
    context 'when square exists' do
      it 'returns circles for the square' do
        circles = [
          CoreBusinessRules::Entity::Circle.new(
            id: 1,
            center_x: 30,
            center_y: 30,
            diameter: 15
          ),
          CoreBusinessRules::Entity::Circle.new(
            id: 2,
            center_x: 70,
            center_y: 70,
            diameter: 10
          )
        ]

        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(square)
        expect(circle_repository_mock).to receive(:find_by_square_id).with(1).and_return(circles)

        result = usecase.list_circles_by_square(1)

        expect(result[:success]).to be true
        expect(result[:circles].length).to eq(2)
        expect(result[:count]).to eq(2)
        expect(result[:circles].first).to be_a(CoreBusinessRules::Usecase::Dto::CircleOutputDto)
      end

      it 'returns empty list when square has no circles' do
        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(square)
        expect(circle_repository_mock).to receive(:find_by_square_id).with(1).and_return([])

        result = usecase.list_circles_by_square(1)

        expect(result[:success]).to be true
        expect(result[:circles]).to be_empty
        expect(result[:count]).to eq(0)
      end
    end

    context 'when square does not exist' do
      it 'returns error' do
        expect(square_repository_mock).to receive(:find_by_id).with(999).and_return(nil)

        result = usecase.list_circles_by_square(999)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.message).to include("not found")
      end
    end
  end

  describe '#update_circle' do
    let(:update_dto) do
      CoreBusinessRules::Usecase::Dto::UpdateCircleInputDto.new(
        id: 123,
        center_x: 60,
        center_y: 60,
        diameter: 25
      )
    end

    context 'when circle exists' do
      it 'updates circle successfully' do
        existing_circle = CoreBusinessRules::Entity::Circle.new(
          id: 123,
          center_x: 50,
          center_y: 50,
          diameter: 20,
          square_id: 1
        )

        updated_circle = CoreBusinessRules::Entity::Circle.new(
          id: 123,
          center_x: 60,
          center_y: 60,
          diameter: 25,
          square_id: 1
        )

        expect(circle_repository_mock).to receive(:find_by_id).with(123).and_return(existing_circle)
        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(square)
        expect(circle_repository_mock).to receive(:update).with(123, kind_of(CoreBusinessRules::Entity::Circle)).and_return(updated_circle)

        result = usecase.update_circle(update_dto)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::CircleOutputDto)
        expect(result.success?).to be true
        expect(result.center_x).to eq(60)
        expect(result.center_y).to eq(60)
        expect(result.diameter).to eq(25)
      end
    end

    context 'when circle does not exist' do
      it 'returns error' do
        expect(circle_repository_mock).to receive(:find_by_id).with(123).and_return(nil)

        result = usecase.update_circle(update_dto)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("not found")
      end
    end

    context 'with invalid input' do
      it 'returns validation error for invalid DTO type' do
        result = usecase.update_circle("invalid")
        
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.errors).not_to be_empty
      end
    end
  end

  describe '#list_circles_with_filters' do
    let(:filter_dto) do
      CoreBusinessRules::Usecase::Dto::CircleFilterInputDto.new(
        center_x: 50,
        center_y: 50,
        radius: 30
      )
    end

    context 'with spatial filter' do
      it 'returns circles within the specified area' do
        circles = [
          CoreBusinessRules::Entity::Circle.new(
            id: 1,
            center_x: 45,
            center_y: 45,
            diameter: 10
          ),
          CoreBusinessRules::Entity::Circle.new(
            id: 2,
            center_x: 100,
            center_y: 100,
            diameter: 10
          )
        ]

        expect(circle_repository_mock).to receive(:find_all).and_return(circles)

        result = usecase.list_circles_with_filters(filter_dto)

        expect(result[:success]).to be true
        expect(result[:circles].length).to eq(1)  # Only the first circle should be within range
        expect(result[:filters][:spatial]).to be true
        expect(result[:filters][:frame]).to be false
      end
    end

    context 'with frame filter' do
      let(:frame_filter_dto) do
        CoreBusinessRules::Usecase::Dto::CircleFilterInputDto.new(frame_id: 1)
      end

      it 'returns circles for specific square' do
        circles = [
          CoreBusinessRules::Entity::Circle.new(
            id: 1,
            center_x: 30,
            center_y: 30,
            diameter: 15
          )
        ]

        expect(square_repository_mock).to receive(:find_by_id).with(1).and_return(square)
        expect(circle_repository_mock).to receive(:find_by_square_id).with(1).and_return(circles)

        result = usecase.list_circles_with_filters(frame_filter_dto)

        expect(result[:success]).to be true
        expect(result[:circles].length).to eq(1)
        expect(result[:filters][:spatial]).to be false
        expect(result[:filters][:frame]).to be true
      end
    end

    context 'with invalid input' do
      it 'returns validation error for invalid DTO type' do
        result = usecase.list_circles_with_filters("invalid")
        
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.errors).not_to be_empty
      end
    end
  end
end