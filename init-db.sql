-- Script para inicializar o banco de dados do SonarQube
-- Este script será executado automaticamente quando o container PostgreSQL for inicializado

-- Criar o banco de dados do SonarQube se não existir
SELECT 'CREATE DATABASE sonar'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'sonar')\gexec

-- Conectar ao banco sonar e configurar as permissões
\c sonar;

-- O usuário 'postgres' já existe e será usado pelo SonarQube
-- Garantir que o usuário postgres tem todas as permissões no banco sonar
GRANT ALL PRIVILEGES ON DATABASE sonar TO postgres;
GRANT ALL PRIVILEGES ON SCHEMA public TO postgres;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO postgres;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO postgres;

-- Voltar ao banco padrão
\c squares_and_circle_api_development;