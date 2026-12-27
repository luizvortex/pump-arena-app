-- Roda em um Postgres vazio, com um "auth" de mentira:
--   createdb temporadas && psql -v ON_ERROR_STOP=1 -d temporadas -f supabase/tests/temporadas_test.sql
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
\ir ../migrations/20261230120000_temporadas.sql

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


create function teste.h(d interval default '0') returns timestamptz language sql immutable as $$
  select '2027-01-10 12:00-03'::timestamptz + d $$;
-- Um duelo que já passou, fechado em [quando].
create function teste.passou(x text, y text, rx int, ry int, quando timestamptz,
  estranho boolean default false) returns void language plpgsql as $$
declare d public.duels; begin
  delete from public.ranked_breath;
  insert into public.duels (exercise, player_a, player_b, card_a, card_b, rating_a, rating_b,
    starts_at, seen_a, seen_b, reps_a, reps_b, final_a, final_b, odd_a)
  values ('squat', teste.id(x), teste.id(y), jsonb_build_object('name', 'P' || x),
    jsonb_build_object('name', 'P' || y), 1000, 1000, quando, quando, quando, rx, ry, rx, ry, estranho)
  returning * into d;
  perform public.duel_settle(d, quando + interval '61 seconds');
end $$;
create function teste.vejo(x text, d interval default '0') returns jsonb language sql as $$
  select public.season_state(teste.id(x), 'squat', teste.h(d)) $$;
insert into auth.users select teste.id(n) from unnest('{1,2,3,4,5,6,7,8}'::text[]) n;

\echo permissões
do $$ declare abertas text[]; begin
  select array_agg(proname::text) into abertas from pg_proc
  where pronamespace = 'public'::regnamespace and (proname like 'season%' or proname = 'duel_allowed')
    and has_function_privilege('authenticated', oid, 'execute');
  assert abertas = '{season}', abertas::text;
  assert not has_function_privilege('anon', 'public.season(text)', 'execute');
  assert not has_table_privilege('authenticated', 'public.season_scores', 'select');
end $$;

\echo números impossíveis
do $$ declare s timestamptz := teste.h(); begin
  -- Um ritmo de gente passa inteiro, mesmo com o sinal chegando em pares.
  assert public.duel_allowed('pushUp', 20, s + interval '18 s', s, s + interval '20 s') >= 24;
  assert public.duel_allowed('squat', 50, s + interval '58 s', s, s + interval '61 s') >= 55;
  -- Calado e depois tudo de uma vez: só o que cabe desde o último sinal.
  assert public.duel_allowed('squat', 0, s + interval '55 s', s, s + interval '57 s') <= 8;
  -- Sem rede desde o começo, vale o ritmo do duelo inteiro.
  assert public.duel_allowed('squat', 0, s, s, s + interval '60 s') = 77;
  assert public.duel_allowed('pushUp', 0, s, s, s + interval '64 s') = 98;
end $$;
do $$ declare id uuid; r jsonb; begin
  perform teste.sou('1'); perform public.duel_find('squat', '{}');
  perform teste.sou('2'); id := (public.duel_find('squat', '{}')->'duel'->>'id')::uuid;
  perform teste.passa('16 seconds'); -- começou há 10 s
  r := public.duel_report(id, 9);
  assert (r->>'mine')::int = 9, r::text;
  r := public.duel_report(id, 999);
  assert (r->>'mine')::int between 9 and 14, r::text;
  assert (select d.odd_b and not d.odd_a from public.duels d), 'não anotou';
end $$;
delete from public.duels;

