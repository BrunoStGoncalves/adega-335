-- =====================================================================
-- Adega 335 — Atualização 003: operador ajuda em Produtos e Estoque
-- Rode este arquivo inteiro UMA vez no SQL Editor (depois do 001 e 002).
--
-- O operador PODE:  ver produtos (sem custo), cadastrar produto novo,
--                   editar nome/categoria/marca/códigos/descrição/estoque
--                   mínimo, e registrar ENTRADA de mercadoria.
-- O operador NÃO PODE: ver custo/margem, mudar preço de produto já
--                   cadastrado, excluir, mexer em combos, fazer saída
--                   ou ajuste de estoque. Tudo fica com o nome de quem fez.
-- =====================================================================

-- 1. Lista de produtos para as telas de Produtos e Estoque.
--    O custo só vem preenchido para o dono.
create or replace function public.produtos_gestao()
returns table (id bigint, nome text, categoria_id bigint, categoria text, marca text,
               codigo_barras text, codigo_interno text, descricao text,
               custo numeric, preco numeric, estoque integer, estoque_minimo integer,
               eh_combo boolean, ativo boolean)
language plpgsql stable security definer set search_path = public as $$
declare dono boolean := eh_dono();
begin
  perform exigir_ativo();
  return query
  select p.id, p.nome, p.categoria_id, c.nome, p.marca, p.codigo_barras, p.codigo_interno, p.descricao,
         case when dono then p.custo end, p.preco, p.estoque, p.estoque_minimo, p.eh_combo, p.ativo
  from produtos p join categorias c on c.id = p.categoria_id
  where p.ativo or dono
  order by p.nome;
end $$;

-- 2. Cadastro/edição feito pelo operador (o dono continua usando a tela completa)
create or replace function public.salvar_produto_operador(p_id bigint, p_dados jsonb) returns bigint
language plpgsql security definer set search_path = public as $$
declare v_id bigint; v_preco numeric; v_estoque int; p produtos;
begin
  perform exigir_ativo();
  if coalesce(trim(p_dados->>'nome'),'') = '' then raise exception 'Informe o nome do produto.'; end if;
  if (p_dados->>'categoria_id') is null then raise exception 'Escolha a categoria.'; end if;

  if p_id is null then
    v_preco := (p_dados->>'preco')::numeric;
    if v_preco is null or v_preco <= 0 then raise exception 'Informe o preço de venda (maior que zero).'; end if;
    v_estoque := coalesce((p_dados->>'estoque')::int, 0);
    if v_estoque < 0 then raise exception 'Estoque inicial inválido.'; end if;
    insert into produtos (nome, categoria_id, marca, codigo_barras, codigo_interno, descricao, custo, preco, estoque, estoque_minimo)
    values (trim(p_dados->>'nome'), (p_dados->>'categoria_id')::bigint, nullif(trim(p_dados->>'marca'),''),
            nullif(trim(p_dados->>'codigo_barras'),''), nullif(trim(p_dados->>'codigo_interno'),''),
            nullif(trim(p_dados->>'descricao'),''), 0, v_preco, v_estoque,
            greatest(coalesce((p_dados->>'estoque_minimo')::int, 0), 0))
    returning id into v_id;
    return v_id;
  end if;

  select * into p from produtos where id = p_id;
  if p.id is null or not p.ativo then raise exception 'Produto não encontrado.'; end if;
  if p.eh_combo then raise exception 'Combos só podem ser alterados pelo proprietário.'; end if;
  update produtos set
    nome = trim(p_dados->>'nome'),
    categoria_id = (p_dados->>'categoria_id')::bigint,
    marca = nullif(trim(p_dados->>'marca'),''),
    codigo_barras = nullif(trim(p_dados->>'codigo_barras'),''),
    codigo_interno = nullif(trim(p_dados->>'codigo_interno'),''),
    descricao = nullif(trim(p_dados->>'descricao'),''),
    estoque_minimo = greatest(coalesce((p_dados->>'estoque_minimo')::int, 0), 0)
  where id = p_id;
  perform registrar_auditoria('editou_produto', jsonb_build_object('produto', trim(p_dados->>'nome')));
  return p_id;
end $$;

-- 3. Movimentar estoque: operador só registra ENTRADA; saída e ajuste são do dono
create or replace function public.movimentar_estoque(p_produto bigint, p_tipo text, p_quantidade int, p_motivo text)
returns integer
language plpgsql security definer set search_path = public as $$
declare v_delta int; v_novo int; p produtos;
begin
  perform exigir_ativo();
  if p_tipo <> 'entrada' and not eh_dono() then
    raise exception 'Somente o proprietário pode fazer saída ou ajuste de estoque.';
  end if;
  select * into p from produtos where id = p_produto for update;
  if p.id is null then raise exception 'Produto não encontrado.'; end if;
  if p.eh_combo then raise exception 'Combo não tem estoque próprio. Movimente os produtos dele.'; end if;
  if p_quantidade is null or p_quantidade < 0 then raise exception 'Quantidade inválida.'; end if;
  if p_tipo in ('entrada','saida') and p_quantidade = 0 then raise exception 'Informe uma quantidade maior que zero.'; end if;
  v_delta := case p_tipo when 'entrada' then p_quantidade
                         when 'saida' then -p_quantidade
                         when 'ajuste' then p_quantidade - p.estoque
                         else null end;
  if v_delta is null then raise exception 'Tipo inválido.'; end if;
  if p.estoque + v_delta < 0 then raise exception 'O estoque não pode ficar negativo.'; end if;
  perform set_config('adega.mov_estoque', 'sim', true);
  update produtos set estoque = estoque + v_delta where id = p.id returning estoque into v_novo;
  perform set_config('adega.mov_estoque', '', true);
  insert into estoque_movimentos (produto_id, tipo, quantidade, estoque_depois, motivo, usuario_id)
  values (p.id, p_tipo, v_delta, v_novo, p_motivo, auth.uid());
  if p_tipo = 'ajuste' then
    perform registrar_auditoria('ajustou_estoque', jsonb_build_object('produto', p.nome, 'antes', p.estoque, 'depois', v_novo, 'motivo', p_motivo));
  end if;
  return v_novo;
end $$;

-- 4. Histórico de estoque (sem valores em R$, pode ser visto pelos dois perfis)
create or replace function public.historico_estoque(p_limite int default 100)
returns table (id bigint, criado_em timestamptz, produto text, tipo text, quantidade integer,
               estoque_depois integer, motivo text, usuario text)
language plpgsql stable security definer set search_path = public as $$
begin
  perform exigir_ativo();
  return query
  select m.id, m.criado_em, p.nome, m.tipo, m.quantidade, m.estoque_depois, m.motivo,
         (select nome from perfis where perfis.id = m.usuario_id)
  from estoque_movimentos m join produtos p on p.id = m.produto_id
  order by m.id desc
  limit least(greatest(coalesce(p_limite, 100), 1), 500);
end $$;

-- 5. Permissões
revoke execute on function public.produtos_gestao(), public.salvar_produto_operador(bigint,jsonb),
  public.historico_estoque(int) from public, anon;
grant execute on function public.produtos_gestao(), public.salvar_produto_operador(bigint,jsonb),
  public.historico_estoque(int), public.movimentar_estoque(bigint,text,int,text) to authenticated;
