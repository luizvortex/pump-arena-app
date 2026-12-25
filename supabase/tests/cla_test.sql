-- Roda em um Postgres vazio, com um "auth" de mentira:
--   createdb cla && psql -v ON_ERROR_STOP=1 -d cla -f supabase/tests/cla_test.sql
do $$ begin
  if to_regrole('anon') is null then create role anon; end if;
  if to_regrole('authenticated') is null then create role authenticated; end if;
  if to_regrole('quem_apaga') is null then create role quem_apaga; end if;
end $$;
create schema auth;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable
  as $$ select nullif(current_setting('teste.uid', true), '')::uuid $$;
grant usage on schema auth, public to anon, authenticated;
-- O Supabase libera tudo por padrão; a migração precisa fechar sozinha.
alter default privileges in schema public grant all on tables to anon, authenticated;
alter default privileges in schema public grant execute on functions to anon, authenticated;
\ir ../migrations/20261224120000_conta.sql
\ir ../migrations/20261224150000_duelos.sql
\ir ../migrations/20261224210000_ranqueada.sql
\ir ../migrations/20261224230000_ranqueada_modos.sql
\ir ../migrations/20261225120000_cla.sql
\ir ../migrations/20261225130000_correcoes.sql

-- Ajudantes. As funções *_at são chamadas direto, com a hora escolhida.
create schema teste;
grant usage on schema teste to authenticated;
create function teste.id(n int) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid $$;
create function teste.sou(n int) returns void language sql as $$
  select set_config('teste.uid', teste.id(n)::text, false) $$;
create function teste.brasao() returns jsonb language sql immutable as $$
  select '{"shape":1,"field":2,"symbol":3,"frame":4,"colorA":5,"colorB":6,"colorC":63}'::jsonb $$;
create function teste.cartao(n int) returns jsonb language sql immutable as $$
  select jsonb_build_object('name', 'P' || n, 'class', 'warrior', 'avatar', '{}'::jsonb, 'email', 'x@y.z') $$;
-- Segunda-feira, 4 de janeiro de 2027, 12:00 em Brasília, mais [d].
create function teste.h(d interval default '0') returns timestamptz language sql immutable as $$
  select '2027-01-04 12:00-03'::timestamptz + d $$;
create function teste.recusa(comando text, codigo text) returns void language plpgsql as $$
declare estado text; texto text; begin
  begin execute comando;
  exception when others then
    get stacked diagnostics estado = returned_sqlstate, texto = message_text;
  end;
  assert codigo in (estado, texto) and (texto = codigo) = (coalesce(estado, '') = 'PC001'),
    format('%s: esperava %s, veio %s %s', comando, codigo, estado, texto);
end $$;
create function teste.funda(n int, nome text default 'Lobos do Norte', entrada text default 'open',
  runas int default 0, t timestamptz default teste.h()) returns uuid language sql as $$
  select (public.clan_create_at(teste.id(n), nome, 'Treino todo dia', teste.brasao(),
    entrada, runas, teste.cartao(n), t)->'clan'->>'id')::uuid $$;
create function teste.entra(n int, cla uuid, t timestamptz default teste.h()) returns jsonb language sql as $$
  select public.clan_join_at(teste.id(n), cla, teste.cartao(n), t) $$;
create function teste.m(n int) returns uuid language sql as $$
  select id from public.clan_members where user_id = teste.id(n) $$;
create function teste.cargo(n int) returns text language sql as $$
  select role from public.clan_members where user_id = teste.id(n) $$;
create function teste.poe(n int, cargo text) returns void language sql as $$
  update public.clan_members set role = cargo where user_id = teste.id(n) $$;
create function teste.bate(n int, flexoes int, t timestamptz) returns jsonb language sql as $$
  select public.clan_strike_at(teste.id(n), jsonb_build_object('pushUp', flexoes, 'sitUp', 0, 'squat', 0), t) $$;
create function teste.ouro(n int) returns int language sql as $$
  select coalesce((select gold from public.clan_people where user_id = teste.id(n)), 0) $$;
create function teste.livre() returns void language sql as $$
  update public.clan_people set wait_until = null $$;
create function teste.limpa() returns void language sql as $$
  delete from public.clans; delete from public.clan_people; delete from public.ranked_breath;
  delete from public.ranked $$;

insert into auth.users select teste.id(n) from generate_series(1, 60) n;

\echo permissões
do $$ declare f record; t text; livres text[] := '{}'; begin
  for f in select p.oid, p.proname, p.prosecdef, p.proconfig, p.proargtypes, p.pronargs from pg_proc p
    where pronamespace = 'public'::regnamespace and proname like 'clan\_%' loop
    assert not has_function_privilege('anon', f.oid, 'execute'), 'anon chama ' || f.proname;
    assert f.proconfig = '{"search_path=\"\""}', 'search_path de ' || f.proname;
    if has_function_privilege('authenticated', f.oid, 'execute') then
      assert f.prosecdef, 'sem definer: ' || f.proname;
      livres := livres || f.proname::text;
    end if;
  end loop;
  assert (select array_agg(x order by x) from unnest(livres) x) = array['clan_answer', 'clan_ask',
    'clan_cancel', 'clan_card', 'clan_create', 'clan_disband', 'clan_edit', 'clan_give', 'clan_home',
    'clan_join', 'clan_kick', 'clan_leave', 'clan_report', 'clan_role', 'clan_say', 'clan_search',
    'clan_strike', 'clan_view'], 'abertas: ' || livres::text;
  assert (select count(*) from pg_class where relnamespace = 'public'::regnamespace
    and relkind = 'r' and relname like 'clan%') = 11, 'tabela nova sem conferir';
  for t in select relname from pg_class where relnamespace = 'public'::regnamespace
    and relkind = 'r' and relname like 'clan%' loop
    assert (select relrowsecurity from pg_class where oid = ('public.' || t)::regclass), 'RLS de ' || t;
    assert not has_table_privilege('authenticated', 'public.' || t,
      'select,insert,update,delete,truncate,references,trigger'), 'mexe em ' || t;
    assert not has_table_privilege('anon', 'public.' || t,
      'select,insert,update,delete,truncate,references,trigger'), 'anon mexe em ' || t;
  end loop;
