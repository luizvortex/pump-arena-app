-- Torre ranqueada: runas, cota de saúde e prêmios. Todo duelo online vale.
-- As regras são as mesmas de lib/features/ranked/domain/ranked.dart, mas quem
-- calcula é só o servidor.

create table public.ranked (
  user_id uuid primary key references auth.users (id) on delete cascade,
  runes integer not null default 0 check (runes between 0 and 2000),
  -- Maior marca já alcançada: prêmio recebido não volta atrás.
  best integer not null default 0 check (best between runes and 2000)
);

-- Duelos valendo em cada dia, no horário de Brasília.
create table public.ranked_days (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  duels integer not null default 0,
  primary key (user_id, day)
);

-- Quanto mudou em cada duelo, e a etapa (1 a 50) alcançada pela primeira vez.
alter table public.duels
  add column runes_a integer,
  add column runes_b integer,
  add column stage_a integer,
  add column stage_b integer;

alter table public.ranked enable row level security;
alter table public.ranked_days enable row level security;
revoke all on public.ranked, public.ranked_days
  from public, anon, authenticated;

-- Runas, prêmios e quanto resta da cota de [who] no instante [t].
create function public.ranked_state(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  today date := (t at time zone 'America/Sao_Paulo')::date;
  r public.ranked;
  played integer;
  days integer;
  stages integer;
begin
  select * into r from public.ranked x where x.user_id = who;
  -- A semana começa na segunda.
  select coalesce(sum(x.duels) filter (where x.day = today), 0), count(*)
  into played, days
  from public.ranked_days x
  where x.user_id = who
    and x.day between date_trunc('week', today::timestamp)::date and today;
  stages := coalesce(r.best, 0) / 40;
  return jsonb_build_object(
    'runes', coalesce(r.runes, 0),
    'best', coalesce(r.best, 0),
    'today', played,
    'days', days,
    -- 5 duelos por dia, em até 5 dias por semana.
    'left', case when played = 0 and days >= 5 then 0
      else greatest(0, 5 - played) end,
    -- Em cada andar, a etapa 1 dá 50 de ouro e a 4 dá 100.
    'gold', 50 * ((stages + 4) / 5) + 100 * ((stages + 1) / 5)
  );
end;
$$;

create function public.ranked_check(who uuid)
returns void
language plpgsql
set search_path = ''
as $$
begin
  if (public.ranked_state(who) ->> 'left')::integer = 0 then
    raise exception 'cota de duelos' using errcode = 'PA001';
  end if;
end;
$$;

-- Sem cota não se entra na fila.
create function public.ranked_queue()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  perform public.ranked_check(new.user_id);
  return new;
end;
$$;

create trigger ranked_queue before insert on public.duel_queue
  for each row execute function public.ranked_queue();

-- Duelo combinado gasta a cota dos dois. Em duel_find, player_b é quem chamou;
-- player_a já foi conferido ao entrar na fila.
create function public.ranked_start()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  perform public.ranked_check(new.player_b);
  insert into public.ranked (user_id)
  values (new.player_a), (new.player_b)
  on conflict (user_id) do nothing;
  insert into public.ranked_days as x (user_id, day, duels)
  select who, (clock_timestamp() at time zone 'America/Sao_Paulo')::date, 1
  from unnest(array[new.player_a, new.player_b]) who
  on conflict (user_id, day) do update set duels = x.duels + 1;
  return null;
end;
$$;

create trigger ranked_start after insert on public.duels
  for each row execute function public.ranked_start();

-- Soma [delta] às runas de [who] sem cair de andar nem passar do topo.
create function public.ranked_add(
  who uuid, delta integer, out change integer, out stage integer
)
language plpgsql
set search_path = ''
as $$
declare
  r public.ranked;
  after integer;
begin
  select * into r from public.ranked x where x.user_id = who for update;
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
  update public.ranked x set runes = after, best = greatest(x.best, after)
  where x.user_id = who;
end;
$$;

-- Ao fechar o duelo: vitória +30, derrota -20, empate 0.
create function public.ranked_settle()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- Sempre na mesma ordem, para dois fechamentos não travarem um ao outro.
  perform 1 from public.ranked x
  where x.user_id in (new.player_a, new.player_b)
  order by x.user_id for update;
  select change, stage into new.runes_a, new.stage_a
  from public.ranked_add(new.player_a,
    case new.winner when 'a' then 30 when 'b' then -20 else 0 end);
  select change, stage into new.runes_b, new.stage_b
  from public.ranked_add(new.player_b,
    case new.winner when 'b' then 30 when 'a' then -20 else 0 end);
  return new;
end;
$$;

create trigger ranked_settle before update of settled_at on public.duels
  for each row when (old.settled_at is null and new.settled_at is not null)
  execute function public.ranked_settle();

-- As mesmas de antes, agora com a ranqueada junto.
create or replace function public.duel_record()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  p public.duel_profiles;
begin
  if me is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  perform public.duel_sweep(me);
  select * into p from public.duel_profiles x where x.user_id = me;
  return jsonb_build_object(
    'now', clock_timestamp(),
    'rating', coalesce(p.rating, 1000),
    'wins', coalesce(p.wins, 0),
    'losses', coalesce(p.losses, 0),
    'draws', coalesce(p.draws, 0),
    'ranked', public.ranked_state(me)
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
    'ranked', public.ranked_state(me)
  );
end;
$$;

-- Peças internas: ninguém chama de fora.
revoke all on function public.ranked_state(uuid, timestamptz)
  from public, anon, authenticated;
revoke all on function public.ranked_check(uuid)
  from public, anon, authenticated;
revoke all on function public.ranked_queue() from public, anon, authenticated;
revoke all on function public.ranked_start() from public, anon, authenticated;
revoke all on function public.ranked_add(uuid, integer)
  from public, anon, authenticated;
revoke all on function public.ranked_settle() from public, anon, authenticated;
