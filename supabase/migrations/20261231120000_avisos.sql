-- Aviso de convite com o app fechado. O celular guarda aqui o endereço que o
-- Firebase deu a ele; a função "avisa-convite" pergunta quem avisar e envia.
-- Sem o Firebase configurado, nada disto é chamado.
--
-- O app só fala com push_save e push_drop; push_claim e push_forget são só do
-- servidor (service_role).

create table public.push_devices (
  token text primary key check (length(token) between 16 and 4096),
  user_id uuid not null references auth.users (id) on delete cascade,
  at timestamptz not null
);
create index push_devices_user on public.push_devices (user_id);

-- Quem já foi avisado por quem, para ninguém incomodar com avisos seguidos.
create table public.push_told (
  sender uuid not null references auth.users (id) on delete cascade,
  target uuid not null references auth.users (id) on delete cascade,
  at timestamptz not null,
  primary key (sender, target)
);
create index push_told_target on public.push_told (target);

alter table public.push_devices enable row level security;
alter table public.push_told enable row level security;
revoke all on public.push_devices, public.push_told
  from public, anon, authenticated;

-- O celular é de quem entrou nele por último.
create function public.push_save_at(who uuid, token text, t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
begin
  insert into public.push_devices as d (token, user_id, at)
  values ($2, who, t)
  on conflict on constraint push_devices_pkey
    do update set user_id = who, at = t;
  -- Os cinco celulares mais recentes bastam.
  delete from public.push_devices d
  where d.user_id = who and d.token not in (
    select x.token from public.push_devices x where x.user_id = who
    order by x.at desc, x.token limit 5
  );
end;
$$;

-- Os avisos que [who] ainda não mandou: convites que valem, para amigos com o
-- app fechado, no máximo um por minuto para cada um. Já marca como mandados.
create function public.push_claim(who uuid, t timestamptz default now())
returns jsonb
language sql
set search_path = ''
as $$
  with due as (
    select i.user_id as target, r.size, r.exercise, p.card->>'name' as named
    from public.room_invites i
    join public.rooms r on r.id = i.room_id
    join public.friend_people p on p.user_id = i.sender
    join public.friend_people f on f.user_id = i.user_id
    where i.sender = who and i.at > t - interval '1 minute'
      and r.starts_at is null and r.touched_at > t - interval '3 minutes'
      and (select count(*) from public.room_seats s
        where s.room_id = r.id) < r.size
      and f.seen_at <= t - interval '40 seconds'
      and exists (select from public.push_devices d
        where d.user_id = i.user_id)
  ), told as (
    insert into public.push_told as p (sender, target, at)
    select distinct who, due.target, t from due
    on conflict (sender, target) do update set at = t
      where p.at <= t - interval '1 minute'
    returning p.target
  )
  select coalesce(jsonb_agg(jsonb_build_object('token', d.token,
    'size', due.size, 'exercise', due.exercise, 'name', due.named)), '[]')
  from told
  join due on due.target = told.target
  join public.push_devices d on d.user_id = told.target
$$;

-- O Firebase disse que este endereço não existe mais.
create function public.push_forget(token text)
returns void
language sql
set search_path = ''
as $$ delete from public.push_devices d where d.token = $1 $$;

---------------------------------------------------------------- Para o app

create function public.push_save(token text)
returns void language sql security definer set search_path = ''
as $$ select public.push_save_at(public.friend_me(), $1, clock_timestamp()) $$;

create function public.push_drop(token text)
returns void language sql security definer set search_path = ''
as $$
  delete from public.push_devices d
  where d.token = $1 and d.user_id = public.friend_me()
$$;

revoke all on function public.push_save_at(uuid, text, timestamptz),
  public.push_claim(uuid, timestamptz), public.push_forget(text),
  public.push_save(text), public.push_drop(text)
  from public, anon, authenticated;
grant execute on function public.push_save(text), public.push_drop(text)
  to authenticated;

-- No Postgres dos testes o papel do servidor pode não existir.
do $$ begin
  if to_regrole('service_role') is not null then
    grant select, insert, update, delete
      on public.push_devices, public.push_told to service_role;
    grant execute on function public.push_claim(uuid, timestamptz),
      public.push_forget(text) to service_role;
    grant select on public.room_invites, public.rooms, public.room_seats,
      public.friend_people to service_role;
  end if;
end $$;
