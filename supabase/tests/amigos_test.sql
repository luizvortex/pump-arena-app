-- Roda em um Postgres vazio, com um "auth" de mentira:
--   createdb amigos && psql -v ON_ERROR_STOP=1 -d amigos -f supabase/tests/amigos_test.sql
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
\ir ../migrations/20261227120000_amigos.sql
\ir ../migrations/20261229120000_busca.sql

-- Ajudantes. As funções *_at são chamadas direto, com a hora escolhida.
create schema teste;
create function teste.id(n int) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid $$;
create function teste.c(n int) returns jsonb language sql immutable as $$
  select jsonb_build_object('name', 'P' || n, 'class', 'warrior', 'avatar', '{}'::jsonb, 'email', 'x@y.z') $$;
create function teste.h(s int default 0) returns timestamptz language sql immutable as $$
  select '2027-01-04 12:00-03'::timestamptz + make_interval(secs => s) $$;
create function teste.casa(n int, s int default 0) returns jsonb language sql as $$
  select public.friend_home_at(teste.id(n), teste.c(n), teste.h(s)) $$;
create function teste.recusa(comando text, codigo text) returns void language plpgsql as $$
declare estado text; texto text; begin
  begin execute comando;
  exception when others then
    get stacked diagnostics estado = returned_sqlstate, texto = message_text;
  end;
  assert codigo in (estado, texto) and (texto = codigo) = (coalesce(estado, '') = 'PF001'),
    format('%s: esperava %s, veio %s %s', comando, codigo, estado, texto);
end $$;
create function teste.amigos(x int, y int) returns uuid language plpgsql as $$ begin
  perform teste.casa(x);
  perform public.friend_add_at(teste.id(x), teste.casa(y)->>'code', teste.h());
  perform public.friend_add_at(teste.id(y), teste.casa(x)->>'code', teste.h());
  return (select id from public.friend_links where low = teste.id(least(x, y)) and high = teste.id(greatest(x, y)));
end $$;
create function teste.sala(n int, s int default 0) returns jsonb language sql as $$
  select public.room_state_at(teste.id(n), teste.h(s))->'room' $$;
create function teste.pronto(n int, s int default 0) returns jsonb language sql as $$
  select public.room_ready_at(teste.id(n), true, teste.h(s))->'room' $$;
create function teste.conta(n int, sala uuid, reps int, s int, fim boolean default false, rodada int default 1)
returns jsonb language sql as $$
  select public.room_count_at(teste.id(n), sala, rodada, reps, fim, teste.h(s)) $$;
-- Abre a sala do 1 e põe os outros, na ordem.
create function teste.junta(tamanho int, s int default 0) returns uuid language plpgsql as $$
declare r jsonb; begin
  r := public.room_open_at(teste.id(1), tamanho, 'squat', teste.c(1), teste.h(s))->'room';
  for n in 2..tamanho loop
    perform public.room_join_at(teste.id(n), r->>'code', null, teste.c(n), teste.h(s));
  end loop;
  return (r->>'id')::uuid;
end $$;
insert into auth.users select teste.id(n) from generate_series(1, 80) n;

\echo permissões
do $$ declare f record; begin
  for f in select p.oid, p.proname, p.prosecdef from pg_proc p
    where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(friend|room)_' loop
    assert not has_function_privilege('anon', f.oid, 'execute'), 'anon: ' || f.proname;
    assert has_function_privilege('authenticated', f.oid, 'execute') = f.prosecdef, 'app: ' || f.proname;
  end loop;
  for f in select c.oid, c.relname, c.relrowsecurity from pg_class c
    where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname ~ '^(friend|room)' loop
    assert f.relrowsecurity and not has_table_privilege('authenticated', f.oid, 'select,insert,update,delete'), f.relname;
  end loop;
end $$;
set role authenticated;
do $$ begin
  begin perform public.friend_home('{}'); assert false, 'sem conta entrou';
  exception when insufficient_privilege then null; end;
end $$;
select set_config('teste.uid', '00000000-0000-0000-0000-000000000009', false) \gset
do $$ declare r jsonb; begin
  assert public.friend_home('{"name":"Nove"}')->>'code' ~ '^[2-9A-HJ-NP-Z]{6}$', 'código';
  r := public.room_open(2, 'squat', '{"name":"Nove"}')->'room';
  assert public.room_state()->'room'->>'id' = r->>'id', 'sala pelo app';
  assert (public.room_ready(true)->'room'->'seats'->0->>'ready')::boolean, 'pronto pelo app';
  perform public.friend_pulse();
  perform public.room_leave();
  assert public.room_state()->'room' = 'null', 'saiu';
