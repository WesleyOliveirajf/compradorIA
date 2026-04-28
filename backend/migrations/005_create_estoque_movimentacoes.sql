-- =============================================================
-- 005_create_estoque_movimentacoes.sql
-- Registro imutável de cada movimentação de estoque (ledger).
-- Nunca deletar — usar estorno para corrigir.
-- =============================================================

CREATE TYPE tipo_movimentacao AS ENUM (
    'entrada',          -- recebimento de mercadoria
    'saida',            -- venda, consumo, baixa
    'ajuste_positivo',  -- inventário / correção para cima
    'ajuste_negativo',  -- inventário / correção para baixo
    'estorno'           -- cancela outra movimentação
);

CREATE TABLE IF NOT EXISTS estoque_movimentacoes (
    id                  UUID                PRIMARY KEY DEFAULT gen_random_uuid(),
    produto_id          UUID                NOT NULL REFERENCES produtos (id) ON DELETE RESTRICT,
    tipo                tipo_movimentacao   NOT NULL,
    quantidade          NUMERIC(12, 3)      NOT NULL,
    custo_unitario      NUMERIC(12, 4),
    preco_unitario      NUMERIC(12, 4),
    importacao_id       UUID                REFERENCES importacoes_estoque (id) ON DELETE SET NULL,
    movimentacao_ref_id UUID                REFERENCES estoque_movimentacoes (id) ON DELETE SET NULL,
    observacoes         TEXT,
    realizado_por       UUID,               -- user_id (Supabase Auth)
    created_at          TIMESTAMPTZ         NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_quantidade_positiva    CHECK (quantidade > 0),
    CONSTRAINT chk_custo_nao_negativo     CHECK (custo_unitario  IS NULL OR custo_unitario  >= 0),
    CONSTRAINT chk_preco_nao_negativo     CHECK (preco_unitario  IS NULL OR preco_unitario  >= 0),
    -- estorno obriga referência à movimentação original
    CONSTRAINT chk_estorno_requer_ref     CHECK (
        tipo != 'estorno' OR movimentacao_ref_id IS NOT NULL
    )
);

COMMENT ON TABLE  estoque_movimentacoes                       IS 'Ledger imutável de todas as movimentações de estoque.';
COMMENT ON COLUMN estoque_movimentacoes.tipo                  IS 'Tipo da operação realizada.';
COMMENT ON COLUMN estoque_movimentacoes.importacao_id         IS 'Vínculo com lote de importação (entradas).';
COMMENT ON COLUMN estoque_movimentacoes.movimentacao_ref_id   IS 'Referência à movimentação original em caso de estorno.';

CREATE INDEX idx_mov_produto        ON estoque_movimentacoes (produto_id);
CREATE INDEX idx_mov_tipo           ON estoque_movimentacoes (tipo);
CREATE INDEX idx_mov_importacao     ON estoque_movimentacoes (importacao_id);
CREATE INDEX idx_mov_created_at     ON estoque_movimentacoes (created_at DESC);
CREATE INDEX idx_mov_ref            ON estoque_movimentacoes (movimentacao_ref_id)
    WHERE movimentacao_ref_id IS NOT NULL;

-- ─── Trigger: atualiza estoque_atual após cada movimentação ──────────────────

CREATE OR REPLACE FUNCTION fn_atualizar_estoque_atual()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_delta     NUMERIC(12, 3);
    v_qtd_nova  NUMERIC(12, 3);
    v_custo_ant NUMERIC(12, 4);
    v_custo_nov NUMERIC(12, 4);
BEGIN
    -- Define o sinal do delta conforme o tipo
    v_delta := CASE NEW.tipo
        WHEN 'entrada'         THEN  NEW.quantidade
        WHEN 'saida'           THEN -NEW.quantidade
        WHEN 'ajuste_positivo' THEN  NEW.quantidade
        WHEN 'ajuste_negativo' THEN -NEW.quantidade
        WHEN 'estorno'         THEN  NEW.quantidade  -- o sinal correto vem da regra de negócio
        ELSE 0
    END;

    -- Busca saldo atual
    SELECT quantidade, custo_medio
    INTO v_qtd_nova, v_custo_ant
    FROM estoque_atual
    WHERE produto_id = NEW.produto_id;

    -- Calcula novo saldo
    v_qtd_nova := COALESCE(v_qtd_nova, 0) + v_delta;

    IF v_qtd_nova < 0 THEN
        RAISE EXCEPTION 'Saldo insuficiente para o produto %', NEW.produto_id;
    END IF;

    -- Recalcula custo médio ponderado apenas em entradas com custo informado
    IF NEW.tipo = 'entrada' AND NEW.custo_unitario IS NOT NULL THEN
        v_custo_nov := (
            (COALESCE(v_qtd_nova - v_delta, 0) * COALESCE(v_custo_ant, 0))
            + (NEW.quantidade * NEW.custo_unitario)
        ) / NULLIF(v_qtd_nova, 0);
    ELSE
        v_custo_nov := v_custo_ant;
    END IF;

    INSERT INTO estoque_atual (produto_id, quantidade, custo_medio, ultima_entrada, ultima_saida)
    VALUES (
        NEW.produto_id,
        v_qtd_nova,
        COALESCE(v_custo_nov, 0),
        CASE WHEN NEW.tipo = 'entrada' THEN NOW() ELSE NULL END,
        CASE WHEN NEW.tipo = 'saida'   THEN NOW() ELSE NULL END
    )
    ON CONFLICT (produto_id) DO UPDATE SET
        quantidade     = EXCLUDED.quantidade,
        custo_medio    = COALESCE(EXCLUDED.custo_medio, estoque_atual.custo_medio),
        ultima_entrada = COALESCE(EXCLUDED.ultima_entrada, estoque_atual.ultima_entrada),
        ultima_saida   = COALESCE(EXCLUDED.ultima_saida,   estoque_atual.ultima_saida),
        updated_at     = NOW();

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_atualizar_estoque_atual
AFTER INSERT ON estoque_movimentacoes
FOR EACH ROW EXECUTE FUNCTION fn_atualizar_estoque_atual();
