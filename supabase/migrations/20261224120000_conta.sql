-- Conta: uma cópia do progresso por pessoa.
-- O app nunca escreve direto na tabela; só pelas funções abaixo.

create table public.saves (
  user_id uuid primary key references auth.users (id) on delete cascade,
  revision integer not null default 1,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  constraint saves_size check (octet_length(data::text) < 2000000),
  constraint saves_shape check (jsonb_typeof(data) = 'object')
);

alter table public.saves enable row level security;

revoke all on public.saves from anon, authenticated;
grant select on public.saves to authenticated;

create policy "cada um lê o que é seu" on public.saves
  for select to authenticated
  using ((select auth.uid()) = user_id);

-- Guarda o progresso e devolve a revisão nova. Nulo quando outro aparelho
-- gravou antes: o app busca de novo e deixa a pessoa escolher.
create function public.save_progress(expected integer, payload jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  saved integer;
begin
  if me is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  if expected = 0 then
    insert into public.saves (user_id, data) values (me, payload)
    on conflict (user_id) do nothing
    returning revision into saved;
  else
    update public.saves
    set data = payload, revision = revision + 1, updated_at = now()
    where user_id = me and revision = expected
    returning revision into saved;
  end if;
  return saved;
end;
$$;

-- Apaga a conta de quem chama; o progresso vai junto.
create function public.delete_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;

revoke all on function public.save_progress(integer, jsonb) from public, anon;
revoke all on function public.delete_account() from public, anon;
grant execute on function public.save_progress(integer, jsonb) to authenticated;
grant execute on function public.delete_account() to authenticated;
