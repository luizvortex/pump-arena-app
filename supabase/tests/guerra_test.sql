-- Roda em um Postgres vazio, depois das outras partes do clã:
--   createdb guerra && psql -v ON_ERROR_STOP=1 -d guerra -f supabase/tests/guerra_test.sql
do $$ begin
  if to_regrole('anon') is null then create role anon; end if;
  if to_regrole('authenticated') is null then create role authenticated; end if;
end $$;
create schema auth;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable
  as $$ select nullif(current_setting('teste.uid', true), '')::uuid $$;
grant usage on schema auth, public to anon, authenticated;
alter default privileges in schema public grant all on tables to anon, authenticated;
alter default privileges in schema public grant execute on functions to anon, authenticated;
\ir ../migrations/20261224120000_conta.sql
\ir ../migrations/20261224150000_duelos.sql
\ir ../migrations/20261224210000_ranqueada.sql
\ir ../migrations/20261224230000_ranqueada_modos.sql
\ir ../migrations/20261225120000_cla.sql
\ir ../migrations/20261225130000_correcoes.sql
\ir ../migrations/20261228120000_guerra.sql

create schema teste;
create function teste.id(n int) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid $$;
create function teste.cartao(n int) returns jsonb language sql immutable as $$
  select jsonb_build_object('name', 'P' || n, 'class', 'warrior', 'avatar', '{}'::jsonb) $$;
-- Sábado, 9 de janeiro de 2027, 12:00 em Brasília: a guerra atravessa a semana.
create function teste.h(d interval default '0') returns timestamptz language sql immutable as $$
  select '2027-01-09 12:00-03'::timestamptz + d $$;
create function teste.recusa(comando text, codigo text) returns void language plpgsql as $$
declare texto text; begin
  begin execute comando;
  exception when others then get stacked diagnostics texto = message_text;
  end;
  assert texto is not distinct from codigo, format('%s: esperava %s, veio %s', comando, codigo, texto);
end $$;
-- Clã com as pessoas de [de] a [ate]; a primeira é o Mestre.
create function teste.cla(de int, ate int, nome text) returns uuid language plpgsql as $$
declare c uuid; begin
  insert into auth.users select teste.id(n) from generate_series(de, ate) n;
  c := (public.clan_create_at(teste.id(de), nome, '',
    '{"shape":1,"field":2,"symbol":3,"frame":4,"colorA":5,"colorB":6,"colorC":7}',
    'open', 0, teste.cartao(de), teste.h())->'clan'->>'id')::uuid;
  for n in de + 1..ate loop
    perform public.clan_join_at(teste.id(n), c, teste.cartao(n), teste.h());
  end loop;
  return c;
end $$;
create function teste.bate(n int, flexoes int, d interval) returns jsonb language sql as $$
  select public.clan_strike_at(teste.id(n), jsonb_build_object('pushUp', flexoes, 'sitUp', 0, 'squat', 0), teste.h(d)) $$;
create function teste.guerra(n int, d interval default '0') returns jsonb language sql as $$
  select public.clan_war_at(teste.id(n), teste.h(d)) $$;
create function teste.ouro(n int) returns int language sql as $$
  select gold from public.clan_people where user_id = teste.id(n) $$;

-- Só as três funções ficam abertas, e só para quem tem conta.
do $$ declare livres text[]; begin
  select array_agg(proname::text order by proname) into livres from pg_proc
  where pronamespace = 'public'::regnamespace and proname like 'clan\_war%'
    and has_function_privilege('authenticated', oid, 'execute');
  assert livres = '{clan_war,clan_war_cancel,clan_war_find}', livres::text;
  assert not exists (select from pg_proc where pronamespace = 'public'::regnamespace
    and proname like 'clan\_war%' and (has_function_privilege('anon', oid, 'execute')
      or proconfig is distinct from '{"search_path=\"\""}')), 'aberta ou sem search_path';
  assert not exists (select from pg_class where relnamespace = 'public'::regnamespace
    and relkind = 'r' and relname like 'clan\_war%' and (not relrowsecurity
      or has_table_privilege('authenticated', oid, 'select'))), 'tabela aberta';