end $$;
-- Com os nomes de argumento do contrato, sem conta e pelo papel de verdade.
create table teste.chamadas (c text);
insert into teste.chamadas values ('clan_home()'), ('clan_search(query => '''', open_only => false)'),
  ('clan_view(id => gen_random_uuid())'),
  ('clan_create(name => ''Abc'', description => '''', crest => teste.brasao(), entry => ''open'', min_runes => 0, card => ''{}'')'),
  ('clan_edit(name => ''Abc'', description => '''', crest => teste.brasao(), entry => ''open'', min_runes => 0)'),
  ('clan_join(id => gen_random_uuid(), card => ''{}'')'), ('clan_cancel(id => gen_random_uuid())'),
  ('clan_answer(request => gen_random_uuid(), accept => true)'), ('clan_leave()'),
  ('clan_kick(member => gen_random_uuid())'), ('clan_role(member => gen_random_uuid(), up => true)'),
  ('clan_disband()'), ('clan_say(phrase => 1)'), ('clan_ask(amount => 1)'),
  ('clan_give(ask => gen_random_uuid())'),
  ('clan_strike(reps => ''{"pushUp":1,"sitUp":1,"squat":1}'')'), ('clan_card(card => ''{}'')'),
  ('clan_report(clan => gen_random_uuid(), member => null, reason => ''name'')');
grant select on teste.chamadas to anon, authenticated;
grant usage on schema teste to anon;
set role anon;
select teste.recusa('select public.' || c, '42501') from teste.chamadas;
set role authenticated;
select set_config('teste.uid', '', false);
select teste.recusa('select public.' || c, '42501') from teste.chamadas;
-- Com conta e sem clã.
select teste.sou(1);
do $$ declare r jsonb; begin
  r := public.clan_home();
  assert r->'clan' = 'null' and r->'me' = 'null' and r->>'gold' = '0' and r->>'wait_s' = '0'
    and r->'requests_sent' = '[]' and r ? 'now', 'vazio: ' || r::text;
  assert public.clan_search('', false) = '[]', 'busca vazia';
end $$;
select teste.recusa('select public.' || c, 'no_clan') from teste.chamadas
  where c ~ '^clan_(edit|answer|leave|kick|role|disband|say|ask|give|strike)';
select teste.recusa('select public.' || c, 'not_found') from teste.chamadas
  where c ~ '^clan_(view|join|cancel|report)';
-- O caminho todo pela porta da frente.
do $$ declare r jsonb; id uuid; begin
  r := public.clan_create('  Clã   da Torre ', E'Linha 1\n\u200Blinha 2', teste.brasao(), 'open', 0, teste.cartao(1));
  id := (r->'clan'->>'id')::uuid;
  assert r->'clan'->>'name' = 'Clã da Torre' and r->'clan'->>'description' = 'Linha 1 linha 2', r::text;
  assert r->'clan'->>'tag' ~ '^#[2-9A-HJ-NP-Z]{6}$' and r->'clan'->>'max' = '30', 'etiqueta';
  assert r->'me'->>'role' = 'leader' and r->'me'->>'gifts_left' = '3', 'fundador';
  assert r->'clan'->'wall'->0->>'kind' = 'founded' and r->'clan'->'wall'->0->>'who' = 'P1', 'mural';
  assert not r::text ~ 'x@y|000000000001', 'vazou dado: ' || r::text;
  perform teste.sou(2);
  r := public.clan_join(id, teste.cartao(2));
  assert r->'clan'->>'count' = '2' and not r::text ~ 'user|00000000000', 'entrou';
  r := public.clan_view(id);
  assert jsonb_array_length(r->'members') = 2 and not r::text ~ 'blows|0000000000', 'visita: ' || r::text;
  assert public.clan_strike('{"pushUp":40,"sitUp":0,"squat":0}')->'clan'->'rift'->'mine' =
    '{"blows":120,"today":120,"days":1,"enough":true}', 'golpes';
  perform public.clan_ask(2);
  assert public.clan_report(id, null, 'name') is null, 'denúncia';
end $$;
reset role;
select teste.limpa();

\echo criar: nomes, filtro e validação
do $$ declare n text; begin
  foreach n in array array['ab', 'a', '', '   ', '---', 'Nome Muito Comprido', 'Lobo_1', 'Lobos!', 'Лобос', 'Oi <b>',
    'puta', 'P.U.T.A', 'p u t a', 'pu7a', 'PÚTA', 'Os Putos', 'puuuta', 'c u', 'Porra', 'p0rr4', 'Buceta Azul',
    'xcaralhox', 'Nazistas', 'H1tler', 'Merdas', 'f d p', 'filho-da-puta', 'Cuzão', 'Viados', 'Fodase', 'pica grossa',
    'Boceta', 'B0cetas', 'Puta1', '2puta', 'Porra2', 'p0rr41', 'put4s 99', 'Nazismo', 'Viadão', 'Viado5', 'Fudido'] loop
    perform teste.recusa(format('select teste.funda(1, %L)', n), 'name');
  end loop;
  foreach n in array array['Disputa', 'Computador', 'Reputação', 'Deputados', 'Culto Sagrado', 'Escudo Azul',
    'Corporação', 'Custo Zero', 'Pica-Pau', 'Análise', 'Cumbuca', 'Níger', 'Lobos 300', 'Ação-Ímpar', 'Clã 1 2 3',
    'Picareta', 'Viaduto 9', 'Nazaré', 'Bocejo', 'Disputa1', 'Computador2', 'Escudo10', 'Cubo 3', 'C4 U2',
    'Pica-Pau 2', 'Deputado5', 'Cuiabá 65', 'Porto 10'] loop
    assert public.clan_name(n) = n, 'falso positivo: ' || n;
  end loop;
  assert public.clan_plain('ÀÁÂÃÄÅÈÉÊËÌÍÎÏÒÓÔÕÖÙÚÛÜÇÑÝàáâãäåèéêëìíîïòóôõöùúûüçñýÿ')
    = 'aaaaaaeeeeiiiiooooouuuucnyaaaaaaeeeeiiiiooooouuuucnyy', 'acentos';
  perform teste.recusa('select public.clan_create_at(teste.id(1), ''Abc'', ''seu p u t o'', teste.brasao(), ''open'', 0, ''{}'')', 'name');
  perform teste.recusa('select public.clan_create_at(teste.id(1), ''Abc'', repeat(''a'', 121), teste.brasao(), ''open'', 0, ''{}'')', '22023');
  perform teste.recusa('select public.clan_create_at(teste.id(1), ''Abc'', '''', teste.brasao(), ''open'', 0, ''[]'')', '22023');
  foreach n in array array['aberto', null] loop
    perform teste.recusa(format('select public.clan_create_at(teste.id(1), ''Abc'', '''', teste.brasao(), %L, 0, ''{}'')', n), '22023');
  end loop;
  foreach n in array array['-100', '50', '2100', 'null'] loop
    perform teste.recusa(format('select public.clan_create_at(teste.id(1), ''Abc'', '''', teste.brasao(), ''open'', %s, ''{}'')', n), '22023');
  end loop;
  foreach n in array array['null', '''[]''', '''{}''', 'teste.brasao() - ''shape''', 'teste.brasao() || ''{"x":1}''',
    'teste.brasao() || ''{"shape":64}''', 'teste.brasao() || ''{"shape":-1}''', 'teste.brasao() || ''{"shape":1.5}''',
    'teste.brasao() || ''{"shape":"1"}''', 'teste.brasao() || ''{"shape":null}''', 'teste.brasao() || ''{"shape":1e99}'''] loop
    perform teste.recusa(format('select public.clan_create_at(teste.id(1), ''Abc'', '''', %s, ''open'', 0, ''{}'')', n), '22023');
  end loop;
  assert not exists (select from public.clans), 'nada ficou';
end $$;

\echo entrar, pedir e esperar
do $$ declare a uuid; b uuid; r jsonb; pedido uuid; n int; begin
  a := teste.funda(1); perform teste.recusa('select teste.funda(1)', 'in_clan');
  r := teste.entra(2, a);
  assert r->'me'->>'role' = 'hunter' and r->'clan'->'wall'->0->>'kind' = 'joined', 'entrou';
  perform teste.recusa(format('select teste.entra(2, %L)', a), 'in_clan');
  -- Sair: 1 hora sem entrar nem criar.
  r := public.clan_leave_at(teste.id(2), teste.h());
  assert r->'clan' = 'null' and r->>'wait_s' = '3600', 'espera: ' || r::text;
  perform teste.recusa(format('select teste.entra(2, %L, teste.h(''59 minutes''))', a), 'wait');
  perform teste.recusa('select teste.funda(2, t => teste.h(''59 minutes''))', 'wait');
  perform teste.entra(2, a, teste.h('1 hour'));
  -- Fechado, runas e escondido.
  update public.clans set entry = 'closed' where id = a;
  perform teste.recusa(format('select teste.entra(3, %L)', a), 'closed');
  update public.clans set entry = 'open', min_runes = 300 where id = a;
  perform teste.recusa(format('select teste.entra(3, %L)', a), 'runes');
  -- Vale a maior marca, em qualquer torre.
  insert into public.ranked (user_id, exercise, runes, best) values
    (teste.id(3), 'sitUp', 280, 300), (teste.id(3), 'squat', 10, 10);
  r := teste.entra(3, a);
  assert (select x->>'runes' from jsonb_array_elements(r->'clan'->'members') x where x->>'member' = teste.m(3)::text) = '280', 'runas de agora';
  update public.clans set min_runes = 0, hidden = true where id = a;
  perform teste.recusa(format('select teste.entra(4, %L)', a), 'not_found');
  perform teste.sou(4);
  assert public.clan_view(a)->>'name' = 'Clã' and public.clan_view(a)->>'description' = '', 'escondido na visita';
  r := public.clan_home_at(teste.id(1), teste.h());
  assert r->'clan'->>'name' = 'Clã' and r->'clan'->>'description' = '', 'escondido em casa';
  assert public.clan_search_at(teste.id(4), '', false) = '[]' and public.clan_search_at(teste.id(4), 'lobos', false) = '[]'
    and public.clan_search_at(teste.id(4), '#' || (select tag from public.clans), false) = '[]', 'escondido na busca';
  -- Pedidos.
  update public.clans set hidden = false, entry = 'request' where id = a;
  r := teste.entra(4, a);
  assert r->'clan' = 'null' and r->'requests_sent' = jsonb_build_array(a), 'pediu';
  perform teste.recusa(format('select teste.entra(4, %L)', a), 'already');
  assert public.clan_home_at(teste.id(2), teste.h())->'clan'->'requests' = '[]', 'Caçador não vê pedidos';
  r := public.clan_home_at(teste.id(1), teste.h())->'clan'->'requests';
  pedido := (r->0->>'request')::uuid;
  assert r->0->'card'->>'name' = 'P4' and r->0->>'runes' = '0' and not r::text ~ '0000000000', 'pedido: ' || r::text;
  r := public.clan_cancel_at(teste.id(4), a, teste.h());
  assert r->'requests_sent' = '[]', 'cancelou';
  perform teste.recusa(format('select public.clan_cancel_at(teste.id(4), %L)', a), 'not_found');
  perform teste.recusa(format('select public.clan_answer_at(teste.id(1), %L, true)', pedido), 'not_found');
  -- Recusado, aceito, e vencido em 3 dias.
  perform teste.entra(4, a);
  select id into pedido from public.clan_requests;
  perform public.clan_answer_at(teste.id(1), pedido, false, teste.h());
  assert teste.m(4) is null and not exists (select from public.clan_requests), 'recusado';
  perform teste.entra(4, a);
  select id into pedido from public.clan_requests;
  perform teste.recusa(format('select public.clan_answer_at(teste.id(1), %L, null)', pedido), '22023');
  perform teste.recusa(format('select public.clan_answer_at(teste.id(1), %L, true, teste.h(''3 days''))', pedido), 'not_found');
  assert public.clan_home_at(teste.id(4), teste.h('3 days'))->'requests_sent' = '[]', 'pedido vencido';
  b := teste.funda(5, 'Outro', 'request');
  perform teste.recusa(format('select public.clan_answer_at(teste.id(5), %L, true, teste.h())', pedido), 'not_found');
  perform teste.entra(4, b);
  r := public.clan_answer_at(teste.id(1), pedido, true, teste.h());
  assert teste.cargo(4) = 'hunter' and r->'clan'->>'count' = '4', 'aceito';
  assert not exists (select from public.clan_requests), 'os outros pedidos somem';
  -- Até 5 abertos.
  for n in 10..15 loop
    b := teste.funda(n, 'Clã ' || n, 'request');
    if n < 15 then perform teste.entra(20, b);
    else perform teste.recusa(format('select teste.entra(20, %L)', b), 'limit'); end if;
  end loop;
  perform teste.entra(20, b, teste.h('3 days'));
  assert (select count(*) from public.clan_requests where user_id = teste.id(20)) = 1, 'vencidos abrem lugar';
  -- Clã cheio.
  update public.clans set entry = 'open' where id = a;
  for n in 24..49 loop perform teste.entra(n, a); end loop;
  assert (select members from public.clans where id = a) = 30, 'trinta';
  perform teste.recusa(format('select teste.entra(50, %L)', a), 'full');
end $$;

\echo busca
do $$ declare r jsonb; begin
  r := public.clan_search_at(teste.id(50), '', false);
  assert r::text !~ 'Lobos do Norte' and jsonb_array_length(r) = 7, 'cheio não é recomendado: ' || r::text;
  assert not r::text ~ '0000000000|members', 'só o resumo';
  r := public.clan_search_at(teste.id(50), 'nórt', false);
  assert r->0->>'name' = 'Lobos do Norte' and r->0->>'count' = '30', 'começo de qualquer palavra';
  assert public.clan_search_at(teste.id(50), 'norte', true) = '[]', 'open_only tira o cheio';
  assert public.clan_search_at(teste.id(50), 'orte', false) = '[]', 'meio da palavra não';
  assert public.clan_search_at(teste.id(50), '!!!', false) = '[]', 'só sinais';
  assert public.clan_search_at(teste.id(50), 'a'' | b:* & !', false) = '[]', 'sinais da busca não quebram';
  assert jsonb_array_length(public.clan_search_at(teste.id(50), ' #' ||
    lower((select tag from public.clans where name = 'Outro')), false)) = 1, 'etiqueta';
  assert public.clan_search_at(teste.id(50), 'cla 10', false)->0->>'name' = 'Clã 10', 'duas palavras';
  update public.clans set min_runes = 100 where name = 'Clã 10';
  assert public.clan_search_at(teste.id(50), null, null)::text !~ 'Clã 10"', 'só onde pode entrar';
  perform teste.bate(12, 1, teste.h());
  assert public.clan_search_at(teste.id(50), '', false)->0->>'name' = 'Clã 12', 'mais ativo primeiro';
  perform teste.limpa();
end $$;

\echo cargos: cada um contra cada ação
create table teste.esperado (acao text, quem text, alvo text, vira text);
-- "vira" é o cargo do alvo depois; "fora" se saiu; o código se foi recusado.
insert into teste.esperado
select a, q, x, case
  when a = 'kick' and q = 'leader' and x <> 'leader' then 'fora'
  when a = 'kick' and q = 'vice' and x in ('captain', 'hunter') then 'fora'
  when a = 'kick' and q = 'captain' and x = 'hunter' then 'fora'
  when a = 'up' and q = 'leader' and x = 'hunter' then 'captain'
  when a = 'up' and q = 'leader' and x = 'captain' then 'vice'
  when a = 'up' and q = 'leader' and x = 'vice' then 'leader'
  when a = 'up' and q = 'vice' and x = 'hunter' then 'captain'
  when a = 'down' and q = 'leader' and x = 'vice' then 'captain'
  when a = 'down' and q in ('leader', 'vice') and x = 'captain' then 'hunter'
  else 'forbidden' end
from unnest('{kick,up,down}'::text[]) a, unnest('{leader,vice,captain,hunter}'::text[]) q,
  unnest('{leader,vice,captain,hunter}'::text[]) x;
do $$ declare e record; cla uuid; quem int; alvo int; comando text; begin
  for e in select * from teste.esperado loop
    perform teste.limpa();
    cla := teste.funda(1);
    for n in 2..7 loop perform teste.entra(n, cla); end loop;
    perform teste.poe(2, 'vice'), teste.poe(3, 'vice'), teste.poe(4, 'captain'), teste.poe(5, 'captain');
    quem := case e.quem when 'leader' then 1 when 'vice' then 2 when 'captain' then 4 else 6 end;
    -- Mestre contra Mestre é contra si mesmo; os outros têm um colega de cargo.
    alvo := case e.alvo when 'leader' then 1 when 'vice' then 3 when 'captain' then 5 else 7 end;
    comando := case e.acao when 'kick' then format('select public.clan_kick_at(teste.id(%s), teste.m(%s))', quem, alvo)
      else format('select public.clan_role_at(teste.id(%s), teste.m(%s), %L)', quem, alvo, e.acao = 'up') end;
    if e.vira = 'forbidden' then
      perform teste.recusa(comando, 'forbidden');
      assert teste.cargo(alvo) = e.alvo, 'mudou mesmo recusado';
    else
      execute comando;
      assert coalesce(teste.cargo(alvo), 'fora') = e.vira,
        format('%s: %s em %s deu %s', e.acao, e.quem, e.alvo, teste.cargo(alvo));
      assert (select count(*) from public.clan_members where role = 'leader') = 1, 'um Mestre só';
      if e.vira = 'leader' then assert teste.cargo(1) = 'vice', 'trocam de lugar'; end if;
      if e.vira = 'fora' then assert (select wait_until > clock_timestamp() from public.clan_people where user_id = teste.id(alvo)), 'expulso espera'; end if;
    end if;
  end loop;
end $$;
do $$ declare cla uuid; p uuid; q text; n int; ok boolean; r jsonb; begin
  -- Editar, responder, desfazer.
  for n in 1..4 loop
    perform teste.limpa();
    cla := teste.funda(1, entrada => 'open');
    for i in 2..5 loop perform teste.entra(i, cla); end loop;
    perform teste.poe(2, 'vice'), teste.poe(3, 'captain');
    update public.clans set entry = 'request';
    perform teste.entra(8, cla), teste.entra(9, cla);
    q := format('select public.clan_edit_at(teste.id(%s), ''Novo Nome'', ''x'', teste.brasao(), ''closed'', 100)', n);
    if n <= 2 then execute q; assert (select name = 'Novo Nome' and entry = 'closed' and min_runes = 100 from public.clans), 'editou';
      perform teste.recusa(format('select public.clan_edit_at(teste.id(%s), ''Puta'', '''', teste.brasao(), ''open'', 0)', n), 'name');
      assert jsonb_array_length(public.clan_search_at(teste.id(50), 'novo', false)) = 1, 'busca pelo nome novo';
    else perform teste.recusa(q, 'forbidden'); end if;
    for ok in select unnest(array[true, false]) loop
      select id into p from public.clan_requests where user_id = teste.id(case when ok then 8 else 9 end);
      q := format('select public.clan_answer_at(teste.id(%s), %L, %L, teste.h())', n, p, ok);
      if n <= 3 then execute q; assert (teste.m(case when ok then 8 else 9 end) is not null) = ok, 'respondeu';
      else perform teste.recusa(q, 'forbidden'); end if;
    end loop;
    q := format('select public.clan_disband_at(teste.id(%s), teste.h())', n);
    if n = 1 then
      execute q;
      assert not exists (select from public.clans) and not exists (select from public.clan_members)
        and not exists (select from public.clan_wall), 'desfez tudo';
      perform teste.recusa('select teste.funda(1)', 'wait');
      perform teste.funda(2);
    else perform teste.recusa(q, 'forbidden'); end if;
  end loop;
  -- Capitão: um Caçador a cada 20 minutos, mesmo trocando de clã.
  perform teste.limpa();
  cla := teste.funda(1);
  for i in 2..5 loop perform teste.entra(i, cla); end loop;
  perform teste.poe(2, 'captain');
  perform public.clan_kick_at(teste.id(2), teste.m(3), teste.h());
  perform teste.recusa('select public.clan_kick_at(teste.id(2), teste.m(4), teste.h(''19 minutes 59 seconds''))', 'limit');
  r := public.clan_kick_at(teste.id(2), teste.m(4), teste.h('20 minutes'));
  assert r->'clan'->'wall'->0->>'kind' = 'kicked' and r->'clan'->'wall'->0->>'who' = 'P4'
    and r->'clan'->'wall'->0->'member' = 'null', 'mural da expulsão';
  -- Gente de outro clã não existe para ele.
  perform teste.funda(6, 'Outro');
  perform teste.recusa('select public.clan_kick_at(teste.id(1), teste.m(6))', 'not_found');
  perform teste.recusa('select public.clan_role_at(teste.id(1), teste.m(6), true)', 'not_found');
  perform teste.recusa('select public.clan_role_at(teste.id(1), null, true)', 'not_found');
  perform teste.recusa('select public.clan_role_at(teste.id(1), teste.m(2), null)', '22023');
