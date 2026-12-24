-- Roda em um Postgres vazio, com um "auth" de mentira:
--   createdb duelos && psql -v ON_ERROR_STOP=1 -d duelos -f supabase/tests/duelos_test.sql
do $$ begin
  -- Papéis são do servidor inteiro: o outro teste pode já ter criado.
  if to_regrole('anon') is null then create role anon; end if;
  if to_regrole('authenticated') is null then create role authenticated; end if;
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

-- Ajudantes: trocar de pessoa e adiantar o relógio, mexendo nas linhas.
create schema teste;
grant usage on schema teste to authenticated;
create function teste.sou(quem text) returns void language sql as $$
  select set_config('teste.uid', '00000000-0000-0000-0000-00000000000' || quem, false) $$;
create function teste.passa(tempo interval) returns void
language plpgsql security definer as $$ begin
  update public.duels set starts_at = starts_at - tempo, seen_a = seen_a - tempo,
    seen_b = seen_b - tempo where settled_at is null;
  update public.duel_queue set seen_at = seen_at - tempo, since = since - tempo;
end $$;
create function teste.pontos(quem text, valor integer) returns void
language sql security definer as $$
  insert into public.duel_profiles (user_id, rating)
  values (('00000000-0000-0000-0000-00000000000' || quem)::uuid, valor)
  on conflict (user_id) do update set rating = excluded.rating $$;
create function teste.fila() returns bigint language sql security definer
  as $$ select count(*) from public.duel_queue $$;
create function teste.abertos() returns bigint language sql security definer
  as $$ select count(*) from public.duels where settled_at is null $$;
-- Combina x e y e devolve o duelo.
create function teste.combina(x text, y text) returns uuid language plpgsql as $$
declare d jsonb; begin
  perform teste.sou(x);
  assert public.duel_find('squat', '{"name":"X"}')->'duel' = 'null', 'fila vazia';
  perform teste.sou(y);
  d := public.duel_find('squat', '{"name":"Y"}')->'duel';
  assert d <> 'null', 'não combinou';
  return (d->>'id')::uuid;
end $$;

insert into auth.users
  select ('00000000-0000-0000-0000-00000000000' || n)::uuid
  from unnest('{a,b,c,d,e,f}'::text[]) n;

\echo permissões
set role anon;
do $$ declare f text; begin
  foreach f in array array['duel_record()', 'duel_find(''squat'', ''{}'')',
    'duel_leave()', 'duel_report(gen_random_uuid(), 1)',
    'duel_finish(gen_random_uuid(), 1)'] loop
    begin execute 'select public.' || f; assert false, 'anon chamou ' || f;
    exception when insufficient_privilege then null; end;
  end loop;
end $$;
set role authenticated;
select teste.sou('a');
do $$ declare f text; begin
  foreach f in array array['duel_profiles', 'duel_queue', 'duels'] loop
    begin execute 'select 1 from public.' || f; assert false, 'leu ' || f;
    exception when insufficient_privilege then null; end;
    begin execute 'delete from public.' || f; assert false, 'mexeu em ' || f;
    exception when insufficient_privilege then null; end;
  end loop;
  foreach f in array array['duel_card(''{}'')', 'duel_sweep(auth.uid())',
    'duel_settle(null, now())', 'duel_quit(null, auth.uid(), now())',
    'duel_count(gen_random_uuid(), 1, true)'] loop
    begin execute 'select public.' || f; assert false, 'chamou ' || f;
    exception when insufficient_privilege then null; end;
  end loop;
  perform set_config('teste.uid', '', false);
  foreach f in array array['duel_record()', 'duel_find(''squat'', ''{}'')',
    'duel_leave()', 'duel_report(gen_random_uuid(), 1)',
    'duel_finish(gen_random_uuid(), 1)'] loop
    begin execute 'select public.' || f; assert false, 'sem conta em ' || f;
    exception when insufficient_privilege then null; end;
  end loop;
end $$;