end $$;

do $$ declare a uuid; b uuid; c uuid; r jsonb; antes int; begin
  a := teste.cla(1, 4, 'Lobos');
  b := teste.cla(11, 13, 'Corvos');
  c := teste.cla(21, 22, 'Dupla');

  -- Quem pode procurar.
  perform teste.recusa('select public.clan_war_find_at(teste.id(2), teste.h())', 'forbidden');
  perform teste.recusa('select public.clan_war_find_at(teste.id(21), teste.h())', 'few');
  perform teste.recusa('select public.clan_war_find_at(teste.id(99), teste.h())', 'no_clan');

  -- Treino de antes da guerra não conta nela.
  perform teste.bate(1, 10, '0');
  r := public.clan_war_find_at(teste.id(1), teste.h());
  assert (r->>'searching')::boolean and r->'war' = 'null', r::text;
  assert (teste.guerra(2)->>'searching')::boolean;
  r := public.clan_war_cancel_at(teste.id(1), teste.h());
  assert not (r->>'searching')::boolean;
  -- Uma procura esquecida não puxa ninguém.
  perform public.clan_war_find_at(teste.id(1), teste.h('-3 days'));
  r := public.clan_war_find_at(teste.id(11), teste.h());
  assert (r->>'searching')::boolean, r::text;
  r := public.clan_war_find_at(teste.id(1), teste.h());
  assert not (r->>'searching')::boolean and (r->'war'->>'size')::int = 3, r::text;
  assert r->'war'->'rival'->>'name' = 'Corvos' and r->'war'->>'result' is null;
  -- Meia-noite do terceiro dia: 2 dias e 12 horas.
  assert (r->'war'->>'ends_in_s')::int = 60 * 3600, r->'war'->>'ends_in_s';
  assert (select count(*) from public.clan_war_queue) = 0;
  assert (select count(*) from public.clan_wall where kind = 'war') = 2;
  perform teste.recusa('select public.clan_war_find_at(teste.id(11), teste.h())', 'already');

  -- Entrar no meio não vale.
  insert into auth.users values (teste.id(5));
  perform public.clan_join_at(teste.id(5), a, teste.cartao(5), teste.h());
  perform teste.bate(5, 40, '1 hour');
  assert not (teste.guerra(5)->'war'->>'in')::boolean;

  -- Sábado: 20 flexões novas (10 já tinham ido) são 60 golpes. O teto é 120.
  perform teste.bate(1, 30, '1 hour');
  perform teste.bate(1, 30, '1 hour');
  r := teste.guerra(1, '1 hour');
  assert (r->'war'->>'blows')::int = 60 and (r->'war'->'mine'->>'points')::int = 60, r::text;
  -- Domingo e segunda, em outra semana da Fenda. Valem os 2 melhores dias.
  perform teste.bate(1, 500, '1 day');
  perform teste.bate(1, 30, '2 days');
  r := teste.guerra(1, '2 days');
  assert (r->'war'->>'blows')::int = 210, r::text;
  -- Só os 3 melhores do clã maior.
  perform teste.bate(2, 10, '1 day');
  perform teste.bate(3, 9, '1 day');
  perform teste.bate(4, 8, '1 day');
  r := teste.guerra(4, '2 days');
  assert (r->'war'->'mine'->>'points')::int = 210 + 30 + 27, r::text;
  assert jsonb_array_length(r->'war'->'mine'->'people') = 4;
  assert (r->'war'->'mine'->'people'->3->>'me')::boolean;
  assert not r::text like '%0000-0000%', 'user_id escapou';

  -- O rival faz menos; um deles passa de 60 e outro não.
  perform teste.bate(11, 30, '1 day');
  perform teste.bate(12, 5, '1 day');
  -- Antes do fim ninguém recebe.
  antes := teste.ouro(1);
  r := teste.guerra(1, '59 hours');
  assert r->'war'->>'result' is null and teste.ouro(1) = antes;

  -- Acabou: vitória, ouro uma vez só, experiência e mural.
  r := teste.guerra(1, '60 hours');
  assert (r->'war'->>'result')::int = 1 and (r->>'gold')::int = antes + 100, r::text;
  perform teste.guerra(1, '61 hours');
  assert teste.ouro(1) = antes + 100;
  assert (select count(*) from public.clan_wall where clan_id = a and kind = 'warWon') = 1;
  -- Quem deu menos de 60 não recebe.
  antes := teste.ouro(2);
  perform teste.guerra(2, '61 hours');
  assert teste.ouro(2) = antes;
  -- Golpe depois do fim não muda o placar.
  perform teste.bate(12, 40, '61 hours');
  -- Quem saiu do clã ainda recebe o que ganhou.
  antes := teste.ouro(11);
  perform public.clan_leave_at(teste.id(11), teste.h('61 hours'));
  r := teste.guerra(11, '61 hours');
  assert r->'war' = 'null' and teste.ouro(11) = antes + 30, r::text;
  r := teste.guerra(12, '61 hours');
  assert (r->'war'->>'result')::int = -1 and (r->'war'->'mine'->>'points')::int = 105, r::text;
  assert (select count(*) from public.clan_wall where clan_id = b and kind = 'warLost') = 1;
  -- O resultado some depois de 3 dias.
  assert teste.guerra(1, '4 days')->'war' <> 'null';
  assert teste.guerra(1, '6 days')->'war' = 'null';
