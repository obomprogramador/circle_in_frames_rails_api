# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# Criar alguns quadros de exemplo
puts "Creating frames..."

frame1 = Frame.find_or_create_by!(
  center_x: 100.0,
  center_y: 100.0,
  width: 200.0,
  height: 200.0
)

frame2 = Frame.find_or_create_by!(
  center_x: 400.0,
  center_y: 400.0,
  width: 300.0,
  height: 300.0
)

puts "Creating circles for frame 1..."

# Círculos para o frame 1
Circle.find_or_create_by!(
  frame: frame1,
  center_x: 80.0,
  center_y: 80.0,
  diameter: 30.0
)

Circle.find_or_create_by!(
  frame: frame1,
  center_x: 120.0,
  center_y: 120.0,
  diameter: 25.0
)

puts "Creating circles for frame 2..."

# Círculos para o frame 2
Circle.find_or_create_by!(
  frame: frame2,
  center_x: 350.0,
  center_y: 350.0,
  diameter: 40.0
)

Circle.find_or_create_by!(
  frame: frame2,
  center_x: 450.0,
  center_y: 450.0,
  diameter: 35.0
)

Circle.find_or_create_by!(
  frame: frame2,
  center_x: 380.0,
  center_y: 420.0,
  diameter: 20.0
)

puts "Seed data created successfully!"
puts "Frames created: #{Frame.count}"
puts "Circles created: #{Circle.count}"