\echo fila
select teste.sou('a');
do $$ declare r jsonb; d jsonb; begin
  r := public.duel_record();
  assert (r - 'now') = '{"rating":1000,"wins":0,"losses":0,"draws":0}', 'começo';
  assert r ? 'now', 'hora do servidor';
  begin perform public.duel_find('plank', '{}'); assert false, 'exercício';
  exception when invalid_parameter_value then null; end;
  begin perform public.duel_find(null, '{}'); assert false, 'exercício nulo';
  exception when invalid_parameter_value then null; end;
  begin perform public.duel_find('squat', '[]'); assert false, 'cartão lista';
  exception when invalid_parameter_value then null; end;
  begin
    perform public.duel_find('squat', jsonb_build_object('x', repeat('a', 4096)));
    assert false, 'cartão grande';
  exception when invalid_parameter_value then null; end;

  -- Sozinho não acha nada, nem a si mesmo.
  assert public.duel_find('squat', '{"name":"A"}')->'duel' = 'null', 'sozinho';
  assert public.duel_find('squat', '{"name":"A"}')->'duel' = 'null', 'a si mesmo';
  assert teste.fila() = 1, 'uma linha por pessoa';
  -- Outro exercício não combina.
  perform teste.sou('b');
  assert public.duel_find('pushUp', '{}')->'duel' = 'null', 'exercício diferente';
  -- Fila parada não combina.
  perform teste.passa('6 seconds');
  assert public.duel_find('squat', '{}')->'duel' = 'null', 'rival sumido';
  -- Quem sai não é combinado.
  perform public.duel_leave();
  perform teste.sou('a');
  assert public.duel_find('squat', '{}')->'duel' = 'null', 'rival saiu';
  perform public.duel_leave();
  assert teste.fila() = 0, 'fila limpa';
end $$;

\echo combinação
do $$ declare r jsonb; d jsonb; e jsonb; begin
  perform teste.pontos('a', 1500); perform teste.pontos('b', 1080);
  perform teste.pontos('c', 1000);
  perform teste.sou('a'); perform public.duel_find('sitUp', '{"name":"A"}');
  perform teste.sou('b');
  -- B fica na fila sem combinar com A: entra em outro exercício e troca.
  perform public.duel_find('squat', '{}');
  perform teste.sou('c');
  assert public.duel_find('pushUp', '{}')->'duel' = 'null', 'ninguém ainda';
  -- D procura abdominal; A é o único.
  perform teste.sou('d');
  r := public.duel_find('sitUp',
    '{"name":"  Nome  comprido demais ","avatar":{"skin":2},"class":"monk","email":"x"}');
  d := r->'duel';
  assert d->'rival' = '{"card":{"name":"A","avatar":{},"class":""},"rating":1500}', 'rival';
  assert d->'me' = '{"card":{"name":"Nome comprido de","avatar":{"skin":2},"class":"monk"},"rating":1000}',
    'cartão refeito: ' || (d->'me')::text;
  assert (d->>'starts_at')::timestamptz - (r->>'now')::timestamptz = '6 seconds', 'começo';
  -- Repetir a chamada (resposta perdida) devolve o mesmo duelo, e A recebe o dele.
  assert public.duel_find('sitUp', '{}')->'duel'->>'id' = d->>'id', 'repetida';
  perform teste.sou('a');
  e := public.duel_find('sitUp', '{}')->'duel';
  assert e->>'id' = d->>'id' and e->'me' = d->'rival' and e->'rival' = d->'me', 'espelho';
  assert teste.fila() = 2 and teste.abertos() = 1, 'um duelo só';
end $$;
reset role;
delete from public.duels; delete from public.duel_queue;
-- Entre dois na fila, o de pontos mais próximos.
insert into public.duel_queue values
  ('00000000-0000-0000-0000-00000000000a', 'squat', '{}', 1500, now() - interval '9 s', clock_timestamp()),
  ('00000000-0000-0000-0000-00000000000b', 'squat', '{}', 1080, now(), clock_timestamp());
set role authenticated;
do $$ begin
  perform teste.sou('c');
  assert public.duel_find('squat', '{}')->'duel'->'rival'->>'rating' = '1080', 'mais próximo';
end $$;
reset role;
delete from public.duels; delete from public.duel_queue; delete from public.duel_profiles;
set role authenticated;

