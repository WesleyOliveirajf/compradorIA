-- =============================================================
-- 002_create_produtos.sql
-- Catálogo de produtos gerenciados no estoque.
-- =============================================================

CREATE TABLE IF NOT EXISTS produtos (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    sku                 TEXT        NOT NULL UNIQUE,
    nome                TEXT        NOT NULL,
    descricao           TEXT,
    unidade_medida      TEXT        NOT NULL DEFAULT 'UN',  -- ex: UN, KG, L, CX
    preco_custo         NUMERIC(12, 2),
    preco_venda         NUMERIC(12, 2),
    estoque_minimo      NUMERIC(12, 3) NOT NULL DEFAULT 0,
    estoque_maximo      NUMERIC(12, 3),
    fornecedor_id       UUID        REFERENCES fornecedores (id) ON DELETE SET NULL,
    categoria           TEXT,
    ativo               BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_preco_custo_positivo  CHECK (preco_custo  IS NULL OR preco_custo  >= 0),
    CONSTRAINT chk_preco_venda_positivo  CHECK (preco_venda  IS NULL OR preco_venda  >= 0),
    CONSTRAINT chk_estoque_minimo_valido CHECK (estoque_minimo >= 0),
    CONSTRAINT chk_estoque_maximo_valido CHECK (
        estoque_maximo IS NULL OR estoque_maximo >= estoque_minimo
    )
);

COMMENT ON TABLE  produtos               IS 'Catálogo de produtos gerenciados no estoque.';
COMMENT ON COLUMN produtos.sku           IS 'Código único de identificação do produto (Stock Keeping Unit).';
COMMENT ON COLUMN produtos.unidade_medida IS 'Unidade de controle: UN, KG, L, CX, etc.';
COMMENT ON COLUMN produtos.estoque_minimo IS 'Gatilho de alerta de reposição.';
COMMENT ON COLUMN produtos.fornecedor_id  IS 'Fornecedor principal do produto.';

CREATE INDEX idx_produtos_sku          ON produtos (sku);
CREATE INDEX idx_produtos_fornecedor   ON produtos (fornecedor_id);
CREATE INDEX idx_produtos_categoria    ON produtos (categoria);
CREATE INDEX idx_produtos_ativo        ON produtos (ativo);
