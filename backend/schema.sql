-- Tabela para armazenar informações dos usuários
CREATE TABLE IF NOT EXISTS Usuarios (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nome VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    senha VARCHAR(255) NOT NULL,
    wallet_address VARCHAR(42), -- Endereço da carteira Ethereum (0x...)
    role VARCHAR(50) DEFAULT 'owner', -- 'owner', 'investor', 'service_provider'
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    proficiency_description TEXT,
    proficiency_status VARCHAR(50) DEFAULT 'not_submitted', -- 'not_submitted', 'pending_review', 'approved', 'rejected'
    proficiency_submitted_at TIMESTAMPTZ,
    proficiency_reviewed_at TIMESTAMPTZ,
    is_admin BOOLEAN DEFAULT FALSE
);

-- Tabela para cadastrar empresas de serviço e suas especialidades
CREATE TABLE IF NOT EXISTS ServiceProviders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES Usuarios(id),
    company_name VARCHAR(255) NOT NULL,
    cnpj VARCHAR(18) UNIQUE,
    specialties TEXT[], -- Array de especialidades, ex: ARRAY['Limpeza', 'Inversores']
    certifications TEXT[], -- Array de certificações
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Tabela para solicitações de recuperação de ativos
CREATE TABLE IF NOT EXISTS RecoveryRequests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usina_id UUID NOT NULL REFERENCES UsinaFotovoltaica(id),
    requester_id UUID NOT NULL REFERENCES Usuarios(id),
    investment_needed DECIMAL(12, 2),
    loss_justification TEXT,
    status VARCHAR(50) NOT NULL DEFAULT 'open', -- Ex: 'open', 'in_progress', 'closed'
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Tabela para propostas de serviço
CREATE TABLE IF NOT EXISTS Proposals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    request_id UUID NOT NULL REFERENCES RecoveryRequests(id),
    provider_id UUID NOT NULL REFERENCES ServiceProviders(id),
    description TEXT NOT NULL,
    estimated_value DECIMAL(12, 2),
    status VARCHAR(50) NOT NULL DEFAULT 'pending', -- Ex: 'pending', 'accepted', 'rejected'
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Tabela para os Planos de Recuperação que serão financiados
CREATE TABLE IF NOT EXISTS RecoveryPlans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    proposal_id UUID NOT NULL REFERENCES Proposals(id),
    target_value DECIMAL(12, 2) NOT NULL,
    current_value DECIMAL(12, 2) DEFAULT 0.00,
    status VARCHAR(50) NOT NULL DEFAULT 'funding', -- 'funding', 'fully_funded', 'completed', 'cancelled'
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Tabela para registrar os investimentos feitos nos planos de recuperação
CREATE TABLE IF NOT EXISTS Investments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    plan_id UUID NOT NULL REFERENCES RecoveryPlans(id),
    investor_id UUID NOT NULL REFERENCES Usuarios(id),
    amount DECIMAL(12, 2) NOT NULL,
    transaction_hash VARCHAR(66), -- Hash da transação na blockchain
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Tabela para armazenar informações das usinas fotovoltaicas
CREATE TABLE IF NOT EXISTS UsinaFotovoltaica (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    proprietario_id UUID NOT NULL REFERENCES Usuarios(id), -- Chave estrangeira para a tabela de usuários
    nome_usina VARCHAR(255) NOT NULL,
    capacidade_kwp DECIMAL(10, 2) NOT NULL, -- Capacidade de pico em kW
    latitude DECIMAL(9, 6) NOT NULL,
    longitude DECIMAL(9, 6) NOT NULL,
    data_instalacao DATE,
    fabricante_modulo VARCHAR(255),
    modelo_modulo VARCHAR(255),
    quantidade_modulos INT,
    potencia_modulo_unitario_wp DECIMAL(10, 2),
    fabricante_inversor VARCHAR(255),
    modelo_inversor VARCHAR(255),
    quantidade_inversores INT,
    resultados_comissionamento JSONB,
    data_comissionamento DATE,
    documentos_databook JSONB, -- Armazena o checklist e links para documentos
    pontuacao_databook INT DEFAULT 0, -- Pontuação de 0 a 100 da completude do databook
    comissionamento_hash VARCHAR(64), -- Hash SHA-256 do JSON de comissionamento
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Tabela para registrar a produção de energia ao longo do tempo
CREATE TABLE IF NOT EXISTS ProducaoEnergia (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usina_id UUID NOT NULL REFERENCES UsinaFotovoltaica(id),
    producao_kwh DECIMAL(12, 4) NOT NULL, -- Energia produzida no período
    data_hora_leitura TIMESTAMPTZ NOT NULL, -- Data e hora da medição
    tokenizado BOOLEAN DEFAULT FALSE, -- Flag para indicar se esta produção já foi tokenizada
    tx_hash_tokenizacao VARCHAR(66), -- Hash da transação de minting na blockchain (ex: 0x...)
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Tabela para armazenar custos de produção por usina
CREATE TABLE IF NOT EXISTS CustosProducao (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usina_id UUID NOT NULL REFERENCES UsinaFotovoltaica(id),
    tipo_custo VARCHAR(50) NOT NULL, -- Ex: 'manutencao', 'operacao', 'materia_prima'
    perfil VARCHAR(50) NOT NULL, -- Ex: 'Residencial', 'Comercial', 'Industrial', 'Rural'
    valor_custo DECIMAL(12, 2) NOT NULL,
    data_registro DATE NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Tabela para armazenar tarifas de energia da ANEEL de forma estruturada
CREATE TABLE IF NOT EXISTS TarifasANEEL (
    id SERIAL PRIMARY KEY,
    distribuidora VARCHAR(255) NOT NULL,
    estado VARCHAR(2) NOT NULL,
    perfil_investimento VARCHAR(50) NOT NULL,
    classe VARCHAR(255),
    modalidade VARCHAR(255),
    tarifa_te DECIMAL(10, 6),
    tarifa_tusd DECIMAL(10, 6),
    tarifa_total DECIMAL(10, 6),
    inicio_vigencia DATE,
    fim_vigencia DATE,
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Adiciona índices para otimizar as consultas mais comuns
CREATE INDEX IF NOT EXISTS idx_tarifas_distribuidora ON TarifasANEEL(distribuidora);
CREATE INDEX IF NOT EXISTS idx_tarifas_estado_perfil ON TarifasANEEL(estado, perfil_investimento);
