-- =====================================================================
-- Adega 335 — LIMPAR DADOS DE TESTE (rodar UMA vez, antes de entregar)
--
-- Apaga: vendas, itens de venda, fiados, caixas, sangrias/reforços,
--        movimentações de estoque e o registro de atividades.
-- Mantém: produtos, combos, categorias e usuários.
--
-- ATENÇÃO: não tem volta. Rode só no dia da entrega, antes do cliente
-- começar a vender de verdade. Depois, faça a contagem do estoque real
-- (tela Estoque → Ajuste) para cada produto.
-- =====================================================================

begin;

delete from public.estoque_movimentos;
delete from public.venda_itens;
delete from public.vendas;
delete from public.caixa_movimentos;
delete from public.caixas;
delete from public.auditoria;

-- Recomeça a numeração (venda nº 1, caixa nº 1)
alter table public.vendas alter column id restart with 1;
alter table public.venda_itens alter column id restart with 1;
alter table public.caixas alter column id restart with 1;
alter table public.caixa_movimentos alter column id restart with 1;
alter table public.estoque_movimentos alter column id restart with 1;
alter table public.auditoria alter column id restart with 1;

commit;

-- Conferência: tudo deve dar 0
select
  (select count(*) from public.vendas)              as vendas,
  (select count(*) from public.caixas)              as caixas,
  (select count(*) from public.estoque_movimentos)  as movimentacoes,
  (select count(*) from public.produtos)            as produtos_mantidos;
