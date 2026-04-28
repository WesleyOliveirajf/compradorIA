-- =============================================================
-- schema.sql — script consolidado (todas as migrations em ordem)
-- Uso: psql $DATABASE_URL -f schema.sql
--      ou cole no SQL Editor do Supabase
-- =============================================================

\i migrations/001_create_fornecedores.sql
\i migrations/002_create_produtos.sql
\i migrations/003_create_estoque_atual.sql
\i migrations/004_create_importacoes_estoque.sql
\i migrations/005_create_estoque_movimentacoes.sql
\i migrations/006_create_jobs.sql