end $$;

\echo sucessão
do $$ declare cla uuid; r jsonb; begin
  perform teste.limpa();
  cla := teste.funda(1);
  for i in 2..7 loop perform teste.entra(i, cla, teste.h(make_interval(mins => i))); end loop;
  -- 5 é Vice antes de 4, embora tenha chegado depois.
  perform public.clan_role_at(teste.id(1), teste.m(5), true, teste.h('1 hour')),
    public.clan_role_at(teste.id(1), teste.m(5), true, teste.h('2 hours')),
    public.clan_role_at(teste.id(1), teste.m(4), true, teste.h('3 hours')),
    public.clan_role_at(teste.id(1), teste.m(4), true, teste.h('4 hours')),
    public.clan_role_at(teste.id(1), teste.m(6), true, teste.h('5 hours'));
  perform public.clan_leave_at(teste.id(1), teste.h('6 hours'));
  assert teste.cargo(5) = 'leader', 'Vice mais antigo';
  r := public.clan_home_at(teste.id(2), teste.h('6 hours'))->'clan';
  assert r->'wall'->0->>'kind' = 'leader' and r->'wall'->0->>'who' = 'P5' and r->'wall'->1->>'kind' = 'left', 'mural';
  assert r->'members'->0->>'role' = 'leader' and r->'members'->1->>'role' = 'vice' and r->'members'->2->>'role' = 'captain', 'ordem';
  delete from auth.users where id = teste.id(5);
  assert teste.cargo(4) = 'leader', 'conta apagada: outro Vice';
  r := public.clan_home_at(teste.id(2), teste.h('6 hours'))->'clan';
  assert r->>'count' = '5' and r::text !~ '"P5"', 'nada dele fica: ' || (r->'wall')::text;
  assert r->'wall'->1->>'kind' = 'left' and r->'wall'->1->'who' = 'null', 'só que alguém saiu';
  perform public.clan_leave_at(teste.id(4), teste.h('7 hours'));
  assert teste.cargo(6) = 'leader', 'depois o Capitão';
  perform public.clan_leave_at(teste.id(6), teste.h('7 hours'));
  assert teste.cargo(2) = 'leader', 'depois o Caçador mais antigo';
  -- Várias contas de uma vez, e a última leva o clã.
  delete from auth.users where id in (teste.id(2), teste.id(3));
  assert teste.cargo(7) = 'leader', 'sobrou um';
  delete from auth.users where id = teste.id(7);
  assert not exists (select from public.clans), 'clã vazio some';
  insert into auth.users select teste.id(n) from generate_series(2, 7) n on conflict do nothing;
  -- Último a sair.
  perform teste.funda(1, t => teste.h('9 hours'));
  perform public.clan_leave_at(teste.id(1), teste.h('10 hours'));
  assert not exists (select from public.clans), 'vazio some ao sair';

  -- Mestre sumido há 21 dias.
  perform teste.limpa();
  cla := teste.funda(1);
  for i in 2..4 loop perform teste.entra(i, cla); end loop;
  perform teste.poe(2, 'vice'), teste.poe(3, 'captain');
  perform public.clan_home_at(teste.id(3), teste.h('16 days'));
  perform public.clan_home_at(teste.id(4), teste.h('21 days'));
  assert teste.cargo(1) = 'leader', 'ainda não';
  perform public.clan_home_at(teste.id(4), teste.h('21 days 1 second'));
  -- O Vice também sumiu; o Capitão abriu há menos de 7 dias.
  assert teste.cargo(3) = 'leader' and teste.cargo(1) = 'vice' and teste.cargo(4) = 'hunter', 'passou sozinho';
  -- Quem volta antes de alguém notar continua Mestre.
  perform public.clan_home_at(teste.id(3), teste.h('60 days'));
  assert teste.cargo(3) = 'leader', 'voltou a tempo';