end $$;

-- Empate, clã desfeito e conta apagada no meio.
do $$ declare a uuid; b uuid; r jsonb; antes int; begin
  a := teste.cla(31, 33, 'Raiz');
  b := teste.cla(41, 43, 'Coroa');
  perform public.clan_war_find_at(teste.id(31), teste.h());
  perform public.clan_war_find_at(teste.id(41), teste.h());
  perform teste.bate(31, 20, '1 day');
  perform teste.bate(41, 20, '1 day');
  antes := teste.ouro(31);
  r := teste.guerra(31, '3 days');
  assert (r->'war'->>'result')::int = 0 and teste.ouro(31) = antes + 60, r::text;

  perform public.clan_war_find_at(teste.id(31), teste.h('3 days'));
  perform public.clan_war_find_at(teste.id(41), teste.h('3 days'));
  perform teste.bate(41, 25, '3 days');
  perform teste.bate(42, 25, '3 days');
  delete from auth.users where id = teste.id(42);
  r := teste.guerra(31, '3 days');
  assert (r->'war'->'rival'->>'points')::int = 150, r::text;
  assert jsonb_array_length(r->'war'->'rival'->'people') = 1, r::text;
  perform public.clan_disband_at(teste.id(41), teste.h('3 days'));
  r := teste.guerra(31, '3 days');
  assert r->'war'->'rival'->>'name' = 'Coroa' and (r->'war'->'rival'->>'points')::int = 150, r::text;
  antes := teste.ouro(41);
  r := teste.guerra(31, '7 days');
  assert (r->'war'->>'result')::int = -1, r::text;
  perform teste.guerra(41, '7 days');
  assert teste.ouro(41) = antes + 100;
end $$;

-- Rival mais parecido primeiro, e limpeza das antigas.
do $$ declare r jsonb; begin
  perform teste.cla(51, 60, 'Dez');
  perform teste.cla(61, 64, 'Quatro');
  perform teste.cla(71, 73, 'Tres');
  perform public.clan_war_find_at(teste.id(51), teste.h('90 days'));
  -- Um só na fila: casa com ele mesmo sendo bem maior.
  r := public.clan_war_find_at(teste.id(71), teste.h('90 days'));
  assert r->'war'->'rival'->>'name' = 'Dez' and (r->'war'->>'size')::int = 3, r::text;
  assert (select count(*) from public.clan_wars where first_day < '2027-02-01') = 0, 'antigas ficaram';
end $$;
\echo guerra OK
