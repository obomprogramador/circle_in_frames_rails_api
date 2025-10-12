# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CoreBusinessRules::Usecase::FrameManagementUsecase do
  let(:frame_repository) { instance_double('FrameRepository') }
  let(:circle_repository) { instance_double('CircleRepository') }
  let(:usecase) { described_class.new(frame_repository: frame_repository, circle_repository: circle_repository) }

  describe '#create_frame' do
    let(:valid_input) do
      CoreBusinessRules::Usecase::Dto::CreateFrameInputDto.new(
        center_x: 100,
        center_y: 100,
        width: 200,
        height: 150
      )
    end

    context 'with valid input' do
      it 'creates frame successfully' do
        frame = CoreBusinessRules::Entity::Frame.new(
          id: 1,
          center_x: 100,
          center_y: 100,
          width: 200,
          height: 150
        )

        allow(frame_repository).to receive(:find_overlapping_frames).and_return([])
        allow(frame_repository).to receive(:save).and_return(frame)
        allow(frame_repository).to receive(:find_by_id).and_return(frame)

        result = usecase.create_frame(valid_input)

        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::FrameOutputDto)
        expect(result.success?).to be true
        expect(result.width).to eq(200.0)
        expect(result.height).to eq(150.0)
      end

      it 'processes circles when provided' do
        frame = CoreBusinessRules::Entity::Frame.new(
          id: 1,
          center_x: 100,
          center_y: 100,
          width: 200,
          height: 150
        )

        input_with_circles = CoreBusinessRules::Usecase::Dto::CreateFrameInputDto.new(
          center_x: 100,
          center_y: 100,
          width: 200,
          height: 150,
          circles: [
            { center_x: 100, center_y: 100, diameter: 50 }
          ]
        )

        circle = CoreBusinessRules::Entity::Circle.new(
          id: 1,
          center_x: 100,
          center_y: 100,
          diameter: 50
        )

        allow(frame_repository).to receive(:find_overlapping_frames).and_return([])
        allow(frame_repository).to receive(:save).and_return(frame)
        allow(circle_repository).to receive(:save).and_return(circle)
        allow(frame_repository).to receive(:find_by_id).and_return(frame)

        result = usecase.create_frame(input_with_circles)

        expect(result.success?).to be true
        expect(circle_repository).to have_received(:save)
      end
    end

    context 'with invalid input' do
      it 'returns validation error for nil input' do
        result = usecase.create_frame(nil)

        expect(result.success?).to be false
        expect(result.errors).not_to be_empty
      end

      it 'returns error when frame overlaps existing frame' do
        overlapping_frame = CoreBusinessRules::Entity::Frame.new(
          id: 2,
          center_x: 150,
          center_y: 100,
          width: 100,
          height: 100
        )

        allow(frame_repository).to receive(:find_overlapping_frames).and_return([ overlapping_frame ])

        result = usecase.create_frame(valid_input)

        expect(result.success?).to be false
        expect(result.errors.first.code).to eq('FRAME_OVERLAP')
      end
    end

    context 'with repository errors' do
      it 'handles repository save errors' do
        allow(frame_repository).to receive(:find_overlapping_frames).and_return([])
        allow(frame_repository).to receive(:save).and_raise(StandardError.new('Database error'))

        result = usecase.create_frame(valid_input)

        expect(result.success?).to be false
        expect(result.message).to include('Failed to create frame')
      end
    end
  end

  describe '#get_frame' do
    let(:get_input) do
      CoreBusinessRules::Usecase::Dto::GetFrameInputDto.new(id: 1)
    end

    context 'when frame exists' do
      it 'returns frame with metrics' do
        frame = CoreBusinessRules::Entity::Frame.new(
          id: 1,
          center_x: 100,
          center_y: 100,
          width: 200,
          height: 150
        )

        allow(frame_repository).to receive(:find_by_id).with(1).and_return(frame)

        result = usecase.get_frame(get_input)

        expect(result.success?).to be true
        expect(result).to be_a(CoreBusinessRules::Usecase::Dto::FrameOutputDto)
        expect(result.id).to eq(1)
      end
    end

    context 'when frame does not exist' do
      it 'returns not found error' do
        allow(frame_repository).to receive(:find_by_id).with(1).and_return(nil)

        result = usecase.get_frame(get_input)

        expect(result.success?).to be false
        expect(result.errors.first.code).to eq('FRAME_NOT_FOUND')
      end
    end

    context 'with invalid input' do
      it 'returns validation error' do
        result = usecase.get_frame(nil)

        expect(result.success?).to be false
        expect(result.message).to eq('Invalid input')
      end
    end
  end

  describe '#delete_frame' do
    let(:delete_input) do
      CoreBusinessRules::Usecase::Dto::DeleteFrameInputDto.new(id: 1)
    end

    context 'when frame exists and has no circles' do
      it 'deletes frame successfully' do
        frame = CoreBusinessRules::Entity::Frame.new(
          id: 1,
          center_x: 100,
          center_y: 100,
          width: 200,
          height: 150
        )

        allow(frame_repository).to receive(:find_by_id).with(1).and_return(frame)
        allow(frame_repository).to receive(:has_circles?).with(1).and_return(false)
        allow(frame_repository).to receive(:delete).with(1).and_return(true)

        result = usecase.delete_frame(delete_input)

        expect(result.success?).to be true
        expect(frame_repository).to have_received(:delete).with(1)
      end
    end

    context 'when frame has associated circles' do
      it 'returns business rule error' do
        frame = CoreBusinessRules::Entity::Frame.new(
          id: 1,
          center_x: 100,
          center_y: 100,
          width: 200,
          height: 150
        )

        allow(frame_repository).to receive(:find_by_id).with(1).and_return(frame)
        allow(frame_repository).to receive(:has_circles?).with(1).and_return(true)

        result = usecase.delete_frame(delete_input)

        expect(result.success?).to be false
        expect(result.errors.first.code).to eq('FRAME_HAS_CIRCLES')
      end
    end

    context 'when frame does not exist' do
      it 'returns not found error' do
        allow(frame_repository).to receive(:find_by_id).with(1).and_return(nil)

        result = usecase.delete_frame(delete_input)

        expect(result.success?).to be false
        expect(result.errors.first.code).to eq('FRAME_NOT_FOUND')
      end
    end
  end

  describe 'business rule validation' do
    it 'enforces frame overlap prevention' do
      existing_frame = CoreBusinessRules::Entity::Frame.new(
        id: 1,
        center_x: 100,
        center_y: 100,
        width: 100,
        height: 100
      )

      new_frame_input = CoreBusinessRules::Usecase::Dto::CreateFrameInputDto.new(
        center_x: 150,
        center_y: 100,
        width: 100,
        height: 100
      )

      allow(frame_repository).to receive(:find_overlapping_frames).and_return([ existing_frame ])

      result = usecase.create_frame(new_frame_input)

      expect(result.success?).to be false
      expect(result.errors.first.message).to include('overlaps with existing frames')
    end

    it 'validates circle fitting in frame' do
      frame = CoreBusinessRules::Entity::Frame.new(
        id: 1,
        center_x: 100,
        center_y: 100,
        width: 100,
        height: 100
      )

      input_with_large_circle = CoreBusinessRules::Usecase::Dto::CreateFrameInputDto.new(
        center_x: 100,
        center_y: 100,
        width: 100,
        height: 100,
        circles: [
          { center_x: 100, center_y: 100, diameter: 200 }  # Muito grande
        ]
      )

      allow(frame_repository).to receive(:find_overlapping_frames).and_return([])
      allow(frame_repository).to receive(:save).and_return(frame)

      result = usecase.create_frame(input_with_large_circle)

      expect(result.success?).to be false
      expect(result.errors.first.code).to eq('CIRCLE_DOES_NOT_FIT')
    end
  end

  describe 'error handling' do
    let(:valid_input) do
      CoreBusinessRules::Usecase::Dto::CreateFrameInputDto.new(
        center_x: 100,
        center_y: 100,
        width: 200,
        height: 150
      )
    end

    it 'handles ArgumentError gracefully' do
      allow(frame_repository).to receive(:find_overlapping_frames).and_raise(ArgumentError.new('Invalid argument'))

      result = usecase.create_frame(valid_input)

      expect(result.success?).to be false
      expect(result.message).to eq('Invalid argument')
    end

    it 'handles general StandardError' do
      allow(frame_repository).to receive(:find_overlapping_frames).and_raise(StandardError.new('Unexpected error'))

      result = usecase.create_frame(valid_input)

      expect(result.success?).to be false
      expect(result.message).to include('Failed to create frame')
    end
  end
end