end $$;
-- Quem apaga a conta pelo painel não tem permissão nas tabelas do clã.
grant usage on schema auth to quem_apaga;
grant select, delete on auth.users to quem_apaga;
select teste.limpa();
select teste.entra(2, teste.funda(1)) is not null;
set role quem_apaga;
delete from auth.users where id = '00000000-0000-0000-0000-000000000001';
reset role;
do $$ begin
  assert teste.cargo(2) = 'leader', 'apagada por outro papel';
  insert into auth.users values (teste.id(1));
end $$;

\echo Fenda: golpes e tetos
do $$ declare cla uuid; r jsonb; q text; mine jsonb; begin
  perform teste.limpa();
  cla := teste.funda(1); perform teste.entra(2, cla);
  r := public.clan_home_at(teste.id(1), teste.h())->'clan'->'rift';
  assert r->>'hp' = '720' and r->>'damage' = '0' and r->>'reached' = '0'
    and r->'goals' = '[40,70,100]' and r->>'ends_in_s' = (6 * 86400 + 12 * 3600)::text, 'antes: ' || r::text;
  foreach q in array array['null', '''[]''', '''{}''', '''{"pushUp":-1,"sitUp":0,"squat":0}''',
    '''{"pushUp":2001,"sitUp":0,"squat":0}''', '''{"pushUp":1.5,"sitUp":0,"squat":0}''',
    '''{"pushUp":"9","sitUp":0,"squat":0}''', '''{"pushUp":9,"sitUp":0}'''] loop
    perform teste.recusa(format('select public.clan_strike_at(teste.id(1), %s)', q), '22023');
  end loop;
  -- Zero repetição não começa a Fenda.
  perform teste.bate(1, 0, teste.h());
  assert (select rift_week from public.clans) is null and not exists (select from public.clan_blows), 'nada ainda';
  -- Peso de cada exercício, e repetir não soma.
  for i in 1..3 loop
    r := public.clan_strike_at(teste.id(1), '{"pushUp":5,"sitUp":7,"squat":3}', teste.h())->'clan'->'rift';
  end loop;
  assert r->'mine' = '{"blows":41,"today":41,"days":1,"enough":false}' and r->>'damage' = '41', 'pesos: ' || r::text;
  -- Total menor não desfaz; o maior de cada exercício vale.
  r := public.clan_strike_at(teste.id(1), '{"pushUp":0,"sitUp":10,"squat":0}', teste.h())->'clan'->'rift';
  assert r->>'damage' = '47', 'maior total: ' || r::text;
  r := public.clan_strike_at(teste.id(1), '{"pushUp":2000,"sitUp":2000,"squat":2000}', teste.h())->'clan'->'rift';
  assert r->'mine'->>'blows' = '120' and r->>'damage' = '120', 'teto do dia';
  -- Vida fixa mesmo entrando mais gente.
  perform teste.entra(3, cla), teste.entra(4, cla), teste.entra(5, cla);
  assert public.clan_home_at(teste.id(3), teste.h())->'clan'->'rift'->>'hp' = '720', 'vida fixa';
  -- 23:59 e 00:00 de Brasília são dias diferentes.
  perform teste.bate(2, 10, '2027-01-04 23:59:59-03');
  r := teste.bate(2, 10, '2027-01-05 00:00-03')->'clan'->'rift'->'mine';
  assert r = '{"blows":60,"today":30,"days":2,"enough":true}', 'dia novo: ' || r::text;
  -- Só os 4 melhores dias: 30+30+90+120+60 vira 300, e mais um de 120 vira 390.
  perform teste.bate(2, 30, '2027-01-06 12:00-03'), teste.bate(2, 40, '2027-01-07 12:00-03');
  r := teste.bate(2, 20, '2027-01-08 12:00-03')->'clan'->'rift'->'mine';
  assert r = '{"blows":300,"today":60,"days":4,"enough":true}', 'quatro melhores: ' || r::text;
  r := teste.bate(2, 40, '2027-01-09 12:00-03')->'clan'->'rift';
  assert r->'mine'->>'blows' = '390' and r->>'damage' = '510', 'troca o pior dia: ' || r::text;
  r := teste.bate(2, 1, '2027-01-10 23:59:59-03')->'clan'->'rift';
  assert r->'mine'->>'blows' = '390' and r->>'ends_in_s' = '1', 'domingo fraco não muda';
  assert (select x->>'blows' from jsonb_array_elements(public.clan_home_at(teste.id(1), teste.h('1 day'))->'clan'->'members') x
    where x->>'member' = teste.m(2)::text) = '390', 'golpes na lista';
  -- Virada da semana: monstro novo, tudo do zero, vida pela gente de agora.
  q := public.clan_home_at(teste.id(1), '2027-01-10 23:59:59-03')->'clan'->'rift'->>'boss';
  r := public.clan_home_at(teste.id(1), '2027-01-11 00:00-03')->'clan';
  assert (r->'rift'->>'boss')::int = (q::int + 1) % 6 and r->'rift'->>'damage' = '0' and r->'rift'->>'hp' = '1200'
    and r->'members'->0->>'blows' = '0', 'segunda: ' || r::text;
  r := teste.bate(2, 40, '2027-01-11 00:00-03')->'clan'->'rift';
  assert r->>'hp' = '1200' and r->>'damage' = '120' and r->>'reached' = '0' and r->'mine'->>'days' = '1', 'semana nova';
  assert (select count(*) from public.clan_blows where user_id = teste.id(2)) = 1, 'golpes velhos podados';
  -- Uma chamada que esperou na virada não apaga a semana nova.
  r := teste.bate(1, 40, '2027-01-10 23:59:59.9-03')->'clan'->'rift';
  assert r->>'damage' = '240' and r->'mine'->>'today' = '120', 'atrasada: ' || r::text;
  assert (select count(distinct x) from (select public.clan_rift(c, teste.id(1), '2027-02-01 12:00-03'::timestamptz + n * interval '7 days')->>'boss' x
    from public.clans c, generate_series(0, 5) n) y) = 6, 'seis monstros';
