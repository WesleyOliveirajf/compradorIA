-- =============================================================
-- seed.sql — dados de exemplo para desenvolvimento
-- Execute APÓS todas as migrations.
-- =============================================================

-- Fornecedores
INSERT INTO fornecedores (id, nome, cnpj, email) VALUES
    ('00000000-0000-0000-0000-000000000001', 'Distribuidora Alpha Ltda', '12345678000190', 'contato@alpha.com'),
    ('00000000-0000-0000-0000-000000000002', 'Fornecedora Beta S/A',     '98765432000155', 'vendas@beta.com');

-- Produtos
INSERT INTO produtos (id, sku, nome, unidade_medida, preco_custo, preco_venda, estoque_minimo, fornecedor_id) VALUES
    ('10000000-0000-0000-0000-000000000001', 'PROD-001', 'Notebook Dell i5',  'UN', 2800.00, 3999.90, 2, '00000000-0000-0000-0000-000000000001'),
    ('10000000-0000-0000-0000-000000000002', 'PROD-002', 'Mouse sem fio',     'UN',   45.00,   89.90, 5, '00000000-0000-0000-0000-000000000002'),
    ('10000000-0000-0000-0000-000000000003', 'PROD-003', 'Cabo HDMI 2m',      'UN',   12.00,   29.90, 10, NULL);

-- Job de processamento
INSERT INTO jobs (id, tipo, status, payload) VALUES
    ('20000000-0000-0000-0000-000000000001', 'importacao_estoque', 'concluido', '{"origem": "seed"}');

-- Importação de estoque
INSERT INTO importacoes_estoque (id, fornecedor_id, numero_documento, status, job_id) VALUES
    ('30000000-0000-0000-0000-000000000001',
     '00000000-0000-0000-0000-000000000001',
     'NF-2024-001',
     'concluida',
     '20000000-0000-0000-0000-000000000001');

-- Movimentações (entradas via importação — trigger atualiza estoque_atual automaticamente)
INSERT INTO estoque_movimentacoes (produto_id, tipo, quantidade, custo_unitario, importacao_id) VALUES
    ('10000000-0000-0000-0000-000000000001', 'entrada', 10, 2800.00, '30000000-0000-0000-0000-000000000001'),
    ('10000000-0000-0000-0000-000000000002', 'entrada', 50,   45.00, '30000000-0000-0000-0000-000000000001'),
    ('10000000-0000-0000-0000-000000000003', 'entrada', 30,   12.00, '30000000-0000-0000-0000-000000000001');

-- Saída de exemplo
INSERT INTO estoque_movimentacoes (produto_id, tipo, quantidade, preco_unitario) VALUES
    ('10000000-0000-0000-0000-000000000002', 'saida', 5, 89.90);