end $$;
reset role;

\echo amizade
do $$ declare a text; b text; x uuid; begin
  a := teste.casa(1)->>'code'; b := teste.casa(2)->>'code';
  assert teste.casa(1)->>'code' = a, 'o código não muda';
  perform teste.recusa(format('select public.friend_add_at(teste.id(1), %L, teste.h())', a), 'self');
  perform teste.recusa($q$select public.friend_add_at(teste.id(1), 'ZZZ', teste.h())$q$, 'not_found');
  -- Com "#", espaço e minúsculas.
  assert public.friend_add_at(teste.id(1), '# ' || lower(b), teste.h())->>'accepted' = 'false', 'pediu';
  perform teste.recusa(format('select public.friend_add_at(teste.id(1), %L, teste.h())', b), 'waiting');
  assert jsonb_array_length(teste.casa(1)->'sent') = 1 and jsonb_array_length(teste.casa(2)->'received') = 1, 'pedido';
  assert public.friend_pulse_at(teste.id(2), teste.h())->>'requests' = '1', 'aviso';
  assert public.friend_pulse_at(teste.id(1), teste.h())->>'requests' = '0', 'quem pediu não é avisado';
  x := (teste.casa(2)->'received'->0->>'id')::uuid;
  perform teste.recusa(format('select public.friend_answer_at(teste.id(1), %L, true)', x), 'not_found');
  perform teste.recusa(format('select public.friend_answer_at(teste.id(3), %L, true)', x), 'not_found');
  perform public.friend_answer_at(teste.id(2), x, false);
  assert jsonb_array_length(teste.casa(1)->'sent') = 0, 'recusou';
  perform public.friend_add_at(teste.id(1), b, teste.h());
  assert public.friend_add_at(teste.id(2), a, teste.h())->>'accepted' = 'true', 'os dois pediram';
  perform teste.recusa(format('select public.friend_add_at(teste.id(2), %L, teste.h())', a), 'already');
  assert teste.casa(1)->'friends'->0->'card' = '{"name":"P2","class":"warrior","avatar":{}}', 'só o que se pode ver';
  assert public.friend_pulse_at(teste.id(1), teste.h(30))->>'online' = '1', 'um por perto';
  assert (teste.casa(1, 30)->'friends'->0->>'online')::boolean, 'por perto';
  assert not (teste.casa(1, 50)->'friends'->0->>'online')::boolean, 'longe';
end $$;

\echo bloquear
do $$ declare x uuid := teste.amigos(3, 4); r jsonb; begin
  perform public.friend_remove_at(teste.id(3), x, true);
  assert jsonb_array_length(teste.casa(4)->'friends') = 0, 'desfez';
  perform teste.recusa(format('select public.friend_add_at(teste.id(4), %L, teste.h())', teste.casa(3)->>'code'), 'not_found');
  r := public.room_open_at(teste.id(3), 2, 'squat', teste.c(3), teste.h())->'room';
  perform teste.recusa(format('select public.room_join_at(teste.id(4), %L, null, teste.c(4), teste.h())', r->>'code'), 'no_room');
  perform public.room_leave_at(teste.id(3), teste.h());
  -- Mudou de ideia.
  assert public.friend_add_at(teste.id(3), teste.casa(4)->>'code', teste.h())->>'accepted' = 'false', 'desbloqueou';
end $$;

\echo limites
do $$ begin
  for n in 11..60 loop perform teste.amigos(10, n); end loop;
  perform teste.casa(61);
  perform teste.recusa(format('select public.friend_add_at(teste.id(10), %L, teste.h())', teste.casa(61)->>'code'), 'full');
  perform teste.recusa(format('select public.friend_add_at(teste.id(61), %L, teste.h())', teste.casa(10)->>'code'), 'other_full');
  for n in 11..30 loop perform public.friend_add_at(teste.id(61), teste.casa(n)->>'code', teste.h()); end loop;
  perform teste.recusa(format('select public.friend_add_at(teste.id(61), %L, teste.h())', teste.casa(31)->>'code'), 'too_many');
end $$;

