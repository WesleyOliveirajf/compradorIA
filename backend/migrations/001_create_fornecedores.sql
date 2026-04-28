-- =============================================================
-- 001_create_fornecedores.sql
-- Empresas ou pessoas que fornecem produtos ao estoque.
-- =============================================================

CREATE TABLE IF NOT EXISTS fornecedores (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    nome            TEXT        NOT NULL,
    cnpj            TEXT        UNIQUE,
    email           TEXT,
    telefone        TEXT,
    endereco        TEXT,
    ativo           BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  fornecedores            IS 'Cadastro de fornecedores de produtos.';
COMMENT ON COLUMN fornecedores.cnpj       IS 'CNPJ formatado (somente dígitos recomendado).';
COMMENT ON COLUMN fornecedores.ativo      IS 'Permite desativar sem excluir o registro.';

CREATE INDEX idx_fornecedores_cnpj   ON fornecedores (cnpj);
CREATE INDEX idx_fornecedores_ativo  ON fornecedores (ativo);