end $$;

\echo Fenda: marcos e ouro
do $$ declare a uuid; b uuid; r jsonb; begin
  perform teste.limpa(); a := teste.funda(1);
  perform teste.entra(n, a) from generate_series(2, 4) n;
  -- Vida 960: 40% é 384, 70% é 672.
  perform teste.bate(1, 40, teste.h()), teste.bate(2, 40, teste.h()), teste.bate(3, 19, teste.h()), teste.bate(4, 40, teste.h());
  assert teste.ouro(1) = 50 and teste.ouro(2) = 50 and teste.ouro(4) = 50, 'primeiro marco';
  assert teste.ouro(3) = 0, '57 golpes ainda não';
  r := teste.bate(3, 20, teste.h());
  assert r->>'gold' = '50' and r->'clan'->'rift'->>'reached' = '1' and r->'clan'->>'xp' = '1', 'chega a 60 depois e ganha';
  perform teste.bate(3, 20, teste.h()); assert teste.ouro(3) = 50, 'uma vez só';
  assert jsonb_path_query_first(r, '$.clan.wall[*] ? (@.kind == "goal").value') = '40', 'mural do marco';
  -- 2 sai: os golpes ficam, o ouro também, e os marcos seguintes ainda são dele.
  perform public.clan_leave_at(teste.id(2), teste.h('1 hour'));
  perform teste.bate(n, 40, teste.h('1 day')) from unnest('{1,3,4}'::int[]) n;
  assert (select rift_damage from public.clans where id = a) = 780 and teste.ouro(1) = 125, 'segundo marco';
  assert teste.ouro(2) = 125, 'quem saiu depois de ajudar';
  -- No clã novo, no mesmo dia, só vale o que passar do já dado.
  b := teste.funda(5, 'Outro');
  perform teste.entra(2, b, teste.h('3 hours')), teste.entra(6, b);
  r := teste.bate(2, 40, teste.h('3 hours'));
  assert r->'clan'->'rift'->'mine' = '{"blows":0,"today":120,"days":1,"enough":false}', 'não bate duas vezes: ' || r::text;
  for d in 1..3 loop
    perform teste.bate(n, 40, teste.h(make_interval(days => d))) from unnest('{2,5,6}'::int[]) n;
  end loop;
  -- Vida 720, 1080 de dano: os três marcos. 2 já tinha dois na semana.
  assert teste.ouro(5) = 250 and teste.ouro(2) = 250, 'marco repetido em outro clã: ' || teste.ouro(2);
  -- Três dias no novo mais um no antigo: o quinto dia não soma.
  r := teste.bate(2, 40, teste.h('4 days'))->'clan'->'rift'->'mine';
  assert r->>'blows' = '360' and r->>'days' = '4', 'quatro dias por pessoa: ' || r::text;
  assert (select rift_damage from public.clans where id = b) = 1080
    and public.clan_home_at(teste.id(5), teste.h('4 days'))->'clan'->'rift'->>'damage' = '720', 'mostra até a vida';
  assert (select xp from public.clans where id = b) = 6 and
    public.clan_home_at(teste.id(5), teste.h())->'clan'->>'level' = '2', 'nível 2';
  -- Clã desfeito e semana nova: o ouro continua, e o teto do dia também.
  perform public.clan_disband_at(teste.id(5), teste.h('4 days'));
  assert public.clan_home_at(teste.id(2), teste.h('4 days'))->>'gold' = '250', 'ouro fica';
  a := teste.funda(6, 'Mais Um', t => teste.h('3 days'));
  assert teste.bate(6, 40, teste.h('3 days'))->'clan'->'rift'->>'damage' = '0', 'teto resiste a desfazer';
  perform teste.entra(2, a, teste.h('8 days'));
  perform teste.bate(2, 40, teste.h('8 days'));
  assert teste.ouro(2) = 250 and (select count(*) from public.clan_prizes where user_id = teste.id(2)) = 0, 'poda sem perder ouro';
  assert (select array_agg(public.clan_level(x) order by x) from unnest('{0,5,6,17,18,269,270,99999}'::int[]) x)
    = '{1,1,2,2,3,9,10,10}', 'níveis';
