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
  insert into public.ranked values (teste.id(quem), agora, melhor)
  on conflict (user_id) do update set runes = agora, best = melhor $$;
create function teste.descansa() returns void language sql security definer
  as $$ delete from public.ranked_days $$;
-- x contra y, com os totais de cada um. Devolve a resposta final de x.
create function teste.duela(x text, y text, rx int, ry int) returns jsonb
language plpgsql as $$
declare id uuid; begin
  perform teste.sou(x); perform public.duel_find('squat', '{}');
  perform teste.sou(y);
  id := (public.duel_find('squat', '{}')->'duel'->>'id')::uuid;
  assert id is not null, 'não combinou';
  perform teste.passa('66 seconds');
  perform public.duel_finish(id, ry);
  perform teste.sou(x);
  perform public.duel_finish(id, rx);
  return public.duel_finish(id, rx); -- repetida, devolve o mesmo
end $$;
create function teste.estado() returns jsonb language sql as $$
  select public.duel_record()->'ranked' $$;

insert into auth.users select teste.id(n) from unnest('{a,b,c,d}'::text[]) n;

\echo permissões
set role authenticated;
select teste.sou('a');
do $$ declare f text; begin
  foreach f in array array['ranked', 'ranked_days'] loop
    begin execute 'select 1 from public.' || f; assert false, 'leu ' || f;
    exception when insufficient_privilege then null; end;
    begin execute 'delete from public.' || f; assert false, 'mexeu em ' || f;
    exception when insufficient_privilege then null; end;
  end loop;
  foreach f in array array['ranked_state(auth.uid())', 'ranked_check(auth.uid())',
    'ranked_add(auth.uid(), 2000)'] loop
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
    '{"runes":0,"best":0,"today":0,"days":0,"left":5,"gold":0}', 'começo';
  r := teste.duela('a', 'b', 20, 10);
  assert r->>'runes' = '30' and r->'stage' = 'null', 'vitória: ' || r::text;
  assert r->'ranked' =
    '{"runes":30,"best":30,"today":1,"days":1,"left":4,"gold":0}', 'depois';
  perform teste.sou('b');
  assert teste.estado()->>'runes' = '0', 'derrota não passa de zero';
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

\echo cota
do $$ begin
  -- Já foram cinco duelos hoje.
  perform teste.sou('a');
  assert teste.estado()->>'left' = '0', 'cota do dia';
  begin perform public.duel_find('squat', '{}'); assert false, 'passou da cota';
  exception when sqlstate 'PA001' then null; end;
  -- Nem com um rival à espera.
  perform teste.sou('c'); perform public.duel_find('squat', '{}');
  perform teste.sou('a');
  begin perform public.duel_find('squat', '{}'); assert false, 'combinou sem cota';
  exception when sqlstate 'PA001' then null; end;
  perform teste.sou('c');
  assert teste.estado()->>'today' = '0', 'esperar não gasta';
  perform public.duel_leave();
end $$;
do $$ declare id text; r jsonb; begin
  perform teste.descansa();
  perform teste.sou('c'); perform public.duel_find('squat', '{}');
  perform teste.sou('d');
  id := public.duel_find('squat', '{}')->'duel'->>'id';
  assert id is not null, 'combina';
  assert public.duel_find('squat', '{}')->'duel'->>'id' = id, 'resposta perdida';
  assert teste.estado()->>'today' = '1', 'gasta uma vez só';
end $$;
reset role;
-- O último duelo da cota precisa chegar mesmo se a primeira resposta se perder.
update public.ranked_days set duels = 5;
set role authenticated;
do $$ begin
  perform teste.sou('c');
  assert public.duel_find('squat', '{}')->'duel' <> 'null', 'último duelo';
end $$;
reset role;
-- A semana vai de segunda a domingo, no horário de Brasília.
delete from public.ranked_days;
insert into public.ranked_days
  select teste.id('c'), '2027-01-04'::date + n, 1 from generate_series(0, 4) n;
do $$ declare c uuid := teste.id('c'); begin
  assert public.ranked_state(c, '2027-01-08 12:00-03')->>'left' = '4', 'quinto dia';
  assert public.ranked_state(c, '2027-01-08 23:59-03')->>'left' = '4', 'fim do dia';
  assert public.ranked_state(c, '2027-01-09 00:00-03')->>'left' = '0', 'sexto dia';
  assert public.ranked_state(c, '2027-01-10 23:59-03')->>'left' = '0', 'domingo';
  assert public.ranked_state(c, '2027-01-11 00:00-03')->>'left' = '5', 'segunda';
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