\echo placar e resultado
do $$ declare id uuid := teste.combina('a', 'b'); r jsonb; begin
  -- Antes de começar não conta.
  assert (public.duel_report(id, 5)->>'mine')::int = 0, 'antes da hora';
  perform teste.passa('16 seconds'); -- 10 s de duelo
  r := public.duel_report(id, 12);
  assert r->>'mine' = '12' and r->>'rival' = '0', 'conta';
  assert (r->>'rival_left')::boolean, 'rival sem sinal há 10 s';
  assert public.duel_report(id, 3)->>'mine' = '12', 'não diminui';
  assert public.duel_report(id, -5)->>'mine' = '12', 'negativo';
  assert public.duel_report(id, null)->>'mine' = '12', 'nulo';
  assert public.duel_report(id, 99)->>'mine' = '22', 'ritmo impossível';
  perform teste.sou('a');
  r := public.duel_report(id, 9);
  assert r->>'mine' = '9' and r->>'rival' = '22', 'placar do outro lado';
  assert not (r->>'rival_left')::boolean, 'rival presente';
  -- Quem não é do duelo fica de fora.
  perform teste.sou('c');
  begin perform public.duel_report(id, 1); assert false, 'intruso informou';
  exception when no_data_found then null; end;
  begin perform public.duel_finish(id, 1); assert false, 'intruso terminou';
  exception when no_data_found then null; end;
  -- No meio do duelo, procurar outro não derruba este.
  perform teste.sou('a');
  assert public.duel_find('squat', '{}')->'duel' = 'null', 'dois duelos ao mesmo tempo';
  assert teste.fila() = 0, 'entrou na fila durante o duelo';
  perform public.duel_leave();
  perform teste.passa('51 seconds'); -- 61 s
  r := public.duel_finish(id, 50);
  assert not (r->>'settled')::boolean and r->>'mine' = '50', 'espera o rival';
  assert not r ? 'outcome', 'resultado antes da hora';
  assert public.duel_finish(id, 90)->>'mine' = '50', 'final não muda';
  assert public.duel_report(id, 90)->>'mine' = '50', 'final não muda depois';
  perform teste.sou('b');
  r := public.duel_finish(id, 999);
  assert (r - 'now') = '{"mine":120,"rival":50,"rival_left":false,"settled":true,"outcome":"win","rating":1016,"change":16}',
    'vitória no teto: ' || r::text;
  assert public.duel_finish(id, 1) - 'now' = r - 'now', 'repetida igual';
  perform teste.sou('a');
  r := public.duel_finish(id, 50);
  assert r->>'outcome' = 'loss' and r->>'rating' = '984' and r->>'change' = '-16', 'derrota';
  assert public.duel_record() - 'now' = '{"rating":984,"wins":0,"losses":1,"draws":0}', 'uma vez só';
  perform teste.sou('b');
  assert public.duel_record() - 'now' = '{"rating":1016,"wins":1,"losses":0,"draws":0}', 'histórico';
end $$;

\echo contagem fora do tempo
do $$ declare id uuid := teste.combina('a', 'b'); r jsonb; begin
  perform teste.passa('66 seconds'); perform public.duel_report(id, 30);
  perform teste.passa('6 seconds'); -- 66 s: passou a folga
  assert public.duel_report(id, 60)->>'mine' = '30', 'contou depois do fim';
  assert public.duel_finish(id, 60)->>'mine' = '30', 'final tarde demais';
  perform teste.passa('4 seconds');
  r := public.duel_finish(id, 60);
  assert (r->>'settled')::boolean and (r->>'rival_left')::boolean, 'prazo do rival acabou';
  assert r->>'outcome' = 'win' and r->>'mine' = '30', 'venceu quem ficou';
end $$;

\echo elo
do $$ declare id uuid; r jsonb; begin
  perform teste.pontos('a', 1200); perform teste.pontos('b', 1000);
  -- Empate: quem tinha mais pontos perde alguns. 32 * (0,5 - 0,7597) = -8.
  id := teste.combina('a', 'b');
  perform teste.passa('66 seconds');
  perform public.duel_finish(id, 20);
  perform teste.sou('a');
  r := public.duel_finish(id, 20);
  assert r->>'outcome' = 'draw' and r->>'change' = '-8' and r->>'rating' = '1192', 'empate: ' || r::text;
  perform teste.sou('b');
  r := public.duel_finish(id, 20);
  assert r->>'outcome' = 'draw' and r->>'change' = '8' and r->>'rating' = '1008', 'empate do outro';
  assert public.duel_record()->>'draws' = '1', 'conta empate';
  -- Zebra: 32 * 0,7597 = 24.
  perform teste.pontos('a', 1200); perform teste.pontos('b', 1000);
  id := teste.combina('a', 'b');
  perform teste.passa('66 seconds');
  perform public.duel_finish(id, 21);
  perform teste.sou('a');
  assert public.duel_finish(id, 20)->>'change' = '-24', 'zebra';
  -- Ninguém fica abaixo de zero.
  perform teste.pontos('a', 5); perform teste.pontos('b', 5);
  id := teste.combina('a', 'b');
  perform teste.passa('66 seconds');
  perform public.duel_finish(id, 21);
  perform teste.sou('a');
  r := public.duel_finish(id, 20);
  assert r->>'rating' = '0' and r->>'change' = '-5', 'piso';
  perform teste.sou('b');
  assert public.duel_record()->>'rating' = '21', 'quem venceu ganha inteiro';
end $$;