end $$;

\echo fôlego doado
do $$ declare a uuid; r jsonb; p uuid; q uuid; begin
  perform teste.limpa(); a := teste.funda(1);
  perform teste.entra(n, a) from generate_series(2, 9) n;
  perform teste.recusa(format('select public.clan_ask_at(teste.id(1), %s)', n), '22023') from unnest('{0,3,"null"}'::text[]) n;
  r := public.clan_ask_at(teste.id(1), 2, teste.h());
  assert r->'me'->>'ask_wait_s' = '28800' and r->'clan'->'asks'->0->>'mine' = 'true'
    and r->'clan'->'asks'->0->>'ends_in_s' = '28800', 'pediu: ' || r::text;
  select id into p from public.clan_asks;
  perform teste.recusa('select public.clan_ask_at(teste.id(1), 1, teste.h(''7:59:59''))', 'limit');
  perform teste.recusa(format('select public.clan_give_at(teste.id(1), %L, teste.h())', p), 'forbidden');
  perform teste.recusa(format('select public.clan_give_at(teste.id(2), %L, teste.h())', p), 'breath_full');
  insert into public.ranked_breath values (teste.id(1), teste.h('75 minutes')), (teste.id(3), teste.h('75 minutes'))
    on conflict (user_id) do update set full_at = excluded.full_at;
  perform teste.recusa(format('select public.clan_give_at(teste.id(3), %L, teste.h())', p), 'no_breath');
  r := public.clan_give_at(teste.id(2), p, teste.h());
  assert r->>'gold' = '10' and r->'me'->>'gifts_left' = '2' and r->'clan'->'asks'->0->>'got' = '1'
    and r->'clan'->'asks'->0->>'given' = 'true' and r->'clan'->'wall'->0->>'kind' = 'gift', 'doou: ' || r::text;
  assert public.ranked_breath_state(teste.id(1), teste.h()) = '{"left":1,"full_in":3600}'
    and public.ranked_breath_state(teste.id(2), teste.h()) = '{"left":4,"full_in":900}', 'fôlego passou';
  perform teste.recusa(format('select public.clan_give_at(teste.id(2), %L, teste.h())', p), 'already');
  perform public.clan_give_at(teste.id(4), p, teste.h());
  perform teste.recusa(format('select public.clan_give_at(teste.id(5), %L, teste.h())', p), 'breath_full');
  -- Três por dia; meia-noite de Brasília zera.
  for n in 5..8 loop
    perform public.clan_ask_at(teste.id(n), 1, teste.h());
    insert into public.ranked_breath values (teste.id(n), teste.h('75 minutes'));
    select x.id into q from public.clan_asks x where member_id = teste.m(n);
    if n < 7 then perform public.clan_give_at(teste.id(2), q, teste.h());
    elsif n = 7 then perform teste.recusa(format('select public.clan_give_at(teste.id(2), %L, teste.h())', q), 'limit'); end if;
  end loop;
  perform public.clan_ask_at(teste.id(9), 1, '2027-01-04 23:00-03');
  insert into public.ranked_breath values (teste.id(9), '2027-01-05 01:15-03');
  select x.id into q from public.clan_asks x where member_id = teste.m(9);
  perform teste.recusa(format('select public.clan_give_at(teste.id(2), %L, ''2027-01-04 23:59:59-03'')', q), 'limit');
  r := public.clan_give_at(teste.id(2), q, '2027-01-05 00:00-03');
  assert r->>'gold' = '40' and r->'me'->>'gifts_left' = '2', 'dia novo: ' || r::text;
  -- Some em 8 horas, ou quando quem pediu sai; outro clã não alcança.
  perform teste.funda(20, 'Outro');
  select x.id into q from public.clan_asks x where member_id = teste.m(9);
  perform teste.recusa(format('select public.clan_give_at(teste.id(20), %L, ''2027-01-05 00:00-03'')', q), 'not_found');
  perform teste.recusa(format('select public.clan_give_at(teste.id(3), %L, ''2027-01-05 07:00-03'')', q), 'not_found');
  perform public.clan_leave_at(teste.id(9), '2027-01-05 00:10-03');
  assert not exists (select from public.clan_asks where id = q), 'saiu e levou o pedido';
  assert public.clan_home_at(teste.id(1), '2027-01-05 07:00-03')->'clan'->'asks' = '[]'
    and not exists (select from public.clan_asks) and not exists (select from public.clan_gifts), 'vencidos somem';
  assert public.clan_ask_at(teste.id(1), 1, teste.h('8 hours'))->'clan'->'asks'->0->>'want' = '1', 'pede de novo';
  -- Trocar de clã não zera a espera do pedido.
  perform public.clan_leave_at(teste.id(1), teste.h('8 hours'));
  perform teste.entra(1, (select id from public.clans where name = 'Outro'), teste.h('9 hours'));
  perform teste.recusa('select public.clan_ask_at(teste.id(1), 1, teste.h(''10 hours''))', 'limit');
