-- =====================================================================
-- Adega 335 — ZERAR O SISTEMA E CARREGAR OS PRODUTOS OFICIAIS
--
-- Apaga: vendas, fiados, caixas, sangrias/reforços, movimentações de
--        estoque, registro de atividades, combos e TODOS os produtos.
-- Troca a categoria "Destilados" por Whisky, Vodka, Gin e Cachaças,
-- e cria Bebidas mistas, Sucos e Isotônicos.
-- Cadastra os 110 produtos oficiais com preço R$ 0,00 e estoque 0.
-- Mantém: usuários (logins) e as demais categorias.
--
-- NÃO TEM VOLTA. Rode no SQL Editor do Supabase, uma única vez.
-- =====================================================================

begin;

-- 1. Apaga o movimento e os produtos antigos
delete from public.estoque_movimentos;
delete from public.venda_itens;
delete from public.vendas;
delete from public.caixa_movimentos;
delete from public.caixas;
delete from public.combo_itens;
delete from public.produtos;

-- 2. Categorias: sai "Destilados", entram as novas
delete from public.categorias where nome = 'Destilados';
insert into public.categorias (nome) values
  ('Whisky'),('Vodka'),('Gin'),('Cachaças'),('Bebidas mistas'),('Sucos'),('Isotônicos'),
  ('Cervejas'),('Refrigerantes'),('Água'),('Energéticos')
on conflict (nome) do nothing;

alter table public.produtos alter column id restart with 1;

