# frozen_string_literal: true

require 'rails_helper'

RSpec.configure do |config|
  # Specify a root folder where Swagger JSON files are generated
  # NOTE: If you're using the rspec-rails gem, this will default to the 'spec' folder
  config.openapi_root = Rails.root.join('swagger').to_s

  # Define one or more Swagger documents and provide global metadata for each one
  # When you run the 'rswag:specs:swaggerize' rake task, the complete Swagger will
  # be generated at the provided relative path under openapi_root
  # By default, the operations defined in spec files are added to the first
  # document below. You can override this behavior by adding a swagger_doc tag to the
  # the root example_group in your specs, e.g. describe '...', swagger_doc: 'v2/swagger.yaml'
  config.openapi_specs = {
    'v1/swagger.yaml' => {
      openapi: '3.0.1',
      info: {
        title: 'Squares and Circles API',
        version: 'v1',
        description: 'Uma API Clean Architecture para gerenciamento de quadrados e círculos com regras de negócio avançadas',
        contact: {
          name: 'API Support',
          email: 'support@example.com'
        },
        license: {
          name: 'MIT',
          url: 'https://opensource.org/licenses/MIT'
        }
      },
      servers: [
        {
          url: 'http://localhost:3000',
          description: 'Development server'
        },
        {
          url: 'https://api.example.com',
          description: 'Production server'
        }
      ],
      paths: {},
      components: {
        schemas: {
          Square: {
            type: :object,
            properties: {
              id: { type: :integer, example: 1 },
              center_x: { type: :number, format: :float, example: 100.0, description: 'Coordenada X do centro' },
              center_y: { type: :number, format: :float, example: 100.0, description: 'Coordenada Y do centro' },
              width: { type: :number, format: :float, example: 200.0, description: 'Largura do quadrado' },
              height: { type: :number, format: :float, example: 200.0, description: 'Altura do quadrado' },
              area: { type: :number, format: :float, example: 40000.0, description: 'Área total calculada' },
              circles_total_area: { type: :number, format: :float, example: 785.4, description: 'Área ocupada pelos círculos' },
              available_area: { type: :number, format: :float, example: 39214.6, description: 'Área disponível' },
              area_usage_percentage: { type: :number, format: :float, example: 1.96, description: 'Percentual de uso da área' },
              has_space_for_more_circles: { type: :boolean, example: true, description: 'Se há espaço para mais círculos' },
              circles: {
                type: :array,
                items: { '$ref' => '#/components/schemas/Circle' }
              },
              metrics: { '$ref' => '#/components/schemas/SquareMetrics' }
            },
            required: %w[id center_x center_y width height area]
          },
          Circle: {
            type: :object,
            properties: {
              id: { type: :integer, example: 1 },
              center_x: { type: :number, format: :float, example: 80.0, description: 'Coordenada X do centro' },
              center_y: { type: :number, format: :float, example: 80.0, description: 'Coordenada Y do centro' },
              diameter: { type: :number, format: :float, example: 30.0, description: 'Diâmetro do círculo' },
              radius: { type: :number, format: :float, example: 15.0, description: 'Raio calculado' },
              area: { type: :number, format: :float, example: 706.86, description: 'Área calculada' },
              square_id: { type: :integer, example: 1, description: 'ID do quadrado pai' }
            },
            required: %w[id center_x center_y diameter radius area]
          },
          SquareMetrics: {
            type: :object,
            properties: {
              total_circles: { type: :integer, example: 2, description: 'Total de círculos no quadrado' },
              topmost_circle: { '$ref' => '#/components/schemas/CirclePosition' },
              bottommost_circle: { '$ref' => '#/components/schemas/CirclePosition' },
              leftmost_circle: { '$ref' => '#/components/schemas/CirclePosition' },
              rightmost_circle: { '$ref' => '#/components/schemas/CirclePosition' },
              total_area: { type: :number, format: :float, example: 1412.7, description: 'Área total dos círculos' },
              available_area: { type: :number, format: :float, example: 38587.3, description: 'Área disponível' },
              area_usage_percentage: { type: :number, format: :float, example: 3.53, description: 'Percentual de uso' },
              has_space: { type: :boolean, example: true, description: 'Se há espaço disponível' }
            }
          },
          CirclePosition: {
            type: :object,
            properties: {
              id: { type: :integer, example: 1 },
              center_x: { type: :number, format: :float, example: 80.0 },
              center_y: { type: :number, format: :float, example: 80.0 }
            }
          },
          CreateSquareRequest: {
            type: :object,
            properties: {
              frame: {
                type: :object,
                properties: {
                  center_x: { type: :number, format: :float, example: 100.0, description: 'Coordenada X do centro' },
                  center_y: { type: :number, format: :float, example: 100.0, description: 'Coordenada Y do centro' },
                  width: { type: :number, format: :float, example: 200.0, description: 'Largura (deve ser > 0)' },
                  height: { type: :number, format: :float, example: 200.0, description: 'Altura (deve ser > 0)' },
                  circles: {
                    type: :array,
                    items: { '$ref' => '#/components/schemas/CreateCircleData' },
                    description: 'Círculos opcionais para criar junto com o quadrado'
                  }
                },
                required: %w[center_x center_y width height]
              }
            },
            required: %w[frame]
          },
          CreateCircleRequest: {
            type: :object,
            properties: {
              circle: {
                type: :object,
                properties: {
                  frame_id: { type: :integer, example: 1, description: 'ID do quadrado pai' },
                  center_x: { type: :number, format: :float, example: 120.0, description: 'Coordenada X do centro' },
                  center_y: { type: :number, format: :float, example: 120.0, description: 'Coordenada Y do centro' },
                  diameter: { type: :number, format: :float, example: 25.0, description: 'Diâmetro (deve ser > 0)' }
                },
                required: %w[frame_id center_x center_y diameter]
              }
            },
            required: %w[circle]
          },
          CreateCircleData: {
            type: :object,
            properties: {
              center_x: { type: :number, format: :float, example: 80.0 },
              center_y: { type: :number, format: :float, example: 80.0 },
              diameter: { type: :number, format: :float, example: 30.0 }
            },
            required: %w[center_x center_y diameter]
          },
          UpdateCircleRequest: {
            type: :object,
            properties: {
              circle: {
                type: :object,
                properties: {
                  center_x: { type: :number, format: :float, example: 130.0, description: 'Nova coordenada X' },
                  center_y: { type: :number, format: :float, example: 130.0, description: 'Nova coordenada Y' },
                  diameter: { type: :number, format: :float, example: 35.0, description: 'Novo diâmetro' }
                }
              }
            }
          },
          SuccessResponse: {
            type: :object,
            properties: {
              success: { type: :boolean, example: true },
              data: { type: :object, description: 'Dados do objeto criado/atualizado' }
            }
          },
          ErrorResponse: {
            type: :object,
            properties: {
              success: { type: :boolean, example: false },
              message: { type: :string, example: 'Invalid input parameters' },
              errors: {
                type: :array,
                items: {
                  type: :object,
                  properties: {
                    field: { type: :string, example: 'center_x' },
                    message: { type: :string, example: 'center_x is required' },
                    code: { type: :string, example: 'REQUIRED_FIELD' }
                  }
                }
              }
            }
          },
          CircleListResponse: {
            type: :object,
            properties: {
              success: { type: :boolean, example: true },
              circles: {
                type: :array,
                items: { '$ref' => '#/components/schemas/Circle' }
              },
              count: { type: :integer, example: 2, description: 'Total de círculos retornados' },
              filters_applied: {
                type: :object,
                properties: {
                  center_x: { type: :number, format: :float },
                  center_y: { type: :number, format: :float },
                  radius: { type: :number, format: :float },
                  frame_id: { type: :integer }
                }
              }
            }
          }
        }
      },
      tags: [
        {
          name: 'Squares',
          description: 'Operações com quadrados - Clean Architecture com regras de negócio'
        },
        {
          name: 'Circles', 
          description: 'Operações com círculos - Validações geométricas e regras de colisão'
        }
      ]
    }
  }

  # Specify the format of the output Swagger file when running 'rswag:specs:swaggerize'.
  # The openapi_specs configuration option has the filename including format in
  # the key, this may want to be changed to avoid putting yaml in json files.
  # Defaults to json. Accepts ':json' and ':yaml'.
  config.openapi_format = :yaml
end