end $$;

\echo doar o último fôlego sai da fila de duelos
do $$ declare a uuid; p uuid; begin
  perform teste.limpa(); a := teste.funda(1, t => now());
  perform teste.entra(2, a, now());
  insert into public.ranked_breath values (teste.id(1), now() + interval '44 minutes'), (teste.id(2), now() + interval '75 minutes');
  perform public.clan_ask_at(teste.id(2), 2);
  select id into p from public.clan_asks;
  perform teste.sou(1);
  perform public.duel_find('squat', '{}');
  perform public.clan_give(p);
  assert exists (select from public.duel_queue where user_id = teste.id(1)), 'ainda tem fôlego: não perde a vez';
  delete from public.clan_gifts;
  perform public.clan_give(p);
  assert not exists (select from public.duel_queue where user_id = teste.id(1)), 'saiu da fila';
  -- É este aviso que o app mostra a quem procurava.
  perform teste.recusa('select public.duel_find(''squat'', ''{}'')', 'PA001');
  perform teste.sou(3);
  assert public.duel_find('squat', '{}')->'duel' = 'null', 'ninguém duela sem fôlego';
  perform public.duel_leave();
end $$;

\echo mural, aparência e denúncia
do $$ declare a uuid; r jsonb; antes text; n int; begin
  perform teste.limpa(); a := teste.funda(1); perform teste.entra(2, a);
  perform teste.recusa(format('select public.clan_say_at(teste.id(1), %s)', x), '22023') from unnest('{-1,12,"null"}'::text[]) x;
  perform public.clan_say_at(teste.id(1), 0, teste.h());
  perform teste.recusa('select public.clan_say_at(teste.id(1), 1, teste.h(''4.9 seconds''))', 'limit');
  for i in 1..70 loop r := public.clan_say_at(teste.id(1), i % 12, teste.h(make_interval(secs => 5 * i))); end loop;
  assert jsonb_array_length(r->'clan'->'wall') = 60 and (select count(*) from public.clan_wall) = 60, 'últimas 60';
  assert r->'clan'->'wall'->0->>'value' = (70 % 12)::text and r->'clan'->'wall'->0->>'member' = teste.m(1)::text, 'novas primeiro';
  -- Aparência: só o que o cartão permite.
  r := public.clan_card_at(teste.id(1), '{"name":"Novo","user_id":"x","avatar":{"a":1}}');
  assert r->'clan'->'members'->0->'card' = '{"name":"Novo","avatar":{"a":1},"class":""}', 'cartão';
  perform teste.recusa('select public.clan_card_at(teste.id(1), ''3'')', '22023');
  assert public.clan_card_at(teste.id(30), '{}')->'clan' = 'null', 'sem clã não é erro';
  -- Denúncias.
  perform teste.recusa(format('select public.clan_report_at(teste.id(1), %L, null, %L)', a, x), '22023') from unnest('{feio,null}'::text[]) x;
  perform teste.recusa('select public.clan_report_at(teste.id(1), null, null, ''name'')', '22023');
  perform teste.recusa(format('select public.clan_report_at(teste.id(1), %L, teste.m(1), ''name'')', a), 'forbidden');
  perform teste.recusa(format('select public.clan_report_at(teste.id(1), %L, gen_random_uuid(), ''name'')', a), 'not_found');
  perform public.clan_report_at(teste.id(3), a, teste.m(2), 'cheating', teste.h());
  perform teste.recusa(format('select public.clan_report_at(teste.id(3), %L, teste.m(2), ''cheating'', teste.h())', a), 'already');
  perform public.clan_report_at(teste.id(3), a, x, y, teste.h())
    from unnest(array[teste.m(1), teste.m(2), null]) x, unnest('{name,description,behavior}'::text[]) y;
  perform teste.recusa(format('select public.clan_report_at(teste.id(3), %L, null, ''cheating'', teste.h())', a), 'limit');
  perform public.clan_report_at(teste.id(3), a, null, 'cheating', teste.h('1 day'));
  delete from auth.users where id = teste.id(2);
  assert (select count(*) from public.clan_reports) = 8, 'conta apagada leva o que falava dela';
  delete from auth.users where id = teste.id(3);
  assert (select count(*) from public.clan_reports where reporter is null) = 8, 'denúncia de quem saiu fica';
  perform public.clan_report_at(teste.id(4), a, null, 'name', teste.h('200 days'));
  assert (select count(*) from public.clan_reports) = 1, 'antigas somem';
  insert into auth.users values (teste.id(2)), (teste.id(3));
end $$;

\echo conta apagada no meio da semana
do $$ declare a uuid; t text; sobrou int; begin
  perform teste.limpa(); a := teste.funda(1); perform teste.entra(2, a), teste.entra(3, a);
  perform teste.bate(n, 40, teste.h()) from generate_series(1, 3) n;
  assert teste.ouro(2) = 50, 'marco de 40%';
  perform teste.sou(1);
  perform public.delete_account();
  assert teste.ouro(2) = 50 and (select rift_damage from public.clans) = 360 and (select members from public.clans) = 2
    and (select count(*) from public.clan_members where role = 'leader') = 1, 'os outros não perdem nada';
  for t in select relname from pg_class where relnamespace = 'public'::regnamespace and relkind = 'r' and relname like 'clan%' loop
    execute format('select count(*) from public.%I x where x::text like ''%%000000000001%%''', t) into sobrou;
    assert sobrou = 0, 'ficou dado em ' || t;
  end loop;
end $$;
\echo OK
