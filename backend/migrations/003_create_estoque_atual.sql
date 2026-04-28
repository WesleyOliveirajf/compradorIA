-- =============================================================
-- 003_create_estoque_atual.sql
-- Saldo consolidado por produto (view materializada via tabela).
-- Atualizada automaticamente por trigger nas movimentações.
-- =============================================================

CREATE TABLE IF NOT EXISTS estoque_atual (
    id              UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    produto_id      UUID            NOT NULL UNIQUE REFERENCES produtos (id) ON DELETE CASCADE,
    quantidade      NUMERIC(12, 3)  NOT NULL DEFAULT 0,
    custo_medio     NUMERIC(12, 4)  NOT NULL DEFAULT 0,
    ultima_entrada  TIMESTAMPTZ,
    ultima_saida    TIMESTAMPTZ,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_quantidade_nao_negativa CHECK (quantidade >= 0),
    CONSTRAINT chk_custo_medio_nao_negativo CHECK (custo_medio >= 0)
);

COMMENT ON TABLE  estoque_atual              IS 'Saldo atual por produto. Mantido via trigger.';
COMMENT ON COLUMN estoque_atual.produto_id   IS 'Relação 1:1 com produtos.';
COMMENT ON COLUMN estoque_atual.custo_medio  IS 'Custo médio ponderado calculado a cada entrada.';

-- Garante que todo produto já cadastrado tenha um registro de saldo (saldo zero)
CREATE OR REPLACE FUNCTION fn_inicializar_estoque_atual()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO estoque_atual (produto_id, quantidade, custo_medio)
    VALUES (NEW.id, 0, 0)
    ON CONFLICT (produto_id) DO NOTHING;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_inicializar_estoque_atual
AFTER INSERT ON produtos
FOR EACH ROW EXECUTE FUNCTION fn_inicializar_estoque_atual();