\echo convite
do $$ declare x uuid; r jsonb; p jsonb; begin
  select id into x from public.friend_links where low = teste.id(1) and high = teste.id(2);
  perform teste.recusa(format('select public.room_invite_at(teste.id(1), %L, teste.h())', x), 'no_room');
  r := public.room_open_at(teste.id(1), 2, 'pushUp', teste.c(1), teste.h())->'room';
  perform teste.recusa(format('select public.room_join_at(teste.id(2), null, %L, teste.c(2), teste.h())', r->>'id'), 'no_room');
  perform teste.recusa('select public.room_invite_at(teste.id(1), gen_random_uuid(), teste.h())', 'not_found');
  assert public.room_invite_at(teste.id(1), x, teste.h())->'room'->'invited'->>0 = x::text, 'aparece como chamado';
  p := public.friend_pulse_at(teste.id(2), teste.h(5))->'invites'->0;
  assert p->>'room' = r->>'id' and p->'from'->>'name' = 'P1' and p->>'exercise' = 'pushUp', 'convite';
  assert public.friend_pulse_at(teste.id(3), teste.h(5))->'invites' = '[]', 'só quem foi chamado';
  assert public.friend_pulse_at(teste.id(2), teste.h(301))->'invites' = '[]', 'venceu';
  r := public.room_join_at(teste.id(2), null, (r->>'id')::uuid, teste.c(2), teste.h(6))->'room';
  assert jsonb_array_length(r->'seats') = 2 and (r->'seats'->1->>'me')::boolean and (r->'seats'->0->>'host')::boolean, 'entrou';
  perform teste.recusa(format('select public.room_join_at(teste.id(5), %L, null, teste.c(5), teste.h(6))', r->>'code'), 'room_full');
  assert public.friend_pulse_at(teste.id(2), teste.h(7))->'invites' = '[]', 'convite usado';
end $$;

\echo 1x1, revanche e números impossíveis
do $$ declare r uuid := teste.junta(2); x jsonb; begin
  assert teste.pronto(1)->>'starts_at' is null, 'falta um';
  x := teste.pronto(2);
  assert (x->>'starts_at')::timestamptz = teste.h(10) and x->>'round' = '1', 'marcada';
  perform teste.recusa('select public.room_move_at(teste.id(1), 1, teste.h(1))', 'playing');
  assert teste.conta(1, r, 5, 5)->'reps' = '[0, 0]', 'antes da hora não conta';
  assert teste.conta(1, r, 99, 20)->'reps' = '[22, 0]', 'ritmo de gente';
  assert teste.conta(1, r, 10, 21)->'reps' = '[22, 0]', 'não volta atrás';
  assert teste.conta(2, r, 20, 30, true)->>'settled' = 'false', 'não acaba antes da hora';
  assert teste.conta(1, r, 30, 45)->'left' = '[false, true]', 'sumiu';
  perform teste.recusa(format('select teste.conta(3, %L, 5, 45)', r), 'no_room');
  assert teste.conta(1, r, 40, 70, true)->>'settled' = 'false', 'espera o outro';
  assert teste.conta(1, r, 50, 71)->'reps' = '[40, 20]', 'depois do fim não soma';
  x := teste.conta(2, r, 41, 71, true);
  assert x->>'settled' = 'true' and x->'reps' = '[40, 41]' and x->>'winner' = '1', 'fechou';
  assert teste.conta(1, r, 0, 90, true) - 'now' = x - 'now', 'o mesmo resultado para todos';
  x := teste.sala(1, 91);
  assert x->>'starts_at' is null and not (x->'seats'->0->>'ready')::boolean, 'pronta para a revanche';
  perform teste.pronto(1, 92); perform teste.sala(2, 92);
  assert teste.pronto(2, 92)->>'round' = '2', 'revanche';
  -- O placar da partida anterior não conta nesta.
  assert teste.conta(1, r, 30, 110)->'reps' = '[40, 41]', 'ainda mostra a anterior';
  assert teste.conta(2, r, 0, 110, false, 2)->'reps' = '[0, 0]', 'sem mexer nesta';
  assert teste.conta(1, r, 0, 173, true, 2)->'winner' = 'null', 'empate no prazo';
  assert (select count(*) from public.ranked) = 0 and (select count(*) from public.ranked_breath) = 0, 'amistoso mexeu na ranqueada';
end $$;

