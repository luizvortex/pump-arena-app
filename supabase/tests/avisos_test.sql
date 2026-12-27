-- Roda em um Postgres vazio, com um "auth" de mentira:
--   createdb avisos && psql -v ON_ERROR_STOP=1 -d avisos -f supabase/tests/avisos_test.sql
do $$ begin
  if to_regrole('anon') is null then create role anon; end if;
  if to_regrole('authenticated') is null then create role authenticated; end if;
  if to_regrole('service_role') is null then create role service_role bypassrls; end if;
end $$;
create schema auth;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable
  as $$ select nullif(current_setting('teste.uid', true), '')::uuid $$;
grant usage on schema auth, public to anon, authenticated, service_role;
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
\ir ../migrations/20261231120000_avisos.sql

create schema teste;
create function teste.id(n int) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid $$;
create function teste.c(n int) returns jsonb language sql immutable as $$
  select jsonb_build_object('name', 'P' || n, 'class', 'warrior', 'avatar', '{}'::jsonb) $$;
create function teste.h(s int) returns timestamptz language sql immutable as $$
  select '2027-01-04 12:00-03'::timestamptz + make_interval(secs => s) $$;
create function teste.k(n int, c int default 1) returns text language sql immutable as $$
  select 'aparelho-de-teste-' || n || '-' || c $$;
insert into auth.users select teste.id(n) from generate_series(1, 4) n;

do $$
declare
  codigo text; amizade uuid; r jsonb; n int;
begin
  -- 1 e 2 são amigos; 2 fechou o app na hora 0.
  perform public.friend_home_at(teste.id(1), teste.c(1), teste.h(0));
  codigo := public.friend_home_at(teste.id(2), teste.c(2), teste.h(0))->>'code';
  perform public.friend_add_at(teste.id(1), codigo, teste.h(0));
  select id into amizade from public.friend_links;
  perform public.friend_answer_at(teste.id(2), amizade, true, teste.h(0));
  perform public.push_save_at(teste.id(2), teste.k(2), teste.h(0));

  -- Com o app aberto o convite já aparece: não avisa.
  perform public.room_open_at(teste.id(1), 2, 'squat', teste.c(1), teste.h(20));
  perform public.room_invite_at(teste.id(1), amizade, teste.h(20));
  assert public.push_claim(teste.id(1), teste.h(20)) = '[]', 'app aberto';

  -- Fechado: avisa uma vez, com o que o aviso mostra.
  perform public.room_state_at(teste.id(1), teste.h(60));
  perform public.room_invite_at(teste.id(1), amizade, teste.h(60));
  r := public.push_claim(teste.id(1), teste.h(60));
  assert r = jsonb_build_array(jsonb_build_object('token', teste.k(2), 'size', 2,
    'exercise', 'squat', 'name', 'P1')), r::text;
  assert public.push_claim(teste.id(1), teste.h(61)) = '[]', 'duas vezes';
  -- Quem não convidou não avisa ninguém.
  assert public.push_claim(teste.id(3), teste.h(61)) = '[]', 'outra pessoa';

  -- Convidar de novo logo depois não incomoda; um minuto depois, pode.
  perform public.room_invite_at(teste.id(1), amizade, teste.h(90));
  assert public.push_claim(teste.id(1), teste.h(90)) = '[]', 'cedo demais';
  perform public.room_state_at(teste.id(1), teste.h(125));
  perform public.room_invite_at(teste.id(1), amizade, teste.h(125));
  -- E todos os celulares da pessoa recebem.
  perform public.push_save_at(teste.id(2), teste.k(2, 2), teste.h(125));
  assert jsonb_array_length(public.push_claim(teste.id(1), teste.h(125))) = 2, 'dois celulares';

  -- Convite velho não avisa.
  assert public.push_claim(teste.id(1), teste.h(190)) = '[]', 'convite velho';

  -- O celular trocou de conta: vai junto. E só os cinco mais novos ficam.
  perform public.push_save_at(teste.id(3), teste.k(2), teste.h(200));
  assert (select user_id from public.push_devices where token = teste.k(2)) = teste.id(3), 'dono';
  for n in 1..7 loop
    perform public.push_save_at(teste.id(4), teste.k(4, n), teste.h(n));
  end loop;
  assert (select array_agg(token order by token) from public.push_devices where user_id = teste.id(4))
    = array[teste.k(4, 3), teste.k(4, 4), teste.k(4, 5), teste.k(4, 6), teste.k(4, 7)], 'cinco';
  perform public.push_forget(teste.k(4, 7));
  assert (select count(*) from public.push_devices where user_id = teste.id(4)) = 4, 'esquecido';

  -- Apagar a conta leva tudo.
  delete from auth.users where id = teste.id(2);
  assert not exists (select from public.push_devices where user_id = teste.id(2))
    and not exists (select from public.push_told), 'conta apagada';
end $$;

-- O que cada papel alcança.
grant usage on schema teste to authenticated, anon, service_role;
grant execute on all functions in schema teste to authenticated, anon, service_role;
select set_config('teste.uid', teste.id(1)::text, false);
set role authenticated;
do $$
declare comando text; begin
  perform public.push_save(teste.k(1));
  -- O celular dos outros não sai.
  perform public.push_drop(teste.k(2));
  foreach comando in array array[
    'select * from public.push_devices', 'select * from public.push_told',
    'select public.push_claim(teste.id(1))', 'select public.push_forget(teste.k(1))',
    'select public.push_save_at(teste.id(3), teste.k(9), now())'
  ] loop
    begin
      execute comando;
      raise exception 'passou: %', comando;
    exception when insufficient_privilege then null;
    end;
  end loop;
end $$;
reset role;
do $$ begin
  assert exists (select from public.push_devices where token = teste.k(2)), 'apagou o alheio';
  assert exists (select from public.push_devices where token = teste.k(1) and user_id = teste.id(1)), 'não guardou';
end $$;
set role authenticated;
select public.push_drop(teste.k(1));
reset role;
do $$ begin
  assert not exists (select from public.push_devices where token = teste.k(1)), 'não saiu';
  assert not has_function_privilege('anon', 'public.push_save(text)', 'execute'), 'anon';
end $$;
-- O servidor consegue chamar o que precisa.
set role service_role;
select public.push_claim(teste.id(1)), public.push_forget('nada');
reset role;
\echo avisos: tudo certo
