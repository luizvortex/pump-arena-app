-- Roda em um Postgres vazio, com um "auth" de mentira:
--   createdb correcoes && psql -v ON_ERROR_STOP=1 -d correcoes -f supabase/tests/correcoes_test.sql
-- As migrações novas entram por cima de um banco que já tem dados.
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
alter default privileges in schema public grant all on tables to anon, authenticated;
alter default privileges in schema public grant execute on functions to anon, authenticated;
\ir ../migrations/20261224120000_conta.sql
\ir ../migrations/20261224150000_duelos.sql
\ir ../migrations/20261224210000_ranqueada.sql
\ir ../migrations/20261224230000_ranqueada_modos.sql

create schema teste;
grant usage on schema teste to authenticated;
create function teste.id(quem text) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000000' || quem)::uuid $$;
create function teste.sou(quem text) returns void language sql as $$
  select set_config('teste.uid', teste.id(quem)::text, false) $$;
create function teste.passa(tempo interval) returns void language sql security definer as $$
  update public.duels set starts_at = starts_at - tempo, seen_a = seen_a - tempo,
    seen_b = seen_b - tempo where settled_at is null $$;
create function teste.combina(x text, y text) returns uuid language plpgsql as $$ begin
  perform teste.sou(x); perform public.duel_find('squat', '{"name":"X"}');
  perform teste.sou(y);
  return (public.duel_find('squat', '{"name":"Y"}')->'duel'->>'id')::uuid;
end $$;
create function teste.fecha(id uuid, x text, y text) returns void language plpgsql as $$ begin
  perform teste.passa('66 seconds');
  perform teste.sou(x); perform public.duel_finish(id, 9);
  perform teste.sou(y); perform public.duel_finish(id, 5);
end $$;
create table teste.nota (nome text primary key, id uuid);
create function teste.guarda(nome text, id uuid) returns void language sql security definer as $$
  insert into teste.nota values ($1, $2) $$;
create function teste.nota(nome text) returns uuid language sql security definer as $$
  select id from teste.nota x where x.nome = $1 $$;

insert into auth.users select teste.id(n) from unnest('{a,b,c,d,e,f,0,1,2,3}'::text[]) n;

\echo dados de antes das migrações novas
set role authenticated;
do $$ declare id uuid; begin
  perform teste.sou('a'); perform public.save_progress(0, '{"n":1}');
  id := teste.combina('a', 'b'); perform teste.fecha(id, 'a', 'b');
  perform teste.guarda('fechado', id);
  -- Um duelo aberto de duas contas apagadas, e um aberto de verdade.
  perform teste.combina('0', '1'); perform public.delete_account();
  perform teste.sou('0'); perform public.delete_account();
  id := teste.combina('c', 'd'); perform teste.guarda('aberto', id);
  perform teste.sou('e');
  perform public.duel_find('pushUp', jsonb_build_object('name', E'\u200B'));
end $$;
reset role;
do $$ begin assert (select count(*) from public.duels) = 3, 'antes'; end $$;
\ir ../migrations/20261225120000_cla.sql
\ir ../migrations/20261225130000_correcoes.sql

\echo o que já existia
set role authenticated;
do $$ declare r jsonb; begin
  perform teste.sou('a');
  assert (select data->>'n' from public.saves) = '1', 'progresso';
  r := public.duel_record();
  assert r->'modes'->'squat'->>'wins' = '1' and r->'modes'->'squat'->>'runes' = '30', 'torre: ' || r::text;
  assert public.duel_finish(teste.nota('fechado'), 9)->>'outcome' = 'win', 'resultado guardado';
  assert public.clan_home()->'clan' = 'null', 'sem clã';
  -- O duelo que estava aberto continua até o fim.
  perform teste.fecha(teste.nota('aberto'), 'c', 'd');
  assert public.duel_finish(teste.nota('aberto'), 5)->>'outcome' = 'loss', 'aberto terminou';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.duels) = 2, 'o de ninguém saiu';
  assert (select card->>'name' from public.duel_queue where user_id = teste.id('e')) = U&'\200B', 'nome guardado não muda';
  delete from public.duel_queue; delete from public.ranked_breath;
end $$;

\echo permissões
do $$ declare f record; begin
  for f in select p.oid, p.proname, p.proconfig from pg_proc p where pronamespace = 'public'::regnamespace
    and proname in ('ranked_debt', 'duel_prune', 'duel_orphan', 'duel_card') loop
    assert f.proconfig = '{"search_path=\"\""}', 'search_path de ' || f.proname;
    assert not has_function_privilege('anon', f.oid, 'execute')
      and not has_function_privilege('authenticated', f.oid, 'execute'), 'aberta: ' || f.proname;
  end loop;
end $$;

\echo rival que ficou sem fôlego na fila
set role authenticated;
do $$ begin perform teste.sou('a'); perform public.duel_find('squat', '{}'); end $$;
reset role;
-- Gastou o último por fora, sem sair da fila.
insert into public.ranked_breath values (teste.id('a'), clock_timestamp() + interval '61 minutes');
set role authenticated;
do $$ begin
  perform teste.sou('b');
  assert public.duel_find('squat', '{}')->'duel' = 'null', 'combinou com quem não tem fôlego';
  assert public.duel_record()->'breath'->>'left' = '5', 'quem chamou não gastou';
  -- E está na fila: o próximo que chega é o rival.
  perform teste.sou('c');
  perform public.duel_find('squat', '{}');
