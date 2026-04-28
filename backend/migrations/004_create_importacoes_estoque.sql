-- =============================================================
-- 004_create_importacoes_estoque.sql
-- Cabeçalho de uma importação (lote de entradas de estoque).
-- Uma importação agrupa N movimentações de entrada.
-- =============================================================

CREATE TYPE status_importacao AS ENUM (
    'pendente',
    'processando',
    'concluida',
    'cancelada',
    'erro'
);

CREATE TABLE IF NOT EXISTS importacoes_estoque (
    id                  UUID                PRIMARY KEY DEFAULT gen_random_uuid(),
    fornecedor_id       UUID                NOT NULL REFERENCES fornecedores (id) ON DELETE RESTRICT,
    numero_documento    TEXT,                           -- NF, PO, etc.
    data_emissao        DATE,
    data_recebimento    TIMESTAMPTZ         NOT NULL DEFAULT NOW(),
    status              status_importacao   NOT NULL DEFAULT 'pendente',
    valor_total         NUMERIC(14, 2),
    observacoes         TEXT,
    job_id              UUID,                           -- referência ao job de processamento (FK adicionada depois)
    criado_por          UUID,                           -- user_id (Supabase Auth)
    created_at          TIMESTAMPTZ         NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ         NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  importacoes_estoque                   IS 'Cabeçalho de importação/lote de entradas no estoque.';
COMMENT ON COLUMN importacoes_estoque.numero_documento  IS 'Número da Nota Fiscal ou Ordem de Compra.';
COMMENT ON COLUMN importacoes_estoque.status            IS 'Ciclo de vida do processamento da importação.';
COMMENT ON COLUMN importacoes_estoque.criado_por        IS 'UUID do usuário autenticado via Supabase Auth.';

CREATE INDEX idx_importacoes_fornecedor   ON importacoes_estoque (fornecedor_id);
CREATE INDEX idx_importacoes_status       ON importacoes_estoque (status);
CREATE INDEX idx_importacoes_recebimento  ON importacoes_estoque (data_recebimento DESC);
CREATE INDEX idx_importacoes_job          ON importacoes_estoque (job_id);