\echo 2x2
do $$ declare r uuid := teste.junta(4, 1000); x jsonb; begin
  x := teste.sala(1, 1000);
  assert jsonb_path_query_array(x, '$.seats[*].card.name') = '["P1", "P2", "P3", "P4"]', 'dois de cada lado';
  perform teste.recusa('select public.room_move_at(teste.id(1), 3, teste.h(1000))', 'taken');
  perform teste.recusa($q$select public.room_rule_at(teste.id(2), 'sitUp', null, teste.h(1000))$q$, 'forbidden');
  assert public.room_rule_at(teste.id(1), 'sitUp', null, teste.h(1000))->'room'->>'exercise' = 'sitUp', 'troca';
  assert jsonb_array_length(public.room_rule_at(teste.id(1), null, 2, teste.h(1000))->'room'->'seats') = 3, 'tirou';
  assert public.room_move_at(teste.id(4), 2, teste.h(1000))->'room'->'seats'->2->'card'->>'name' = 'P4', 'mudou de lado';
  perform public.room_join_at(teste.id(5), x->>'code', null, teste.c(5), teste.h(1000));
  for n in 1..2 loop perform teste.pronto(n, 1000); end loop;
  perform teste.pronto(4, 1000);
  -- Quem saiu do app não prende os outros em uma partida.
  assert teste.pronto(5, 1020)->>'starts_at' is null, 'alguém longe';
  for n in 1..5 loop if n <> 3 then perform teste.sala(n, 1021); perform teste.pronto(n, 1021); end if; end loop;
  assert teste.sala(1, 1021)->>'starts_at' is not null, 'começou';
  perform teste.conta(1, r, 20, 1060); perform teste.conta(2, r, 25, 1060);
  perform teste.conta(4, r, 15, 1060); perform teste.conta(5, r, 5, 1060);
  -- Um sai e outro apaga a conta: vale o que já fizeram.
  perform public.room_leave_at(teste.id(4), teste.h(1061));
  assert teste.casa(4) is not null and public.room_open_at(teste.id(4), 2, 'squat', teste.c(4), teste.h(1062)) is not null, 'pode abrir outra';
  delete from auth.users where id = teste.id(5);
  x := teste.conta(2, r, 26, 1063);
  assert x->'left' = '[false, false, true, true]' and x->'reps' = '[20, 26, 15, 5]', x::text;
  assert not exists (select from public.room_seats where card->>'name' = 'P5'), 'nome de quem apagou a conta';
  perform teste.conta(1, r, 21, 1091, true);
  x := teste.conta(2, r, 27, 1091, true);
  assert x->>'settled' = 'true' and x->>'winner' = '0' and x->'reps' = '[21, 27, 15, 5]', x::text;
  assert jsonb_array_length(teste.sala(1, 1092)->'seats') = 2, 'sobram os que ficaram';
end $$;

\echo quem some, quem manda e limpeza
do $$ declare r uuid := teste.junta(2, 5000); x jsonb; begin
  assert jsonb_array_length(teste.sala(2, 5100)->'seats') = 2, 'dá tempo de mandar o código';
  assert (teste.sala(2, 5100)->'seats'->0->>'away')::boolean, 'ausente';
  x := teste.sala(2, 5200);
  assert jsonb_array_length(x->'seats') = 1 and (x->'seats'->0->>'host')::boolean, 'quem ficou manda';
  assert teste.sala(1, 5200) = 'null', 'perdeu o lugar';
  perform public.room_leave_at(teste.id(2), teste.h(5201));
  assert not exists (select from public.rooms where id = r), 'sala vazia some';
  r := teste.junta(2, 6000);
  perform public.room_open_at(teste.id(6), 2, 'squat', teste.c(6), teste.h(9000));
  assert not exists (select from public.rooms where id = r), 'sala esquecida some';
end $$;

\echo apagar a conta
do $$ begin
  delete from auth.users where id in (teste.id(1), teste.id(10));
  assert not exists (select from public.friend_links where teste.id(10) in (low, high)), 'amizades';
  assert not exists (select from public.friend_people where user_id = teste.id(1)), 'código';
end $$;
\echo OK

