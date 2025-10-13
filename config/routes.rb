Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  resources :clean_frames, only: [ :create, :show, :destroy ] do
    resources :clean_circles, only: [ :create, :index ], path: "circles"
  end
  resources :clean_circles, only: [ :create, :show, :index, :destroy, :update ]

  # Documentation routes - Redirect to Swagger UI
  get "/docs", to: redirect("/api-docs")
  get "/documentation", to: redirect("/api-docs")
  get "/swagger", to: redirect("/api-docs")

  # Root - show API info
  root to: proc {
    html = <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="UTF-8">
        <title>Frames and Circles API</title>
        <style>
          body { font-family: Arial, sans-serif; max-width: 800px; margin: 50px auto; padding: 20px; }
          h1 { color: #333; }
          .swagger-link { background: #4CAF50; color: white; padding: 10px 20px; text-decoration: none; border-radius: 5px; }
          .endpoints { background: #f5f5f5; padding: 15px; border-radius: 5px; margin: 20px 0; }
          code { background: #e8e8e8; padding: 2px 5px; border-radius: 3px; }
        </style>
      </head>
      <body>
        <h1>🎯 Frames and Circles API</h1>
        <h2>Clean Architecture + Documentação Swagger Completa</h2>
  #{'      '}
        <p><strong>📚 <a href="/api-docs" class="swagger-link">Ver Documentação Swagger Interativa</a></strong></p>
  #{'      '}
        <div class="endpoints">
          <h3>🚀 Endpoints Principais:</h3>
          <ul>
            <li><strong>POST /clean_frames</strong> - Cria frame retangular (com círculos opcionais)</li>
            <li><strong>GET /clean_frames/:id</strong> - Detalhes do frame com métricas completas</li>
            <li><strong>DELETE /clean_frames/:id</strong> - Remove frame (apenas se sem círculos)</li>
            <li><strong>POST /clean_frames/:frame_id/circles</strong> - Adiciona círculo ao frame</li>
            <li><strong>PUT /clean_circles/:id</strong> - Atualiza posição do círculo</li>
            <li><strong>GET /clean_circles</strong> - Lista círculos com filtros</li>
          </ul>
        </div>
  #{'      '}
        <h3>🎲 Exemplo de Teste Rápido:</h3>
        <pre><code>curl -X POST http://localhost:3000/clean_frames \\
  -H "Content-Type: application/json" \\
  -d '{"frame": {"center_x": 100, "center_y": 100, "width": 200, "height": 200}}'</code></pre>
  #{'      '}
        <p><strong>✨ Sistema 100% Clean Architecture - Pronto para Produção!</strong></p>
      </body>
      </html>
    HTML

    [ 200, { "Content-Type" => "text/html; charset=utf-8" }, [ html ] ]
  }
end