end $$;
reset role;
do $$ begin
  assert (select full_at < clock_timestamp() + interval '61 minutes' from public.ranked_breath where user_id = teste.id('a')), 'sem dívida';
  assert exists (select from public.duels where settled_at is null and player_a = teste.id('b') and player_b = teste.id('c'))
    or exists (select from public.duel_queue where user_id = teste.id('b')), 'quem chamou espera na fila';
  delete from public.duels where settled_at is null; delete from public.duel_queue; delete from public.ranked_breath;
end $$;
-- Com exatamente um, ainda pode.
insert into public.ranked_breath values (teste.id('a'), clock_timestamp() + interval '59 minutes 59 seconds'),
  (teste.id('b'), clock_timestamp() + interval '59 minutes 59 seconds');
set role authenticated;
do $$ begin assert teste.combina('a', 'b') is not null, 'último fôlego vale'; end $$;
reset role;
delete from public.duels where settled_at is null; delete from public.ranked_breath;

\echo limpeza
-- 14 fechados muito velhos, um mais novo e um abandonado há muito tempo.
alter table public.duels disable trigger user;
insert into public.duels (exercise, player_a, player_b, card_a, card_b, rating_a, rating_b, starts_at, seen_a, seen_b, settled_at, winner)
select 'squat', teste.id('a'), teste.id('b'), '{}', '{}', 1000, 1000, now() - idade, now(), now(), now() - idade, 'draw'
from (select interval '29 days' idade union all select interval '40 days' from generate_series(1, 14)) x;
insert into public.duels (exercise, player_a, player_b, card_a, card_b, rating_a, rating_b, starts_at, seen_a, seen_b)
values ('squat', teste.id('e'), teste.id('f'), '{}', '{}', 1000, 1000, now() - interval '90 days', now(), now());
alter table public.duels enable trigger user;
do $$ begin
  perform teste.combina('c', 'd');
  assert (select count(*) from public.duels where settled_at < now() - interval '30 days') = 4, 'dez por vez';
  delete from public.duels where player_a = teste.id('c') and settled_at is null;
  perform teste.combina('c', 'd'); delete from public.duels where player_a = teste.id('c') and settled_at is null;
  assert not exists (select from public.duels where settled_at < now() - interval '30 days'), 'velhos saem';
  assert exists (select from public.duels where settled_at < now() - interval '28 days'), 'recente fica';
  assert exists (select from public.duels where player_a = teste.id('e') and settled_at is null), 'aberto fica';
  -- Quem volta ao abandonado ainda recebe, e o resultado fica guardado.
  insert into public.ranked (user_id, exercise) values (teste.id('e'), 'squat'), (teste.id('f'), 'squat');
  perform teste.sou('e');
  assert public.duel_record()->'modes'->'squat'->>'draws' = '1', 'fechou o abandonado';
  perform teste.combina('c', 'd');
  assert exists (select from public.duels where player_a = teste.id('e')), 'fechado agora, não sai agora';
  delete from public.ranked_breath;
end $$;

\echo duelo sem ninguém
do $$ declare aberto uuid; begin
  delete from public.duels where settled_at is null;
  aberto := teste.combina('e', 'f');
  perform public.delete_account();
  assert (select player_b is null and card_b = '{}' from public.duels where id = aberto), 'um só ainda fica';
end $$;
-- Pelo painel, com outro papel, e os dois lados de uma vez.
insert into auth.users values (teste.id('f'));
grant usage on schema auth to quem_apaga; grant select, delete on auth.users to quem_apaga;
set role quem_apaga;
delete from auth.users where id = '00000000-0000-0000-0000-00000000000e';
delete from auth.users where id in ('00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000b');
reset role;
do $$ begin
  assert not exists (select from public.duels where player_a is null and player_b is null), 'ficou duelo sem ninguém';
end $$;

\echo apagar a conta segura primeiro a fila e o duelo aberto
begin;
do $$ begin
  perform teste.combina('2', '3');
  perform public.delete_account();
  assert exists (select from pg_locks where locktype = 'advisory' and pid = pg_backend_pid()), 'fila';
end $$;
rollback;

\echo nome do Caçador
do $$ declare x record; begin
  for x in select * from (values
    (U&'\200B\200B', 'Caçador'), (U&'\202Eo\00E3oJ', 'oãoJ'), (U&'\3164', 'Caçador'), (U&'\00A0\2003', 'Caçador'),
    (U&'\200D\FE0F', 'Caçador'), (U&'Ana\200B', 'Ana'), (U&'Ana\0085Bia\3000C', 'Ana Bia C'), (E'A\tB\nC', 'A B C'),
    -- Os de sempre continuam iguais.
    ('José d''Ávila', 'José d''Ávila'), ('李小龙', '李小龙'), ('Łódź_99!', 'Łódź_99!'), ('مريم', 'مريم'),
    (U&'\+01F468\200D\+01F469\200D\+01F467', U&'\+01F468\200D\+01F469\200D\+01F467'), (U&'Bia \2764\FE0F', U&'Bia \2764\FE0F'),
    (U&'\0646\0645\06CC\200C\062E\0648\0627\0647\0645', U&'\0646\0645\06CC\200C\062E\0648\0627\0647\0645'),
    ('  Nome  comprido demais ', 'Nome comprido de'), ('', 'Caçador')
  ) v (dito, fica) loop
    assert public.duel_card(jsonb_build_object('name', x.dito))->>'name' = x.fica,
      format('%L virou %L', x.dito, public.duel_card(jsonb_build_object('name', x.dito))->>'name');
  end loop;
end $$;
\echo OK
