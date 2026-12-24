-- Cada exercício é um modo da ranqueada, com torre própria: runas, prêmios,
-- vitórias e derrotas separados. No lugar da cota por dia entra o fôlego, um só
-- para todos os modos: 5 duelos seguidos, e volta 1 a cada 15 minutos.

alter table public.ranked
  add column exercise text not null default 'pushUp'
    check (exercise in ('pushUp', 'sitUp', 'squat')),
  add column wins integer not null default 0,
  add column losses integer not null default 0,
  add column draws integer not null default 0,
  drop constraint ranked_pkey,
  add primary key (user_id, exercise);
alter table public.ranked alter column exercise drop default;

-- Guarda só quando o fôlego estará cheio; o resto se calcula.
create table public.ranked_breath (
  user_id uuid primary key references auth.users (id) on delete cascade,
  full_at timestamptz not null
);
alter table public.ranked_breath enable row level security;
revoke all on public.ranked_breath from public, anon, authenticated;
drop table public.ranked_days;

drop function public.ranked_state(uuid, timestamptz);
drop function public.ranked_add(uuid, integer);

-- Quantos duelos [who] ainda pode fazer no instante [t], e em quantos segundos
-- o fôlego fica cheio.
create function public.ranked_breath_state(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  missing double precision := greatest(0, coalesce((
    select extract(epoch from x.full_at - t)
    from public.ranked_breath x where x.user_id = who
  ), 0));
begin
  return jsonb_build_object(
    'left', greatest(0, 5 - ceil(missing / 900)::integer),
    'full_in', ceil(missing)::integer
  );
end;
$$;

-- A torre de [who] em [mode].
create function public.ranked_state(who uuid, mode text)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.ranked;
  stages integer;
begin
  select * into r from public.ranked x
  where x.user_id = who and x.exercise = mode;
  stages := coalesce(r.best, 0) / 40;
  return jsonb_build_object(
    'runes', coalesce(r.runes, 0),
    'best', coalesce(r.best, 0),
    'wins', coalesce(r.wins, 0),
    'losses', coalesce(r.losses, 0),
    'draws', coalesce(r.draws, 0),
    -- Em cada andar, a etapa 1 dá 50 de ouro e a 4 dá 100.
    'gold', 50 * ((stages + 4) / 5) + 100 * ((stages + 1) / 5)
  );
end;
$$;

create or replace function public.ranked_check(who uuid)
returns void
language plpgsql
set search_path = ''
as $$
begin
  if (public.ranked_breath_state(who) ->> 'left')::integer = 0 then
    raise exception 'sem fôlego' using errcode = 'PA001';
  end if;
end;
$$;

create or replace function public.ranked_start()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  perform public.ranked_check(new.player_b);
  insert into public.ranked (user_id, exercise)
  values (new.player_a, new.exercise), (new.player_b, new.exercise)
  on conflict (user_id, exercise) do nothing;
  insert into public.ranked_breath as x (user_id, full_at)
  select who, clock_timestamp() + interval '15 minutes'
  from unnest(array[new.player_a, new.player_b]) who
  order by who
  on conflict (user_id) do update set
    full_at = greatest(x.full_at, clock_timestamp()) + interval '15 minutes';
  return null;
end;
$$;

-- Vitória +30, derrota -20, empate 0, na torre de [mode], sem cair de andar
-- nem passar do topo.
create function public.ranked_add(
  who uuid, mode text, won boolean, out change integer, out stage integer
)
language plpgsql
set search_path = ''
as $$
declare
  r public.ranked;
  delta integer := case won when true then 30 when false then -20 else 0 end;
  after integer;
begin
  select * into r from public.ranked x
  where x.user_id = who and x.exercise = mode for update;
  -- Conta apagada.
  if not found then
    return;
  end if;
  after := least(2000,
    greatest(least(r.runes / 200, 9) * 200, r.runes + delta));
  change := after - r.runes;
  if after / 40 > r.best / 40 then
    stage := after / 40;
  end if;
  update public.ranked x set
    runes = after,
    best = greatest(x.best, after),
    wins = x.wins + (won is true)::integer,
    losses = x.losses + (won is false)::integer,
    draws = x.draws + (won is null)::integer
  where x.user_id = who and x.exercise = mode;
end;
$$;

create or replace function public.ranked_settle()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- Sempre na mesma ordem, para dois fechamentos não travarem um ao outro.
  perform 1 from public.ranked x
  where x.user_id in (new.player_a, new.player_b)
    and x.exercise = new.exercise
  order by x.user_id for update;
  select change, stage into new.runes_a, new.stage_a
  from public.ranked_add(new.player_a, new.exercise,
    case new.winner when 'a' then true when 'b' then false end);
  select change, stage into new.runes_b, new.stage_b
  from public.ranked_add(new.player_b, new.exercise,
    case new.winner when 'b' then true when 'a' then false end);
  return new;
end;
$$;

-- As três torres e o fôlego de uma vez.
create or replace function public.duel_record()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  perform public.duel_sweep(me);
  return jsonb_build_object(
    'now', clock_timestamp(),
    'breath', public.ranked_breath_state(me),
    'modes', (
      select jsonb_object_agg(mode, public.ranked_state(me, mode))
      from unnest(array['pushUp', 'sitUp', 'squat']) mode
    )
  );
end;
$$;

create or replace function public.duel_finish(id uuid, reps integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  answer jsonb := public.duel_count($1, $2, true);
  d public.duels;
begin
  if not (answer ->> 'settled')::boolean then
    return answer;
  end if;
  select * into d from public.duels x where x.id = $1;
  return answer || jsonb_build_object(
    'runes', coalesce(case when d.player_a = me
      then d.runes_a else d.runes_b end, 0),
    'stage', case when d.player_a = me then d.stage_a else d.stage_b end,
    'ranked', public.ranked_state(me, d.exercise),
    'breath', public.ranked_breath_state(me)
  );
end;
$$;

-- Peças internas: ninguém chama de fora.
revoke all on function public.ranked_breath_state(uuid, timestamptz)
  from public, anon, authenticated;
revoke all on function public.ranked_state(uuid, text)
  from public, anon, authenticated;
revoke all on function public.ranked_add(uuid, text, boolean)
  from public, anon, authenticated;
