-- =============================================================
-- 006_create_jobs.sql
-- Fila de tarefas assíncronas (processamento de importações,
-- notificações, relatórios, etc.).
-- =============================================================

CREATE TYPE status_job AS ENUM (
    'pendente',
    'em_execucao',
    'concluido',
    'falhou',
    'cancelado'
);

CREATE TABLE IF NOT EXISTS jobs (
    id              UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    tipo            TEXT            NOT NULL,               -- ex: 'importacao_estoque', 'relatorio_pdf'
    status          status_job      NOT NULL DEFAULT 'pendente',
    payload         JSONB           NOT NULL DEFAULT '{}',  -- parâmetros de entrada
    resultado       JSONB,                                  -- saída ao concluir
    erro            TEXT,                                   -- mensagem de erro em caso de falha
    tentativas      SMALLINT        NOT NULL DEFAULT 0,
    max_tentativas  SMALLINT        NOT NULL DEFAULT 3,
    agendado_para   TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    iniciado_em     TIMESTAMPTZ,
    concluido_em    TIMESTAMPTZ,
    criado_por      UUID,                                   -- user_id (Supabase Auth)
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_tentativas_validas CHECK (tentativas <= max_tentativas)
);

COMMENT ON TABLE  jobs                  IS 'Fila de tarefas assíncronas do sistema.';
COMMENT ON COLUMN jobs.tipo             IS 'Identificador do tipo de job (usado pelo worker para despachar).';
COMMENT ON COLUMN jobs.payload          IS 'Parâmetros JSON de entrada do job.';
COMMENT ON COLUMN jobs.resultado        IS 'Saída JSON produzida pelo job ao concluir.';
COMMENT ON COLUMN jobs.max_tentativas   IS 'Limite de retentativas antes de marcar como falhou.';

CREATE INDEX idx_jobs_status          ON jobs (status);
CREATE INDEX idx_jobs_tipo            ON jobs (tipo);
CREATE INDEX idx_jobs_agendado_para   ON jobs (agendado_para) WHERE status = 'pendente';
CREATE INDEX idx_jobs_criado_por      ON jobs (criado_por);

-- ─── FK reversa: importacoes_estoque.job_id → jobs ───────────────────────────
ALTER TABLE importacoes_estoque
    ADD CONSTRAINT fk_importacoes_job
    FOREIGN KEY (job_id) REFERENCES jobs (id) ON DELETE SET NULL;
