# frozen_string_literal: true

require 'spec_helper'
require_relative '../../core_business_rules/usecase/square_management_usecase'
require_relative '../../core_business_rules/usecase/dto/input_dto'
require_relative '../../core_business_rules/usecase/dto/output_dto'
require_relative '../../core_business_rules/entity/square'

RSpec.describe CoreBusinessRules::Usecase::SquareManagementUsecase do
  let(:square_repository_mock) { double('SquareRepository') }
  let(:circle_repository_mock) { double('CircleRepository') }
  let(:usecase) { described_class.new(square_repository: square_repository_mock, circle_repository: circle_repository_mock) }

  describe '#create_square' do
    let(:dto) do
      CoreBusinessRules::Usecase::Dto::CreateSquareInputDto.new(
        center_x: 50,
        center_y: 60,
        width: 100,
        height: 80
      )
    end

    context 'with valid data' do
      it 'creates and saves square successfully' do
        saved_square = CoreBusinessRules::Entity::Square.new(
          id: 123,
          center_x: 50,
          center_y: 60,
          width: 100,
          height: 80
        )

        expect(square_repository_mock).to receive(:find_overlapping_squares).with(kind_of(CoreBusinessRules::Entity::Square)).and_return([])
        expect(square_repository_mock).to receive(:save).with(kind_of(CoreBusinessRules::Entity::Square)).and_return(saved_square)
        expect(square_repository_mock).to receive(:find_by_id).with(123).and_return(saved_square)

        result = usecase.create_square(dto)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::SquareOutputDto)
        expect(result.success?).to be true
      end

      it 'passes correct attributes to repository' do
        saved_square = CoreBusinessRules::Entity::Square.new(
          id: 123,
          center_x: 50,
          center_y: 60,
          width: 100,
          height: 80
        )

        expect(square_repository_mock).to receive(:find_overlapping_squares).and_return([])
        expect(square_repository_mock).to receive(:save) do |square|
          expect(square.center_x).to eq(50.0)
          expect(square.center_y).to eq(60.0)
          expect(square.width).to eq(100.0)
          expect(square.height).to eq(80.0)
          saved_square
        end
        expect(square_repository_mock).to receive(:find_by_id).and_return(saved_square)

        result = usecase.create_square(dto)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::SquareOutputDto)
      end

      it 'checks for overlapping squares' do
        overlapping_square = CoreBusinessRules::Entity::Square.new(
          id: 456,
          center_x: 50,
          center_y: 60,
          width: 50,
          height: 50
        )

        expect(square_repository_mock).to receive(:find_overlapping_squares).with(kind_of(CoreBusinessRules::Entity::Square)).and_return([overlapping_square])

        result = usecase.create_square(dto)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("overlaps")
      end
    end

    context 'with invalid data' do
      it 'returns validation error for invalid DTO type' do
        result = usecase.create_square("invalid")
        
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("Invalid input")
      end
    end

    context 'when repository fails' do
      it 'propagates repository errors' do
        expect(square_repository_mock).to receive(:find_overlapping_squares).and_return([])
        expect(square_repository_mock).to receive(:save).and_raise(StandardError.new("Database error"))

        result = usecase.create_square(dto)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("Database error")
      end
    end
  end

  describe '#get_square' do
    context 'when square exists' do
      it 'returns the square' do
        dto = CoreBusinessRules::Usecase::Dto::GetSquareInputDto.new(id: 123)
        expected_square = CoreBusinessRules::Entity::Square.new(
          id: 123,
          center_x: 50,
          center_y: 60,
          width: 100,
          height: 80
        )

        expect(square_repository_mock).to receive(:find_by_id).with(123).and_return(expected_square)

        result = usecase.get_square(dto)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::SquareOutputDto)
        expect(result.success?).to be true
      end
    end

    context 'when square does not exist' do
      it 'returns error' do
        dto = CoreBusinessRules::Usecase::Dto::GetSquareInputDto.new(id: 999)
        expect(square_repository_mock).to receive(:find_by_id).with(999).and_return(nil)

        result = usecase.get_square(dto)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("not found")
      end
    end
  end

  describe '#delete_square' do
    context 'when square exists and has no circles' do
      it 'deletes square successfully' do
        dto = CoreBusinessRules::Usecase::Dto::DeleteSquareInputDto.new(id: 123)
        existing_square = CoreBusinessRules::Entity::Square.new(
          id: 123,
          center_x: 50,
          center_y: 60,
          width: 100,
          height: 80
        )

        expect(square_repository_mock).to receive(:find_by_id).with(123).and_return(existing_square)
        expect(square_repository_mock).to receive(:has_circles?).with(123).and_return(false)
        expect(square_repository_mock).to receive(:delete).with(123).and_return(true)

        result = usecase.delete_square(dto)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::SquareOutputDto)
        expect(result.success?).to be true
      end
    end

    context 'when square has circles' do
      it 'returns business rule error' do
        dto = CoreBusinessRules::Usecase::Dto::DeleteSquareInputDto.new(id: 123)
        existing_square = CoreBusinessRules::Entity::Square.new(
          id: 123,
          center_x: 50,
          center_y: 60,
          width: 100,
          height: 80
        )

        expect(square_repository_mock).to receive(:find_by_id).with(123).and_return(existing_square)
        expect(square_repository_mock).to receive(:has_circles?).with(123).and_return(true)

        result = usecase.delete_square(dto)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("circles")
      end
    end

    context 'when square does not exist' do
      it 'returns error' do
        dto = CoreBusinessRules::Usecase::Dto::DeleteSquareInputDto.new(id: 999)
        expect(square_repository_mock).to receive(:find_by_id).with(999).and_return(nil)

        result = usecase.delete_square(dto)
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::ErrorOutputDto)
        expect(result.success?).to be false
        expect(result.message).to include("not found")
      end
    end
  end
end