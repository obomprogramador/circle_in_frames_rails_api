# frozen_string_literal: true

# Carregamento das dependências da Clean Architecture

# Entidades de Domínio
require_relative 'entity/frame'
require_relative 'entity/circle'

# DTOs
require_relative 'usecase/dto/input_dto'
require_relative 'usecase/dto/output_dto'

# Interfaces de Repositório
require_relative 'adapter/repository/repository_interface'

# Implementações de Repositório
require_relative 'adapter/repository/active_record_frame_repository'
require_relative 'adapter/repository/active_record_circle_repository'

# Use Cases
require_relative 'usecase/frame_management_usecase'
require_relative 'usecase/circle_management_usecase'

# Adapters de Output
require_relative 'adapter/output/rest_api_presentation_output'

module CoreBusinessRules
  # Factory para criar instâncias dos use cases com as dependências corretas
  class UsecaseFactory
    def self.create_frame_management_usecase
      frame_repository = Adapter::Repository::ActiveRecordFrameRepository.new
      circle_repository = Adapter::Repository::ActiveRecordCircleRepository.new
      
      Usecase::FrameManagementUsecase.new(
        frame_repository: frame_repository,
        circle_repository: circle_repository
      )
    end
    

    
    def self.create_circle_management_usecase
      frame_repository = Adapter::Repository::ActiveRecordFrameRepository.new
      circle_repository = Adapter::Repository::ActiveRecordCircleRepository.new
      
      Usecase::CircleManagementUsecase.new(
        frame_repository: frame_repository,
        circle_repository: circle_repository
      )
    end
  end
  
  # Facade para facilitar o uso dos use cases pelos controllers
  class BusinessFacade
    def self.frame_management
      @frame_management ||= UsecaseFactory.create_frame_management_usecase
    end
    

    
    def self.circle_management
      @circle_management ||= UsecaseFactory.create_circle_management_usecase
    end
    
    def self.rest_output_adapter
      Adapter::Output::RestApiPresentationOutput
    end
  end
end