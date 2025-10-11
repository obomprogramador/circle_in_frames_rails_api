#!/bin/bash

# 🔍 SonarQube Setup e Análise - Squares & Circles API
# Script para configurar e executar análise de qualidade de código

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m'

echo -e "${BLUE}"
echo "🔍 ====================================================="
echo "   SONARQUBE - ANÁLISE DE QUALIDADE DE CÓDIGO"
echo "   Coverage + Security + Maintainability"
echo "=====================================================${NC}"
echo ""

# Verificar pré-requisitos
echo -e "${YELLOW}📋 Verificando pré-requisitos...${NC}"

if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker não encontrado${NC}"
    exit 1
fi

# Função para verificar se SonarQube está rodando
check_sonarqube() {
    if curl -f -s http://localhost:9000/api/system/status &> /dev/null; then
        return 0
    else
        return 1
    fi
}

# Iniciar SonarQube se não estiver rodando
if ! check_sonarqube; then
    echo -e "${YELLOW}🚀 Iniciando SonarQube...${NC}"
    
    # Parar container existente se houver
    docker stop sonarqube 2>/dev/null || true
    docker rm sonarqube 2>/dev/null || true
    
    # Iniciar novo container SonarQube
    docker run -d \
        --name sonarqube \
        -p 9000:9000 \
        -v sonarqube_data:/opt/sonarqube/data \
        -v sonarqube_logs:/opt/sonarqube/logs \
        -v sonarqube_extensions:/opt/sonarqube/extensions \
        sonarqube:community
    
    echo -e "${YELLOW}⏳ Aguardando SonarQube inicializar...${NC}"
    echo -e "${BLUE}💡 Isso pode levar alguns minutos na primeira vez${NC}"
    
    # Aguardar SonarQube ficar pronto (até 5 minutos)
    timeout=300
    counter=0
    while ! check_sonarqube; do
        if [ $counter -eq $timeout ]; then
            echo -e "${RED}❌ Timeout aguardando SonarQube${NC}"
            exit 1
        fi
        
        if [ $((counter % 20)) -eq 0 ]; then
            echo -e "${YELLOW}   Aguardando... (${counter}/${timeout}s)${NC}"
        fi
        
        sleep 5
        counter=$((counter + 5))
    done
    
    echo -e "${GREEN}✅ SonarQube iniciado com sucesso!${NC}"
else
    echo -e "${GREEN}✅ SonarQube já está rodando${NC}"
fi

echo ""
echo -e "${BLUE}🌐 SonarQube Web Interface: ${GREEN}http://localhost:9000${NC}"
echo -e "${BLUE}📝 Login inicial: ${YELLOW}admin / admin${NC}"
echo ""

# Executar testes com coverage
echo -e "${BLUE}🧪 Executando testes com coverage...${NC}"

# Garantir que está no diretório correto
cd "$(dirname "$0")"

# Limpar coverage anterior
rm -rf coverage/ 2>/dev/null || true

# Executar testes com coverage completo
echo -e "${YELLOW}📊 Gerando coverage report...${NC}"
COVERAGE=true RAILS_ENV=test bundle exec rspec \
    spec/models/ \
    spec/use_cases/ \
    spec/entities/ \
    spec/adapters/ \
    spec/dtos/ \
    spec/quality_improvements/ \
    --format progress

# Verificar se coverage foi gerado
if [ -d "coverage" ]; then
    echo -e "${GREEN}✅ Coverage report gerado em coverage/index.html${NC}"
    
    if [ -f "coverage/lcov/squares_and_circle_api_v2.lcov" ]; then
        echo -e "${GREEN}✅ LCOV report disponível para SonarQube${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Coverage report não foi gerado${NC}"
fi

# Criar arquivo sonar-project.properties se não existir
if [ ! -f "sonar-project.properties" ]; then
    echo -e "${YELLOW}📝 Criando sonar-project.properties...${NC}"
    cat > sonar-project.properties << EOF
# SonarQube Project Configuration
sonar.projectKey=squares-circles-api
sonar.projectName=Squares and Circles API - Clean Architecture
sonar.projectVersion=1.0

# Source directories
sonar.sources=app,core_business_rules
sonar.tests=spec
sonar.language=ruby

# Coverage reports
sonar.ruby.coverage.reportPaths=coverage/lcov/squares_and_circle_api_v2.lcov

# Exclusions
sonar.exclusions=**/vendor/**,**/tmp/**,**/log/**,**/coverage/**,**/db/**,**/config/**,**/bin/**,**/public/**

# Test exclusions  
sonar.test.exclusions=**/spec/**

# Additional settings
sonar.sourceEncoding=UTF-8
sonar.ruby.file.suffixes=.rb
EOF
    echo -e "${GREEN}✅ Arquivo sonar-project.properties criado${NC}"
fi

echo ""
echo -e "${BLUE}📊 Relatórios Gerados:${NC}"
echo -e "   📈 HTML Coverage: ${GREEN}coverage/index.html${NC}"
echo -e "   📊 LCOV Report:   ${GREEN}coverage/lcov/squares_and_circle_api_v2.lcov${NC}"
echo -e "   ⚙️  SonarQube Config: ${GREEN}sonar-project.properties${NC}"

echo ""
echo -e "${PURPLE}🔍 Próximos Passos para SonarQube:${NC}"
echo ""
echo -e "${YELLOW}1. Acessar SonarQube:${NC}"
echo -e "   ${BLUE}http://localhost:9000${NC}"
echo -e "   Login: ${YELLOW}admin${NC} / Senha: ${YELLOW}admin${NC}"
echo ""
echo -e "${YELLOW}2. Criar novo projeto:${NC}"
echo -e "   - Project Key: ${GREEN}squares-circles-api${NC}"
echo -e "   - Display Name: ${GREEN}Squares and Circles API${NC}"
echo -e "   - Gerar token de autenticação"
echo ""
echo -e "${YELLOW}3. Executar análise (substituir YOUR_TOKEN):${NC}"
echo -e "${BLUE}   sonar-scanner \\
     -Dsonar.projectKey=squares-circles-api \\
     -Dsonar.sources=. \\
     -Dsonar.host.url=http://localhost:9000 \\
     -Dsonar.login=YOUR_TOKEN${NC}"
echo ""
echo -e "${YELLOW}4. Ou usar Docker para análise:${NC}"
echo -e "${BLUE}   docker run --rm \\
     -v \"\$(pwd):/usr/src\" \\
     --network=\"host\" \\
     sonarsource/sonar-scanner-cli \\
     -Dsonar.projectKey=squares-circles-api \\
     -Dsonar.sources=/usr/src \\
     -Dsonar.host.url=http://localhost:9000 \\
     -Dsonar.login=YOUR_TOKEN${NC}"
echo ""
echo -e "${GREEN}✨ Métricas esperadas:${NC}"
echo -e "   📊 Coverage: 80%+"
echo -e "   🔒 Security: A"
echo -e "   🛠️  Maintainability: A"
echo -e "   🔄 Reliability: A"
echo -e "   💨 Technical Debt: < 5%"
echo ""
echo -e "${BLUE}🎯 Happy analyzing! 📈${NC}"