\echo pontos do mês
do $$ declare r jsonb; begin
  delete from public.season_scores; delete from public.seasons;
  -- Antes de janeiro de 2027 nada conta.
  perform teste.passou('1', '2', 30, 20, '2026-12-28 12:00-03');
  assert not exists (select from public.seasons);
  r := public.season_state(teste.id('1'), 'squat', '2026-12-30 12:00-03');
  assert (r->>'number')::int = 1 and (r->>'starts_in_s')::int = 36 * 3600 and r->>'place' is null, r::text;

  perform teste.passou('1', '2', 30, 20, teste.h());
  r := teste.vejo('1');
  assert (r->>'points')::int = 30 and (r->>'place')::int = 1 and (r->>'players')::int = 2, r::text;
  assert (teste.vejo('2')->>'points')::int = 0;
  -- Três por dia contra a mesma pessoa.
  for i in 1..4 loop perform teste.passou('2', '1', 5, 30, teste.h(make_interval(mins => i * 5))); end loop;
  assert (teste.vejo('1')->>'points')::int = 90;
  assert (teste.vejo('1')->>'today')::int = 3;
  -- Cinco por dia no total.
  for i in 3..8 loop perform teste.passou('1', i::text, 30, 20, teste.h(make_interval(hours => 1, mins => i * 5))); end loop;
  assert (teste.vejo('1')->>'points')::int = 150 and (teste.vejo('1')->>'duels')::int = 5;
  assert (teste.vejo('8')->>'duels')::int = 1;
  -- Dois parados não valem; no dia seguinte volta a valer.
  perform teste.passou('1', '2', 1, 0, teste.h('1 day'));
  assert (teste.vejo('1', '1 day')->>'today')::int = 0;
  perform teste.passou('1', '2', 20, 21, teste.h('1 day 1 hour'));
  r := teste.vejo('1', '1 day 1 hour');
  assert (r->>'points')::int = 130 and (r->>'today')::int = 1, r::text;
  assert not r::text like '%0000-0000%', 'user_id escapou';
  -- Nome feio não aparece.
  perform public.season_add('2027-01-01', 'squat', teste.id('3'), '{"name":"porra"}', 0, false, false, '2027-01-12', teste.h('2 days'));
  assert not teste.vejo('1')::text like '%porra%';
end $$;

\echo fim do mês
do $$ declare r jsonb; begin
  -- 1 chega a 10 duelos; 2 também; 4 é retirado da classificação.
  update public.season_scores set duels = 10 where user_id = teste.id('1');
  update public.season_scores set duels = 12, points = 100 where user_id = teste.id('2');
  update public.season_scores set duels = 20, points = 900 where user_id = teste.id('4');
  for i in 1..3 loop perform teste.passou('4', '5', 10, 11, teste.h(make_interval(days => 2 + i)), true); end loop;
  r := teste.vejo('4');
  assert (r->>'out')::boolean and r->>'place' is null, r::text;
  -- Até a folga da meia-noite não fecha.
  perform public.season_close('2027-02-01 00:02-03');
  assert not (select closed from public.seasons);
  r := public.season_state(teste.id('1'), 'squat', '2027-02-01 00:04-03');
  assert (select closed from public.seasons);
  assert (r->>'number')::int = 2 and (r->>'points')::int = 0 and (r->'last'->>'place')::int = 1
    and (r->'last'->>'gold')::int = 500 and (r->>'gold')::int = 500, r::text;
  assert public.season_gold(teste.id('2')) = 300 and public.season_gold(teste.id('4')) = 0;
  assert public.season_gold(teste.id('8')) = 0, 'prêmio com menos de 10 duelos';
  -- De novo não paga de novo, e o duelo atrasado não mexe em nada.
  perform public.season_close('2027-02-03 00:04-03');
  perform teste.passou('8', '7', 30, 20, teste.h('20 days'));
  assert public.season_gold(teste.id('1')) = 500;
  assert (select points from public.season_scores where user_id = teste.id('7')) = 0;
  perform teste.sou('1');
  assert (public.duel_record()->>'season_gold')::int = 500;
  assert public.season('squat') ? 'top';
  -- Um mês depois, a passada já não é mais aquela.
  assert public.season_state(teste.id('1'), 'squat', '2027-03-05 12:00-03')->>'last' is null;
  delete from auth.users where id = teste.id('1');
  assert not exists (select from public.season_scores where user_id = teste.id('1'));
end $$;
\echo temporadas OK