\echo desistências
do $$ declare id uuid; novo jsonb; r jsonb; begin
  perform teste.pontos('a', 1000); perform teste.pontos('b', 1000);
  -- Rival some no meio: vale o último total dele, que pode até vencer.
  id := teste.combina('a', 'b');
  perform teste.passa('26 seconds'); perform public.duel_report(id, 25);
  perform teste.sou('a'); perform public.duel_report(id, 10);
  perform teste.passa('9 seconds');
  assert (public.duel_report(id, 11)->>'rival_left')::boolean, 'avisa que saiu';
  perform teste.passa('32 seconds'); -- 61 s
  assert not (public.duel_finish(id, 20)->>'settled')::boolean, 'dá o prazo';
  perform teste.passa('10 seconds');
  r := public.duel_finish(id, 20);
  assert r->>'outcome' = 'loss' and r->>'rival' = '25', 'vale o último total';
  assert (r->>'rival_left')::boolean, 'continua marcado';

  -- Saiu da fila no instante em que foi combinado.
  id := teste.combina('a', 'b');
  perform teste.sou('a'); perform public.duel_leave();
  assert public.duel_find('pushUp', '{}')->'duel' = 'null', 'pode procurar de novo';
  perform public.duel_leave();
  perform teste.sou('b');
  assert (public.duel_report(id, 0)->>'rival_left')::boolean, 'avisa na hora';
  perform teste.passa('8 seconds');
  r := public.duel_finish(id, 1);
  assert (r->>'settled')::boolean and r->>'outcome' = 'win', 'sem esperar o prazo';

  -- Fechou o app e voltou a procurar: o anterior fica para trás.
  id := teste.combina('a', 'b');
  perform teste.passa('20 seconds');
  perform public.duel_report(id, 4);
  perform teste.sou('a');
  assert public.duel_find('squat', '{}')->'duel' = 'null', 'volta para a fila';
  assert teste.fila() = 1, 'está na fila';
  assert public.duel_report(id, 9)->>'mine' = '0', 'quem largou não volta';
  perform public.duel_leave();
  perform teste.sou('b');
  assert public.duel_finish(id, 5)->>'outcome' = 'win', 'rival não fica preso';

  -- Os dois sumiram: fecha sozinho quando um deles volta.
  id := teste.combina('a', 'b');
  perform teste.passa('90 seconds');
  assert teste.abertos() = 1, 'aberto';
  assert public.duel_find('squat', '{}')->'duel' = 'null', 'procura outro';
  assert teste.abertos() = 0, 'fechou o vencido';
  perform public.duel_leave();
end $$;

\echo conta apagada
do $$ declare id uuid; r jsonb; antes int; begin
  -- Na fila.
  perform teste.sou('c'); perform public.duel_find('squat', '{}');
  perform public.delete_account();
  assert teste.fila() = 0, 'sai da fila';
  begin perform public.duel_find('squat', '{}'); assert false, 'conta apagada procurou';
  exception when foreign_key_violation then null; end;
  -- No meio do duelo.
  id := teste.combina('d', 'e');
  perform teste.passa('16 seconds'); perform public.duel_report(id, 7);
  perform teste.sou('d'); perform public.duel_report(id, 3);
  perform public.delete_account();
  perform teste.sou('e');
  r := public.duel_report(id, 8);
  assert (r->>'rival_left')::boolean and r->>'rival' = '3', 'rival apagado';
  r := public.duel_finish(id, 9);
  assert r->>'outcome' = 'win' and r->>'rating' = '1016', 'vence do mesmo jeito';
  assert public.duel_finish(id, 9) - 'now' = r - 'now', 'repetida';
  -- Depois do duelo: o histórico do rival fica.
  id := teste.combina('e', 'f');
  perform teste.passa('66 seconds'); perform public.duel_finish(id, 9);
  perform teste.sou('e'); perform public.duel_finish(id, 10);
  perform public.delete_account();
  perform teste.sou('f');
  r := public.duel_finish(id, 9);
  assert r->>'outcome' = 'loss' and r->>'rival' = '10', 'histórico inteiro';
  assert public.duel_record()->>'losses' = '1', 'registro inteiro';
end $$;
reset role;
do $$ begin
  assert (select count(*) from auth.users) = 3, 'contas certas apagadas';
  assert not exists (select from public.duel_profiles p
    where p.user_id not in (select id from auth.users)), 'perfil foi junto';
  assert not exists (select from public.duels
    where (player_a is null and card_a <> '{}') or (player_b is null and card_b <> '{}')),
    'nome apagado do duelo';
end $$;
\echo OK
