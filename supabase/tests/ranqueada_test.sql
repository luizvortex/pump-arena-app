-- Roda em um Postgres vazio, com um "auth" de mentira:
--   createdb ranqueada && psql -v ON_ERROR_STOP=1 -d ranqueada -f supabase/tests/ranqueada_test.sql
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
\ir ../migrations/20261225130000_correcoes.sql

create schema teste;
grant usage on schema teste to authenticated;
create function teste.id(quem text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000000' || quem)::uuid $$;
create function teste.sou(quem text) returns void language sql as $$
  select set_config('teste.uid', teste.id(quem)::text, false) $$;
create function teste.passa(tempo interval) returns void
language plpgsql security definer as $$ begin
  update public.duels set starts_at = starts_at - tempo, seen_a = seen_a - tempo,
    seen_b = seen_b - tempo where settled_at is null;
end $$;
create function teste.runas(quem text, agora int, melhor int) returns void
language sql security definer as $$
  insert into public.ranked (user_id, exercise, runes, best)
  values (teste.id(quem), 'squat', agora, melhor)
  on conflict (user_id, exercise) do update set runes = agora, best = melhor $$;
create function teste.descansa() returns void language sql security definer
  as $$ delete from public.ranked_breath $$;
-- x contra y, com os totais de cada um. Devolve a resposta final de x.
create function teste.duela(
  x text, y text, rx int, ry int, modo text default 'squat') returns jsonb
language plpgsql as $$
declare id uuid; begin
  perform teste.sou(x); perform public.duel_find(modo, '{}');
  perform teste.sou(y);
  id := (public.duel_find(modo, '{}')->'duel'->>'id')::uuid;
  assert id is not null, 'não combinou';
  perform teste.passa('66 seconds');
  perform public.duel_finish(id, ry);
  perform teste.sou(x);
  perform public.duel_finish(id, rx);
  return public.duel_finish(id, rx); -- repetida, devolve o mesmo
end $$;
create function teste.estado(modo text default 'squat') returns jsonb language sql as $$
  select public.duel_record()->'modes'->modo $$;
create function teste.folego() returns text language sql as $$
  select public.duel_record()->'breath'->>'left' $$;

insert into auth.users select teste.id(n) from unnest('{a,b,c,d}'::text[]) n;

\echo permissões
set role authenticated;
select teste.sou('a');
do $$ declare f text; begin
  foreach f in array array['ranked', 'ranked_breath'] loop
    begin execute 'select 1 from public.' || f; assert false, 'leu ' || f;
    exception when insufficient_privilege then null; end;
    begin execute 'delete from public.' || f; assert false, 'mexeu em ' || f;
    exception when insufficient_privilege then null; end;
  end loop;
  foreach f in array array['ranked_state(auth.uid(), ''squat'')', 'ranked_breath_state(auth.uid())', 'ranked_check(auth.uid())',
    'ranked_add(auth.uid(), ''squat'', true)'] loop
    begin execute 'select public.' || f; assert false, 'chamou ' || f;
    exception when insufficient_privilege then null; end;
  end loop;
end $$;
set role anon;
do $$ begin
  begin perform public.duel_finish(gen_random_uuid(), 1); assert false, 'anon terminou';
  exception when insufficient_privilege then null; end;
  begin perform public.duel_record(); assert false, 'anon leu';
  exception when insufficient_privilege then null; end;
end $$;
set role authenticated;

\echo runas
do $$ declare r jsonb; begin
  perform teste.sou('a');
  assert teste.estado() =
    '{"runes":0,"best":0,"wins":0,"losses":0,"draws":0,"gold":0}', 'começo';
  r := teste.duela('a', 'b', 20, 10);
  assert r->>'runes' = '30' and r->'stage' = 'null', 'vitória: ' || r::text;
  assert r->'ranked' =
    '{"runes":30,"best":30,"wins":1,"losses":0,"draws":0,"gold":0}', 'depois';
  perform teste.sou('b');
  assert teste.estado()->>'runes' = '0', 'derrota não passa de zero';
  assert teste.estado()->>'losses' = '1', 'conta a derrota';
  -- Segunda vitória cruza a etapa 1: 50 de ouro, uma vez só.
  r := teste.duela('a', 'b', 20, 10);
  assert r->>'stage' = '1' and r->'ranked'->>'gold' = '50', 'etapa 1: ' || r::text;
  -- Empate não muda.
  r := teste.duela('a', 'b', 10, 10);
  assert r->>'runes' = '0' and r->'ranked'->>'runes' = '60', 'empate';
  -- Perde e volta: o prêmio não repete nem some.
  r := teste.duela('a', 'b', 5, 10);
  assert r->>'runes' = '-20' and r->'ranked'->>'runes' = '40', 'derrota';
  perform teste.runas('a', 25, 60);
  r := teste.duela('a', 'b', 20, 10);
  assert r->'stage' = 'null' and r->'ranked'->>'gold' = '50', 'prêmio repetido';
end $$;

\echo modos separados
do $$ declare r jsonb; begin
  perform teste.descansa();
  perform teste.runas('a', 300, 300);
  r := teste.duela('a', 'b', 20, 10, 'pushUp');
  assert r->'ranked'->>'runes' = '30' and r->'ranked'->>'wins' = '1',
    'flexão começa do zero: ' || r::text;
  r := teste.duela('a', 'b', 10, 10, 'sitUp');
  assert r->'ranked'->>'draws' = '1' and r->'ranked'->>'wins' = '0', 'abdominal';
  assert teste.estado('pushUp')->>'runes' = '30'
    and teste.estado('squat')->>'runes' = '300', 'uma torre não mexe na outra';
  -- O fôlego é um só.
  assert teste.folego() = '3', 'fôlego somado';
  assert r->'breath'->>'left' = '3', 'fôlego no fim do duelo';
end $$;

\echo andares e topo
do $$ declare r jsonb; begin
  perform teste.descansa();
  perform teste.runas('a', 610, 650);
  r := teste.duela('a', 'b', 5, 10);
  assert r->>'runes' = '-10' and r->'ranked'->>'runes' = '600', 'caiu de andar';
  r := teste.duela('a', 'b', 5, 10);
  assert r->>'runes' = '0', 'porta aberta fica aberta';
  perform teste.runas('a', 190, 190);
  r := teste.duela('a', 'b', 20, 10);
  assert r->>'stage' = '5' and r->'ranked'->>'gold' = '150', 'andar 2';
  perform teste.runas('a', 1990, 1990);
  r := teste.duela('a', 'b', 20, 10);
  assert r->>'runes' = '10' and r->>'stage' = '50'
    and r->'ranked'->>'gold' = '1500', 'topo: ' || r::text;
  r := teste.duela('a', 'b', 5, 10);
  assert r->'ranked'->>'runes' = '1980', 'desce do topo no andar 10';
end $$;

\echo fôlego
do $$ begin
  -- Já foram cinco duelos hoje.
  perform teste.sou('a');
  assert teste.folego() = '0', 'cinco seguidos';
  begin perform public.duel_find('squat', '{}'); assert false, 'duelou sem fôlego';
  exception when sqlstate 'PA001' then null; end;
  -- Nem com um rival à espera.
  perform teste.sou('c'); perform public.duel_find('squat', '{}');
  perform teste.sou('a');
  begin perform public.duel_find('squat', '{}'); assert false, 'combinou sem fôlego';
  exception when sqlstate 'PA001' then null; end;
  perform teste.sou('c');
  assert teste.folego() = '5', 'esperar não gasta';
  perform public.duel_leave();
end $$;
do $$ declare id text; r jsonb; begin
  perform teste.descansa();
  perform teste.sou('c'); perform public.duel_find('squat', '{}');
  perform teste.sou('d');
  id := public.duel_find('squat', '{}')->'duel'->>'id';
  assert id is not null, 'combina';
  assert public.duel_find('squat', '{}')->'duel'->>'id' = id, 'resposta perdida';
  assert teste.folego() = '4', 'gasta uma vez só';
end $$;
reset role;
-- O último duelo do fôlego precisa chegar mesmo se a primeira resposta se perder.
update public.ranked_breath set full_at = clock_timestamp() + interval '75 minutes';
set role authenticated;
do $$ begin
  perform teste.sou('c');
  assert public.duel_find('squat', '{}')->'duel' <> 'null', 'último duelo';
end $$;
reset role;
-- Volta um a cada 15 minutos, até cinco.
delete from public.ranked_breath;
insert into public.ranked_breath values (teste.id('c'), '2027-01-04 12:00-03'::timestamptz + interval '75 minutes');
do $$ declare c uuid := teste.id('c'); begin
  assert public.ranked_breath_state(c, '2027-01-04 12:00-03') = '{"left":0,"full_in":4500}', 'vazio';
  assert public.ranked_breath_state(c, '2027-01-04 12:14:59-03')->>'left' = '0', 'quase';
  assert public.ranked_breath_state(c, '2027-01-04 12:15-03')->>'left' = '1', '15 minutos';
  assert public.ranked_breath_state(c, '2027-01-04 12:30-03')->>'left' = '2', '30 minutos';
  assert public.ranked_breath_state(c, '2027-01-04 13:15-03') = '{"left":5,"full_in":0}', 'cheio';
  assert public.ranked_breath_state(c, '2027-01-05 12:00-03')->>'left' = '5', 'não passa de cinco';
end $$;

\echo conta apagada
set role authenticated;
do $$ declare id uuid; r jsonb; begin
  perform teste.descansa();
  perform teste.sou('a'); perform public.duel_find('sitUp', '{}');
  perform teste.sou('b');
  id := (public.duel_find('sitUp', '{}')->'duel'->>'id')::uuid;
  perform teste.passa('66 seconds');
  perform teste.sou('a'); perform public.delete_account();
  perform teste.sou('b');
  r := public.duel_finish(id, 9);
  assert r->>'outcome' = 'win' and r->>'runes' = '30', 'vence do mesmo jeito: ' || r::text;
end $$;
reset role;
do $$ begin
  assert not exists (select from public.ranked where user_id = teste.id('a')), 'runas foram junto';
end $$;
\echo OK
