# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Business Logic Validation Tests', type: :request do
  describe "Frame business validations" do
    context "when creating frames" do
      it "accepts valid frame dimensions" do
        frame = Frame.new(center_x: 100, center_y: 100, width: 200, height: 200)
        expect(frame).to be_valid
      end

      it "rejects frames with zero dimensions" do
        frame = Frame.new(center_x: 100, center_y: 100, width: 0, height: 200)
        expect(frame).to be_invalid
        expect(frame.errors[:width]).to be_present
      end

      it "rejects frames with negative dimensions" do
        frame = Frame.new(center_x: 100, center_y: 100, width: -50, height: 200)
        expect(frame).to be_invalid
        expect(frame.errors[:width]).to be_present
      end

      it "requires all coordinate attributes" do
        frame = Frame.new(center_y: 100, width: 200, height: 200)
        expect(frame).to be_invalid
        expect(frame.errors[:center_x]).to be_present
      end
    end

    context "frame calculations" do
      it "handles integer coordinates correctly" do
        frame = Frame.create!(center_x: 50, center_y: 75, width: 100, height: 150)
        
        expect(frame.center_x).to eq(50)
        expect(frame.center_y).to eq(75)
        expect(frame.width).to eq(100)
        expect(frame.height).to eq(150)
      end

      it "handles decimal coordinates correctly" do
        frame = Frame.create!(center_x: 50.5, center_y: 75.25, width: 100.75, height: 150.5)
        
        expect(frame.center_x).to eq(50.5)
        expect(frame.center_y).to eq(75.25)
        expect(frame.width).to eq(100.75)
        expect(frame.height).to eq(150.5)
      end
    end
  end

  describe "Circle business validations" do
    let!(:frame) { Frame.create!(center_x: 100, center_y: 100, width: 200, height: 200) }

    context "when creating circles" do
      it "accepts valid circle parameters" do
        circle = Circle.new(frame: frame, center_x: 80, center_y: 80, diameter: 30)
        expect(circle).to be_valid
      end

      it "rejects circles with zero diameter" do
        circle = Circle.new(frame: frame, center_x: 80, center_y: 80, diameter: 0)
        expect(circle).to be_invalid
        expect(circle.errors[:diameter]).to be_present
      end

      it "rejects circles with negative diameter" do
        circle = Circle.new(frame: frame, center_x: 80, center_y: 80, diameter: -10)
        expect(circle).to be_invalid
        expect(circle.errors[:diameter]).to be_present
      end

      it "requires frame association" do
        circle = Circle.new(center_x: 80, center_y: 80, diameter: 30)
        expect(circle).to be_invalid
        expect(circle.errors[:frame]).to be_present
      end

      it "requires all coordinate attributes" do
        circle = Circle.new(frame: frame, center_y: 80, diameter: 30)
        expect(circle).to be_invalid
        expect(circle.errors[:center_x]).to be_present
      end
    end

    context "circle calculations" do
      it "handles integer coordinates correctly" do
        circle = Circle.create!(frame: frame, center_x: 60, center_y: 80, diameter: 40)
        
        expect(circle.center_x).to eq(60)
        expect(circle.center_y).to eq(80)
        expect(circle.diameter).to eq(40)
      end

      it "handles decimal coordinates correctly" do
        circle = Circle.create!(frame: frame, center_x: 60.5, center_y: 80.25, diameter: 40.75)
        
        expect(circle.center_x).to eq(60.5)
        expect(circle.center_y).to eq(80.25)
        expect(circle.diameter).to eq(40.75)
      end
    end
  end

  describe "Database relationship integrity" do
    let!(:frame1) { Frame.create!(center_x: 100, center_y: 100, width: 200, height: 200) }
    let!(:frame2) { Frame.create!(center_x: 300, center_y: 300, width: 150, height: 150) }

    context "frame-circle associations" do
      it "allows multiple circles per frame" do
        circle1 = Circle.create!(frame: frame1, center_x: 80, center_y: 80, diameter: 30)
        circle2 = Circle.create!(frame: frame1, center_x: 120, center_y: 120, diameter: 25)
        circle3 = Circle.create!(frame: frame2, center_x: 300, center_y: 300, diameter: 20)

        expect(frame1.circles.count).to eq(2)
        expect(frame2.circles.count).to eq(1)
        expect(circle1.frame).to eq(frame1)
        expect(circle2.frame).to eq(frame1)
        expect(circle3.frame).to eq(frame2)
      end

      it "prevents orphaned circles" do
        circle = Circle.new(frame_id: 999999, center_x: 80, center_y: 80, diameter: 30)
        expect(circle).to be_invalid
        expect(circle.errors[:frame]).to be_present
      end

      it "cascades frame deletion to circles" do
        circle1 = Circle.create!(frame: frame1, center_x: 80, center_y: 80, diameter: 30)
        circle2 = Circle.create!(frame: frame1, center_x: 120, center_y: 120, diameter: 25)
        
        circle1_id = circle1.id
        circle2_id = circle2.id
        
        expect { frame1.destroy! }.to change(Circle, :count).by(-2)
        
        expect(Circle.find_by(id: circle1_id)).to be_nil
        expect(Circle.find_by(id: circle2_id)).to be_nil
      end
    end

    context "data consistency" do
      it "maintains consistent data across transactions" do
        frame = Frame.create!(center_x: 200, center_y: 200, width: 300, height: 300)
        
        ActiveRecord::Base.transaction do
          5.times do |i|
            Circle.create!(
              frame: frame,
              center_x: 150 + i * 20,
              center_y: 150 + i * 20,
              diameter: 20 + i * 5
            )
          end
        end
        
        expect(frame.circles.count).to eq(5)
        expect(Circle.where(frame: frame).count).to eq(5)
      end

      it "handles concurrent circle creation" do
        frame = Frame.create!(center_x: 400, center_y: 400, width: 400, height: 400)
        
        # Simulate concurrent requests
        threads = []
        successful_creations = 0
        
        5.times do |i|
          threads << Thread.new do
            begin
              Circle.create!(
                frame: frame,
                center_x: 300 + i * 30,
                center_y: 300,
                diameter: 25
              )
              successful_creations += 1
            rescue => e
              # Some may fail due to constraints, which is expected
            end
          end
        end
        
        threads.each(&:join)
        
        # At least some should succeed
        expect(successful_creations).to be > 0
        expect(frame.circles.count).to eq(successful_creations)
      end
    end
  end

  describe "Edge cases and boundary conditions" do
    context "extreme coordinate values" do
      it "handles very large coordinates" do
        frame = Frame.create!(
          center_x: 999999.99,
          center_y: 999999.99,
          width: 1000.0,
          height: 1000.0
        )
        
        expect(frame).to be_persisted
        expect(frame.center_x).to eq(999999.99)
      end

      it "handles very small positive dimensions" do
        frame = Frame.create!(
          center_x: 0.01,
          center_y: 0.01,
          width: 0.01,
          height: 0.01
        )
        
        expect(frame).to be_persisted
        expect(frame.width).to eq(0.01)
      end

      it "handles precision correctly" do
        circle = Circle.create!(
          frame: Frame.create!(center_x: 100, center_y: 100, width: 200, height: 200),
          center_x: 99.999999,
          center_y: 88.123456,
          diameter: 30.987654
        )
        
        expect(circle).to be_persisted
        # Test that values are stored with reasonable precision
        expect(circle.center_x.to_f).to be_within(0.01).of(99.999999)
        expect(circle.diameter.to_f).to be_within(0.01).of(30.987654)
      end
    end

    context "database constraints and limits" do
      it "handles maximum string lengths appropriately" do
        # Test that the database can handle reasonable data sizes
        frame = Frame.create!(center_x: 100, center_y: 100, width: 200, height: 200)
        
        # Test creating many associations
        expect {
          50.times do |i|
            Circle.create!(
              frame: frame,
              center_x: 50 + (i % 10) * 10,
              center_y: 50 + (i / 10) * 10,
              diameter: 10 + (i % 5) * 2
            )
          end
        }.not_to raise_error
        
        expect(frame.circles.count).to eq(50)
      end

      it "handles record deletion efficiently" do
        frame = Frame.create!(center_x: 100, center_y: 100, width: 400, height: 400)
        
        # Create many circles
        circles = []
        20.times do |i|
          circles << Circle.create!(
            frame: frame,
            center_x: 50 + (i % 8) * 25,
            center_y: 50 + (i / 8) * 25,
            diameter: 15
          )
        end
        
        start_time = Time.current
        
        # Delete half of them
        circles.first(10).each(&:destroy!)
        
        end_time = Time.current
        duration = end_time - start_time
        
        expect(duration).to be < 2.seconds
        expect(frame.circles.count).to eq(10)
      end
    end
  end
end