-- 3. Produtos oficiais (preço e custo em R$ 0,00; estoque 0)
insert into public.produtos (nome, categoria_id, custo, preco, estoque, estoque_minimo)
select p.nome, c.id, 0, 0, 0, 0
from (values
  ('Whisky', 'Chanceler'),
  ('Whisky', 'Passport Selection'),
  ('Whisky', 'Passport Honey (mel)'),
  ('Whisky', 'Bell''s'),
  ('Whisky', 'Cavalo Branco'),
  ('Whisky', 'Ballantine''s'),
  ('Whisky', 'Ballantine''s 10 anos'),
  ('Whisky', 'Jack Daniel''s Nº 7'),
  ('Whisky', 'Jack Daniel''s Honey (mel)'),
  ('Whisky', 'Jack Daniel''s Blackberry'),
  ('Whisky', 'Jack Daniel''s Apple (maçã verde)'),
  ('Whisky', 'Johnnie Walker Red Label'),
  ('Whisky', 'Johnnie Walker Black Label'),
  ('Whisky', 'Johnnie Walker Gold Label'),
  ('Whisky', 'Old Parr'),
  ('Whisky', 'Buchanan''s'),
  ('Whisky', 'Chivas Regal'),
  ('Vodka', 'Askov'),
  ('Vodka', 'Smirnoff'),
  ('Vodka', 'Absolut Tradicional'),
  ('Vodka', 'Absolut Raspberri'),
  ('Vodka', 'Absolut Citron'),
  ('Vodka', 'Cîroc Tradicional'),
  ('Vodka', 'Cîroc Red Berry'),
  ('Vodka', 'GreenGoose'),
  ('Gin', 'R''M Tradicional'),
  ('Gin', 'R''M Melancia'),
  ('Gin', 'Eternity Tradicional'),
  ('Gin', 'Eternity Morango e Pêssego'),
  ('Gin', 'Eternity Coco com Açaí'),
  ('Gin', 'Eternity Melancia'),
  ('Gin', 'Eternity Bossa Nova'),
  ('Gin', 'Eternity Bananinha'),
  ('Gin', 'Rocks Tradicional'),
  ('Gin', 'Rocks Strawberry'),
  ('Gin', 'Gordon''s'),
  ('Gin', 'Beefeater Tradicional'),
  ('Gin', 'Beefeater Strawberry'),
  ('Gin', 'Beefeater Blackberry'),
  ('Gin', 'Bombay Sapphire'),
  ('Gin', 'Tanqueray Tradicional'),
  ('Gin', 'Tanqueray Bossa Nova'),
  ('Gin', 'Tanqueray Sevilla'),
  ('Gin', 'Tanqueray Royale'),
  ('Cachaças', 'Velho Barreiro'),
  ('Cachaças', '51'),
  ('Cachaças', 'Canelinha da Rocha'),
  ('Cachaças', 'Dreher'),
  ('Cachaças', 'Paratudo'),
  ('Cachaças', 'Jurupinga'),
  ('Cachaças', 'Contini'),
  ('Cachaças', 'Campari'),
  ('Cachaças', 'Ypióca Gold'),
  ('Cachaças', 'Domecq'),
  ('Cachaças', 'São Francisco'),
  ('Cachaças', 'Aperol'),
  ('Cachaças', 'Busca Brisa'),
  ('Cervejas', 'Heineken lata 269ml'),
  ('Cervejas', 'Original lata 269ml'),
  ('Cervejas', 'Amstel lata 269ml'),
  ('Cervejas', 'Império lata 269ml'),
  ('Cervejas', 'Brahma Duplo Malte lata 269ml'),
  ('Cervejas', 'Skol lata 269ml'),
  ('Cervejas', 'Itaipava lata 269ml'),
  ('Bebidas mistas', 'Smirnoff Ice Raspberry 275ml'),
  ('Bebidas mistas', 'Smirnoff Ice Tropical 275ml'),
  ('Bebidas mistas', 'Smirnoff Ice Tradicional 275ml'),
  ('Bebidas mistas', 'Xeque Mate 362ml'),
  ('Bebidas mistas', 'Draft Tradicional 600ml'),
  ('Sucos', 'Del Valle Uva lata 290ml'),
  ('Sucos', 'Del Valle Manga lata 290ml'),
  ('Sucos', 'Del Valle Goiaba lata 290ml'),
  ('Sucos', 'Del Valle Pêssego lata 290ml'),
  ('Sucos', 'Maguary Morango caixa 1L'),
  ('Sucos', 'Maguary Maracujá caixa 1L'),
  ('Refrigerantes', 'Tubaína garrafa 550ml'),
  ('Refrigerantes', 'Itubaína Retrô vidro 355ml'),
  ('Refrigerantes', 'H2OH! Limoneto'),
  ('Isotônicos', 'Gatorade Laranja 500ml'),
  ('Isotônicos', 'Gatorade Tangerina 500ml'),
  ('Água', 'Água sem gás Lindoya 1,5L'),
  ('Água', 'Água sem gás Lindoya 500ml'),
  ('Água', 'Água com gás Lindoya 1,5L'),
  ('Água', 'Água com gás Lindoya 300ml'),
  ('Água', 'Água Tônica 350ml'),
  ('Energéticos', 'Red Bull Tropical 250ml'),
  ('Energéticos', 'Red Bull Tradicional 250ml'),
  ('Energéticos', 'Red Bull Tradicional Zero 250ml'),
  ('Energéticos', 'Red Bull Blueberry com Baunilha Zero 250ml'),
  ('Energéticos', 'Red Bull Melancia 250ml'),
  ('Energéticos', 'Red Bull Cereja com Baunilha Zero 250ml'),
  ('Energéticos', 'Red Bull Nectarina Zero 250ml'),
  ('Energéticos', 'Red Bull Carnaval Zero 250ml'),
  ('Energéticos', 'Red Bull Morango e Pêssego 250ml'),
  ('Energéticos', 'Monster Tradicional 473ml'),
  ('Energéticos', 'Monster Tradicional Zero 473ml'),
  ('Energéticos', 'Monster Mango Loco 473ml'),
  ('Energéticos', 'Monster Mango Loco Zero 473ml'),
  ('Energéticos', 'Monster Khaotic 473ml'),
  ('Energéticos', 'Monster Melancia Zero 473ml'),
  ('Energéticos', 'Monster Pêssego Zero 473ml'),
  ('Energéticos', 'Bally lata Morango e Pêssego 473ml'),
  ('Energéticos', 'Bally Tradicional 2L'),
  ('Energéticos', 'Bally Morango e Pêssego 2L'),
  ('Energéticos', 'Bally Melancia 2L'),
  ('Energéticos', 'Bally Tropical 2L'),
  ('Energéticos', 'Bally Coco com Açaí 2L'),
  ('Energéticos', 'Bally Maçã Verde 2L'),
  ('Energéticos', 'Bally Tadalla 2L'),
  ('Energéticos', 'Vibe Morango e Pêssego 2L')
) as p(categoria, nome)
join public.categorias c on c.nome = p.categoria;

-- 4. Limpa os registros gerados pelo próprio cadastro e recomeça a numeração
delete from public.estoque_movimentos;
delete from public.auditoria;
alter table public.vendas alter column id restart with 1;
alter table public.venda_itens alter column id restart with 1;
alter table public.caixas alter column id restart with 1;
alter table public.caixa_movimentos alter column id restart with 1;
alter table public.estoque_movimentos alter column id restart with 1;
alter table public.auditoria alter column id restart with 1;

commit;

-- Conferência: produtos por categoria (total esperado: 110)
select c.nome as categoria, count(p.id) as produtos
from public.categorias c left join public.produtos p on p.categoria_id = c.id
group by c.nome order by c.nome;
