# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CleanFramesController, type: :request do
  describe "POST /clean_frames" do
    before(:each) do
      # Limpar dados de teste para garantir isolamento
      Circle.delete_all
      Frame.delete_all
    end
    
    context "with valid parameters" do
      let(:valid_params) do
        {
          frame: {
            center_x: 100.0,
            center_y: 100.0,
            width: 200.0,
            height: 200.0
          }
        }
      end

      it "creates a new frame" do
        expect {
          post '/clean_frames', params: valid_params, as: :json
        }.to change(Frame, :count).by(1)

        expect(response).to have_http_status(:created)
        json_response = JSON.parse(response.body)
        expect(json_response['success']).to be true
        expect(json_response['data']['center_x']).to eq(100.0)
        expect(json_response['data']['center_y']).to eq(100.0)
        expect(json_response['data']['width']).to eq(200.0)
        expect(json_response['data']['height']).to eq(200.0)
      end

      it "creates frame with circles" do
        params_with_circles = valid_params.deep_merge({
          frame: {
            circles: [
              { center_x: 80.0, center_y: 80.0, diameter: 30.0 },
              { center_x: 120.0, center_y: 120.0, diameter: 40.0 }
            ]
          }
        })

        expect {
          post '/clean_frames', params: params_with_circles, as: :json
        }.to change(Frame, :count).by(1).and change(Circle, :count).by(2)

        expect(response).to have_http_status(:created)
        json_response = JSON.parse(response.body)
        expect(json_response['data']['circles'].size).to eq(2)
        
        # Verify circles are properly associated
        created_frame = Frame.last
        expect(created_frame.circles.count).to eq(2)
      end

      it "returns proper response structure" do
        post '/clean_frames', params: valid_params, as: :json

        expect(response).to have_http_status(:created)
        json_response = JSON.parse(response.body)
        
        expect(json_response).to have_key('success')
        expect(json_response).to have_key('data')
        expect(json_response['data']).to have_key('id')
        expect(json_response['data']).to have_key('area')
        expect(json_response['data']).to have_key('circles_count')
      end
    end

    context "with invalid parameters" do
      it "returns validation error for missing width" do
        invalid_params = {
          frame: {
            center_x: 100.0,
            center_y: 100.0,
            height: 200.0
          }
        }

        post '/clean_frames', params: invalid_params, as: :json

        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        expect(json_response['success']).to be false
        expect(json_response['errors']).to be_present
      end

      it "returns validation error for zero width" do
        invalid_params = {
          frame: {
            center_x: 100.0,
            center_y: 100.0,
            width: 0,  # Invalid width
            height: 200.0
          }
        }

        post '/clean_frames', params: invalid_params, as: :json

        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        expect(json_response['success']).to be false
        expect(json_response['errors']).to be_present
      end

      it "returns business rule error for overlapping frame" do
        # Create first frame
        Frame.create!(center_x: 100, center_y: 100, width: 100, height: 100)

        # Try to create overlapping frame
        overlapping_params = {
          frame: {
            center_x: 110.0,
            center_y: 110.0,
            width: 100.0,
            height: 100.0
          }
        }

        post '/clean_frames', params: overlapping_params, as: :json

        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        expect(json_response['success']).to be false
        expect(json_response['errors']).to be_present
      end

      it "returns error when circles exceed 90% area limit" do
        params_with_large_circles = {
          frame: {
            center_x: 50.0,
            center_y: 50.0,
            width: 100.0,
            height: 100.0,
            circles: [
              { center_x: 50.0, center_y: 50.0, diameter: 108.0 } # Area exceeds 90% of frame
            ]
          }
        }

        post '/clean_frames', params: params_with_large_circles, as: :json

        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        expect(json_response['success']).to be false
        expect(json_response['errors']).to be_present
      end

      it "returns error when circle is outside frame bounds" do
        params_with_outside_circle = {
          frame: {
            center_x: 50.0,
            center_y: 50.0,
            width: 100.0,
            height: 100.0,
            circles: [
              { center_x: 150.0, center_y: 50.0, diameter: 30.0 } # Outside frame
            ]
          }
        }

        post '/clean_frames', params: params_with_outside_circle, as: :json

        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        expect(json_response['success']).to be false
        expect(json_response['errors']).to be_present
      end
    end
  end

  describe "GET /clean_frames/:id" do
    let!(:frame) { Frame.create!(center_x: 100, center_y: 100, width: 200, height: 200) }
    let!(:circle1) { Circle.create!(frame: frame, center_x: 80, center_y: 80, diameter: 30) }
    let!(:circle2) { Circle.create!(frame: frame, center_x: 120, center_y: 120, diameter: 40) }

    it "returns frame details with circles and metrics" do
      get "/clean_frames/#{frame.id}"

      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['success']).to be true
      
      data = json_response['data']
      expect(data['id']).to eq(frame.id)
      expect(data['center_x']).to eq(100.0)
      expect(data['center_y']).to eq(100.0)
      expect(data['width']).to eq(200.0)
      expect(data['height']).to eq(200.0)
      expect(data['area']).to eq(40000.0)
      expect(data['circles'].size).to eq(2)
      expect(data['circles_count']).to eq(2)
      expect(data).to have_key('area_usage_percentage')
      expect(data).to have_key('available_area')
    end

    it "includes circle details in response" do
      get "/clean_frames/#{frame.id}"

      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      circles = json_response['data']['circles']
      expect(circles).to be_an(Array)
      expect(circles.size).to eq(2)
      
      circles.each do |circle|
        expect(circle).to have_key('id')
        expect(circle).to have_key('center_x')
        expect(circle).to have_key('center_y')
        expect(circle).to have_key('diameter')
        expect(circle).to have_key('area')
      end
    end

    it "calculates metrics correctly" do
      get "/clean_frames/#{frame.id}"

      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      data = json_response['data']
      
      # Verify area calculation
      expect(data['area']).to eq(200.0 * 200.0)
      
      # Verify circles count
      expect(data['circles_count']).to eq(2)
      
      # Verify area usage is calculated (should be less than 90%)
      expect(data['area_usage_percentage']).to be > 0
      expect(data['area_usage_percentage']).to be < 90
    end

    it "returns 404 for non-existent frame" do
      get "/clean_frames/99999"

      expect(response).to have_http_status(:not_found)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be false
      expect(json_response['errors']).to be_present
    end
  end

  describe "DELETE /clean_frames/:id" do
    context "when frame has no circles" do
      let!(:frame) { Frame.create!(center_x: 100, center_y: 100, width: 200, height: 200) }

      it "deletes the frame successfully" do
        expect {
          delete "/clean_frames/#{frame.id}"
        }.to change(Frame, :count).by(-1)

        expect(response).to have_http_status(:no_content)
        expect(response.body).to be_empty
      end

      it "actually removes the frame from database" do
        frame_id = frame.id
        delete "/clean_frames/#{frame_id}"

        expect(Frame.find_by(id: frame_id)).to be_nil
      end
    end

    context "when frame has circles" do
      let!(:frame) { Frame.create!(center_x: 100, center_y: 100, width: 200, height: 200) }
      let!(:circle) { Circle.create!(frame: frame, center_x: 80, center_y: 80, diameter: 30) }

      it "returns business rule error" do
        expect {
          delete "/clean_frames/#{frame.id}"
        }.not_to change(Frame, :count)

        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        expect(json_response['success']).to be false
        expect(json_response['errors']).to be_present
      end

      it "preserves frame and circle in database" do
        frame_id = frame.id
        circle_id = circle.id
        
        delete "/clean_frames/#{frame_id}"

        expect(Frame.find_by(id: frame_id)).to be_present
        expect(Circle.find_by(id: circle_id)).to be_present
      end
    end

    it "returns 404 for non-existent frame" do
      delete "/clean_frames/99999"

      expect(response).to have_http_status(:not_found)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be false
      expect(json_response['errors']).to be_present
    end
  end
end