\echo completar com desconhecidos
insert into auth.users select teste.id(n) from generate_series(1, 30) n on conflict do nothing;
do $$ declare a uuid; b uuid; r jsonb; base int := 90000;
begin
  delete from public.rooms;
  -- Uma dupla e uma pessoa sozinha.
  a := teste.junta(4, base);
  delete from public.room_seats where room_id = a and seat in (2, 3);
  perform teste.recusa(format('select public.room_seek_at(teste.id(2), true, teste.h(%s))', base), 'forbidden');
  r := public.room_seek_at(teste.id(1), true, teste.h(base))->'room';
  assert (r->>'seeking')::boolean and jsonb_array_length(r->'seats') = 2;
  r := public.room_open_at(teste.id(11), 4, 'squat', teste.c(11), teste.h(base + 1))->'room';
  r := public.room_seek_at(teste.id(11), true, teste.h(base + 1))->'room';
  assert jsonb_array_length(r->'seats') = 3 and r->>'starts_at' is null, r::text;
  -- A dupla estava em lados opostos e agora joga junta.
  assert (select count(distinct seat % 2) from public.room_seats where user_id in (teste.id(1), teste.id(2))) = 1;
  assert (select count(*) from public.rooms) = 1, 'sobrou sala';
  r := teste.sala(1, base + 2);
  assert jsonb_array_length(r->'seats') = 3 and (r->>'seeking')::boolean, r::text;
  -- Outro exercício e 1 contra 1 não entram.
  perform public.room_open_at(teste.id(12), 4, 'pushUp', teste.c(12), teste.h(base + 2));
  r := public.room_seek_at(teste.id(12), true, teste.h(base + 2))->'room';
  assert jsonb_array_length(r->'seats') = 1;
  perform public.room_open_at(teste.id(13), 2, 'squat', teste.c(13), teste.h(base + 2));
  perform teste.recusa(format('select public.room_seek_at(teste.id(13), true, teste.h(%s))', base + 2), '22023');
  -- O último: começa sozinha, em 12 segundos.
  perform public.room_open_at(teste.id(14), 4, 'squat', teste.c(14), teste.h(base + 3));
  perform teste.sala(2, base + 3); perform teste.sala(11, base + 3);
  r := public.room_seek_at(teste.id(14), true, teste.h(base + 3))->'room';
  assert jsonb_array_length(r->'seats') = 4 and not (r->>'seeking')::boolean, r::text;
  assert (r->>'starts_at')::timestamptz = teste.h(base + 15) and (r->>'round')::int >= 1, r::text;
  -- Vale o normal da partida até o fim, e a sala continua.
  perform teste.conta(14, (r->>'id')::uuid, 20, base + 40, false, (r->>'round')::int);
  r := teste.sala(14, base + 90);
  assert r->>'starts_at' is null and jsonb_array_length(r->'seats') = 4;
end $$;

do $$ declare r jsonb; base int := 91000; begin
  delete from public.rooms;
  -- Duas duplas: cada uma de um lado.
  perform teste.junta(4, base);
  delete from public.room_seats where user_id in (teste.id(3), teste.id(4));
  perform public.room_seek_at(teste.id(1), true, teste.h(base));
  r := public.room_open_at(teste.id(3), 4, 'squat', teste.c(3), teste.h(base))->'room';
  perform public.room_join_at(teste.id(4), r->>'code', null, teste.c(4), teste.h(base));
  r := public.room_seek_at(teste.id(3), true, teste.h(base))->'room';
  assert r->>'starts_at' is not null;
  assert (select count(*) from (select 1 from public.room_seats group by seat % 2
    having array_agg(user_id order by user_id) in (array[teste.id(1), teste.id(2)], array[teste.id(3), teste.id(4)])) x) = 2;

  -- Quem sumiu, quem parou e quem bloqueou não são juntados.
  delete from public.rooms;
  perform teste.casa(21); perform teste.casa(22);
  perform public.room_open_at(teste.id(21), 4, 'squat', teste.c(21), teste.h(base));
  perform public.room_seek_at(teste.id(21), true, teste.h(base));
  perform public.room_open_at(teste.id(22), 4, 'squat', teste.c(22), teste.h(base + 20));
  r := public.room_seek_at(teste.id(22), true, teste.h(base + 20))->'room';
  assert jsonb_array_length(r->'seats') = 1, 'juntou ausente';
  insert into public.friend_blocks values (teste.id(21), teste.id(22));
  r := teste.sala(21, base + 21);
  assert jsonb_array_length(r->'seats') = 1, 'juntou bloqueado';
  delete from public.friend_blocks;
  r := public.room_seek_at(teste.id(22), false, teste.h(base + 22))->'room';
  assert not (r->>'seeking')::boolean;
  r := teste.sala(21, base + 22);
  assert jsonb_array_length(r->'seats') = 1, 'juntou quem parou';
  -- Encheu por código: não começa sem confirmar.
  for n in 23..25 loop
    perform public.room_join_at(teste.id(n), r->>'code', null, teste.c(n), teste.h(base + 23));
  end loop;
  r := teste.sala(21, base + 23);
  assert not (r->>'seeking')::boolean and r->>'starts_at' is null, r::text;
  delete from public.rooms;
end $$;
\echo busca OK
