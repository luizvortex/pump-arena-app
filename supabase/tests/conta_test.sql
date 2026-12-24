-- Roda em um Postgres vazio, com um "auth" de mentira:
--   createdb conta && psql -v ON_ERROR_STOP=1 -d conta -f supabase/tests/conta_test.sql
create role anon; create role authenticated;
create schema auth;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable
  as $$ select nullif(current_setting('teste.uid', true), '')::uuid $$;
grant usage on schema auth, public to anon, authenticated;
-- O Supabase libera tudo por padrão; a migração precisa fechar sozinha.
alter default privileges in schema public grant all on tables to anon, authenticated;
alter default privileges in schema public grant execute on functions to anon, authenticated;
\ir ../migrations/20261224120000_conta.sql

insert into auth.users values
  ('00000000-0000-0000-0000-00000000000a'), ('00000000-0000-0000-0000-00000000000b');

set role authenticated;
set teste.uid = '00000000-0000-0000-0000-00000000000a';
do $$ begin
  assert public.save_progress(0, '{"n":1}') = 1, 'primeira gravação';
  assert public.save_progress(0, '{"n":9}') is null, 'não recria por cima';
  assert public.save_progress(1, '{"n":2}') = 2, 'segunda gravação';
  assert public.save_progress(1, '{"n":9}') is null, 'revisão velha não grava';
  assert (select data->>'n' from public.saves) = '2', 'ficou a certa';
  begin
    update public.saves set data = '{}'; assert false, 'gravou direto';
  exception when insufficient_privilege then null; end;
  begin
    perform public.save_progress(2, '[]'); assert false, 'aceitou lista';
  exception when check_violation then null; end;
  begin
    perform public.save_progress(2, jsonb_build_object('x', repeat('a', 2000001)));
    assert false, 'aceitou grande demais';
  exception when check_violation then null; end;
end $$;

set teste.uid = '00000000-0000-0000-0000-00000000000b';
do $$ begin
  assert (select count(*) from public.saves) = 0, 'leu o de outra pessoa';
  assert public.save_progress(2, '{"n":9}') is null, 'gravou no de outra pessoa';
  assert public.save_progress(0, '{"n":5}') = 1, 'a segunda conta grava';
end $$;

set teste.uid = '';
do $$ begin
  begin
    perform public.save_progress(0, '{}'); assert false, 'gravou sem conta';
  exception when insufficient_privilege then null; end;
end $$;

set role anon;
do $$ begin
  begin perform public.save_progress(0, '{}'); assert false, 'anon gravou';
  exception when insufficient_privilege then null; end;
  begin perform public.delete_account(); assert false, 'anon apagou';
  exception when insufficient_privilege then null; end;
  begin perform count(*) from public.saves; assert false, 'anon leu';
  exception when insufficient_privilege then null; end;
end $$;

set role authenticated;
set teste.uid = '00000000-0000-0000-0000-00000000000a';
select public.delete_account();
reset role;
do $$ begin
  assert (select count(*) from auth.users) = 1, 'apagou só a própria conta';
  assert (select count(*) from public.saves) = 1, 'o progresso foi junto';
end $$;
\echo OK
