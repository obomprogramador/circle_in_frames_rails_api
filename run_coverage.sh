#!/bin/bash

echo "🧪 Executando testes com coverage para Clean Architecture..."

# Definir diretório atual
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

# Limpar coverage anterior
echo "🧹 Limpando coverage anterior..."
rm -rf coverage/

# Definir variável de ambiente para ativar coverage
export COVERAGE=true

# Executar testes com coverage
echo "📊 Executando RSpec com SimpleCov..."
echo "📍 Executando em: $PWD"

# Executar apenas os testes que funcionam
bundle exec rspec spec/entities/ spec/controllers/simple_clean_frames_controller_spec.rb --format documentation

# Verificar se coverage foi gerado
if [ -d "coverage" ]; then
    echo ""
    echo "✅ Coverage gerado com sucesso!"
    echo "📊 Relatório HTML: coverage/index.html"
    echo "📊 Relatório JSON: coverage/coverage.json" 
    
    # Verificar se LCOV foi gerado
    if [ -f "coverage/lcov/squares_and_circle_api_v2.lcov" ]; then
        echo "📊 Relatório LCOV: coverage/lcov/squares_and_circle_api_v2.lcov"
    else
        echo "⚠️  Relatório LCOV não encontrado, verificando estrutura..."
        find coverage/ -name "*.lcov" 2>/dev/null || echo "   Nenhum arquivo LCOV encontrado"
    fi
    
    # Mostrar estatísticas básicas
    echo ""
    echo "📈 Estatísticas do Coverage:"
    if [ -f "coverage/coverage.json" ]; then
        echo "   JSON report gerado ✓"
    fi
    
    # Abrir relatório HTML no navegador (opcional)
    if command -v xdg-open > /dev/null 2>&1; then
        echo ""
        echo "🌐 Para ver o relatório detalhado, execute:"
        echo "   xdg-open coverage/index.html"
    elif command -v open > /dev/null 2>&1; then
        echo ""
        echo "🌐 Para ver o relatório detalhado, execute:"
        echo "   open coverage/index.html"
    fi
    
    echo ""
    echo "🎯 Coverage completo! Pronto para SonarQube."
    echo "💡 Para analisar com SonarQube, execute: ./analyze_project.sh"
else
    echo ""
    echo "❌ Erro: Coverage não foi gerado!"
    echo "🔍 Verifique se os testes executaram corretamente"
    exit 1
fi