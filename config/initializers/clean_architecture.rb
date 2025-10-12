# frozen_string_literal: true

# Carregamento da Clean Architecture
Rails.application.config.to_prepare do
  # Configurar aliases para facilitar o uso
  begin
    Rails.application.config.business_facade = CoreBusinessRules::BusinessFacade
    Rails.logger.info "Clean Architecture loaded successfully"
  rescue => e
    Rails.logger.error "Error loading Clean Architecture: #{e.message}"
  end
end
