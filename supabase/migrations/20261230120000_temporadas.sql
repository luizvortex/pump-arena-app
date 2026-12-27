-- Temporadas da ranqueada: uma por mês, em cada modo, com classificação e ouro no
-- fim. As torres não voltam ao começo. Antes, a conta do duelo fica mais dura
-- com número impossível: as repetições vêm do celular, e o servidor não confia.
-- Não há tarefa agendada: a temporada que acabou é fechada na próxima chamada.
--
-- Travas: duels, perfis e ranked, como antes; depois a linha da temporada e, por
-- último, as de season_scores, por user_id.

---------------------------------------------------------------- Trapaça

-- Quem mandou um total impossível neste duelo.
alter table public.duels
  add column odd_a boolean not null default false,
  add column odd_b boolean not null default false;

-- O maior total que dá para aceitar: no ritmo dos mais rápidos do mundo em cada
-- exercício, contado do começo e também do último sinal. Assim ninguém fica
-- calado e aparece com tudo de uma vez no fim.
create function public.duel_allowed(
  mode text, before integer, seen timestamptz, starts timestamptz,
  t timestamptz
)
returns integer
language sql
immutable
set search_path = ''
as $$
  select least(
    floor(2 + pace * extract(epoch from
      least(t - starts, interval '60 seconds')))::integer,
    before + 4 + floor(1.5 * pace * extract(epoch from
      greatest(t - greatest(seen, starts), interval '0')))::integer
  )
  from (select case when mode = 'pushUp' then 1.6 else 1.25 end) x (pace)
$$;

create or replace function public.duel_count(id uuid, reps integer, finished boolean)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  t timestamptz;
  d public.duels;
  is_a boolean;
  total integer;
  allowed integer;
  odd boolean := false;
  points integer;
  answer jsonb;
begin
  if me is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  select * into d from public.duels x
  where x.id = duel_count.id and me in (x.player_a, x.player_b)
  for update;
  if not found then
    raise exception 'duelo de outra pessoa' using errcode = 'P0002';
  end if;
  t := clock_timestamp();
  is_a := coalesce(d.player_a = me, false);

  if d.settled_at is null
    and (case when is_a then d.final_a else d.final_b end) is null then
    total := case when is_a then d.reps_a else d.reps_b end;
    -- Só dentro do tempo (com folga para a rede), no ritmo de gente, e nunca
    -- para trás.
    if t between d.starts_at and d.starts_at + interval '65 seconds' then
      allowed := public.duel_allowed(d.exercise, total,
        case when is_a then d.seen_a else d.seen_b end, d.starts_at, t);
      -- Nem com a rede atrasada alguém chega a isto.
      odd := coalesce(duel_count.reps, 0) > allowed + 10;
      total := greatest(total, least(coalesce(duel_count.reps, 0), allowed));
    end if;
    -- Final fora do prazo não vale mais: fecha com o último total informado.
    finished := finished and t < d.starts_at + interval '70 seconds';
    if is_a then
      update public.duels x set
        odd_a = x.odd_a or odd,
        reps_a = total, seen_a = greatest(x.seen_a, t),
        final_a = case when finished then total end
      where x.id = d.id returning x.* into d;
    else
      update public.duels x set
        odd_b = x.odd_b or odd,
        reps_b = total, seen_b = greatest(x.seen_b, t),
        final_b = case when finished then total end
      where x.id = d.id returning x.* into d;
    end if;
  end if;
  d := public.duel_settle(d, t);

  answer := jsonb_build_object(
    'now', t,
    'mine', case when is_a then d.reps_a else d.reps_b end,
    'rival', case when is_a then d.reps_b else d.reps_a end,
    'rival_left', case when is_a
      then d.seen_b = '-infinity' or (d.final_b is null
        and d.seen_b < coalesce(d.settled_at, t) - interval '8 seconds')
      else d.seen_a = '-infinity' or (d.final_a is null
        and d.seen_a < coalesce(d.settled_at, t) - interval '8 seconds') end,
    'settled', d.settled_at is not null
  );
  if d.settled_at is not null then
    select p.rating into points from public.duel_profiles p
    where p.user_id = me;
    answer := answer || jsonb_build_object(
      'outcome', case when d.winner = 'draw' then 'draw'
        when (d.winner = 'a') = is_a then 'win' else 'loss' end,
      'rating', points,
      'change', case when is_a then d.change_a else d.change_b end
    );
  end if;
  return answer;
end;
$$;

---------------------------------------------------------------- Temporadas

-- Só existe depois do primeiro duelo do mês.
create table public.seasons (
  month date primary key check (extract(day from month) = 1),
  closed boolean not null default false
);

create table public.season_scores (
  month date not null references public.seasons (month) on delete cascade,
  exercise text not null check (exercise in ('pushUp', 'sitUp', 'squat')),
  user_id uuid not null references auth.users (id) on delete cascade,
  card jsonb not null,
  points integer not null default 0 check (points >= 0),
  -- Os que valeram.
  duels integer not null default 0,
  -- Quantos já valeram em [day].
  day date not null,
  today integer not null default 0,
  -- Entre iguais, quem chegou antes fica na frente.
  reached_at timestamptz not null,
  -- Duelos com total impossível. Com 3, sai da classificação.
  odd integer not null default 0,
  -- Só depois de fechada.
  place integer,
  gold integer not null default 0,
  primary key (month, exercise, user_id)
);
create index season_scores_user on public.season_scores (user_id);
create index season_scores_rank
  on public.season_scores (month, exercise, points desc);

alter table public.seasons enable row level security;
alter table public.season_scores enable row level security;
revoke all on public.seasons, public.season_scores
  from public, anon, authenticated;

-- O mês em Brasília. A primeira temporada é a de janeiro de 2027.
create function public.season_month(t timestamptz)
returns date
language sql
immutable
set search_path = ''
as $$ select date_trunc('month', t at time zone 'America/Sao_Paulo')::date $$;

create function public.season_start(month date)
returns timestamptz
language sql
immutable
set search_path = ''
as $$ select month::timestamp at time zone 'America/Sao_Paulo' $$;

-- O ouro de quem ficou em [place] com [duels] duelos.
create function public.season_prize(place bigint, duels integer)
returns integer
language sql
immutable
set search_path = ''
as $$
  select case when duels < 10 or place is null then 0
    when place = 1 then 500 when place <= 3 then 300
    when place <= 10 then 200 when place <= 50 then 100 else 50 end
$$;

-- Fecha as temporadas que acabaram. A folga é para o duelo da meia-noite.
create function public.season_close(t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
declare
  due date;
begin
  for due in
    select s.month from public.seasons s
    where not s.closed and public.season_start(
      (s.month + interval '1 month')::date) + interval '3 minutes' <= t
    order by s.month
  loop
    -- Outra chamada pode ter fechado enquanto esta esperava.
    perform 1 from public.seasons s
    where s.month = due and not s.closed for update;
    continue when not found;
    update public.season_scores x
    set place = y.place, gold = public.season_prize(y.place, x.duels)
    from (
      select s.exercise, s.user_id, row_number() over (
        partition by s.exercise
        order by s.points desc, s.duels, s.reached_at, s.user_id) place
      from public.season_scores s where s.month = due and s.odd < 3
    ) y
    where x.month = due and x.exercise = y.exercise and x.user_id = y.user_id;
    update public.seasons s set closed = true where s.month = due;
  end loop;
end;
$$;

create function public.season_gold(who uuid)
returns integer
language sql
stable
set search_path = ''
as $$
  select coalesce(sum(s.gold), 0)::integer
  from public.season_scores s where s.user_id = who
$$;

-- Anota um duelo. Valem os 5 primeiros do dia em cada modo: a classificação não
-- pode premiar quem não descansa. Quem chama já segurou a temporada.
create function public.season_add(
  m date, mode text, who uuid, shown jsonb, delta integer, counts boolean,
  strange boolean, on_day date, t timestamptz
)
returns void
language plpgsql
set search_path = ''
as $$
begin
  insert into public.season_scores
    (month, exercise, user_id, card, day, reached_at)
  values (m, mode, who, shown, on_day, t)
  on conflict (month, exercise, user_id) do nothing;
  update public.season_scores s set
    card = case when public.clan_clean(shown ->> 'name') then shown
      else shown || '{"name": "Caçador"}' end,
    odd = s.odd + strange::integer,
    today = case when s.day = on_day then s.today else 0 end,
    day = on_day
  where s.month = m and s.exercise = mode and s.user_id = who;
  update public.season_scores s set
    reached_at = case when delta > 0 then t else s.reached_at end,
    points = greatest(0, s.points + delta),
    duels = s.duels + 1,
    today = s.today + 1
  where s.month = m and s.exercise = mode and s.user_id = who
    and counts and s.today < 5;
end;
$$;

-- Vitória +30, derrota -20, empate 0, como as runas, a partir de zero no mês.
create function public.season_settle()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  m date := public.season_month(new.starts_at);
  on_day date := public.clan_day(new.starts_at);
  counts boolean;
  side record;
begin
  if m < '2027-01-01' or new.player_a is null or new.player_b is null then
    return null;
  end if;
  insert into public.seasons (month) values (m) on conflict (month) do nothing;
  perform 1 from public.seasons s
  where s.month = m and not s.closed for share;
  if not found then
    return null;
  end if;
  -- Contra a mesma pessoa valem 3 por dia, para dois amigos não combinarem.
  -- E alguém precisa ter feito alguma coisa.
  counts := greatest(new.reps_a, new.reps_b) >= 5 and (
    select count(*) from public.duels d
    where d.exercise = new.exercise and d.settled_at is not null
      and ((d.player_a = new.player_a and d.player_b = new.player_b)
        or (d.player_a = new.player_b and d.player_b = new.player_a))
      and public.clan_day(d.starts_at) = on_day
  ) <= 3;
  for side in
    select * from (values
      (new.player_a, new.card_a, new.odd_a, 'a'),
      (new.player_b, new.card_b, new.odd_b, 'b')
    ) x (who, card, odd, letter) order by x.who
  loop
    perform public.season_add(m, new.exercise, side.who, side.card,
      case new.winner when side.letter then 30 when 'draw' then 0 else -20 end,
      counts, side.odd, on_day, new.settled_at);
  end loop;
  return null;
end;
$$;

create trigger season_settle after update of settled_at on public.duels
  for each row when (old.settled_at is null and new.settled_at is not null)
  execute function public.season_settle();

-- A classificação de [mode] agora: os 50 primeiros, a pessoa e a temporada
-- passada dela.
create function public.season_state(
  who uuid, mode text, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m date := greatest(public.season_month(t), '2027-01-01');
  me public.season_scores;
begin
  if mode is null or mode not in ('pushUp', 'sitUp', 'squat') then
    raise exception 'exercício inválido' using errcode = '22023';
  end if;
  perform public.season_close(t);
  select * into me from public.season_scores s
  where s.month = m and s.exercise = mode and s.user_id = who;
  return (
    with ranking as (
      select s.*, row_number() over (
        order by s.points desc, s.duels, s.reached_at, s.user_id) spot
      from public.season_scores s
      where s.month = m and s.exercise = mode and s.odd < 3
    )
    select jsonb_build_object(
      'number', public.season_number(m),
      'month', extract(month from m)::integer,
      'starts_in_s', public.clan_seconds(public.season_start(m), t),
      'ends_in_s', public.clan_seconds(
        public.season_start((m + interval '1 month')::date), t),
      'players', (select count(*) from ranking),
      'top', coalesce((
        select jsonb_agg(jsonb_build_object('place', r.spot, 'card', r.card,
          'points', r.points, 'me', r.user_id = who) order by r.spot)
        from ranking r where r.spot <= 50
      ), '[]'),
      'place', (select r.spot from ranking r where r.user_id = who),
      'points', coalesce(me.points, 0),
      'duels', coalesce(me.duels, 0),
      'today', case when me.day = public.clan_day(t) then me.today else 0 end,
      'out', coalesce(me.odd >= 3, false),
      'last', (
        select jsonb_build_object('number', public.season_number(s.month),
          'month', extract(month from s.month)::integer,
          'place', s.place, 'points', s.points, 'gold', s.gold)
        from public.season_scores s
        where s.user_id = who and s.exercise = mode and s.place is not null
          and s.month = (m - interval '1 month')::date
      ),
      'gold', public.season_gold(who)
    )
  );
end;
$$;

create function public.season_number(month date)
returns integer
language sql
immutable
set search_path = ''
as $$
  select ((extract(year from month) - 2027) * 12 + extract(month from month))::integer
$$;

---------------------------------------------------------------- Para o app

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
  perform public.season_close(clock_timestamp());
  return jsonb_build_object(
    'now', clock_timestamp(),
    'season_gold', public.season_gold(me),
    'breath', public.ranked_breath_state(me),
    'modes', (
      select jsonb_object_agg(mode, public.ranked_state(me, mode))
      from unnest(array['pushUp', 'sitUp', 'squat']) mode
    )
  );
end;
$$;

create function public.season(mode text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  return public.season_state(auth.uid(), $1);
end;
$$;

revoke all on function public.duel_allowed(text, integer, timestamptz,
  timestamptz, timestamptz) from public, anon, authenticated;
do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as sig from pg_catalog.pg_proc p
    where p.pronamespace = 'public'::regnamespace and p.proname like 'season%'
  loop
    execute format('revoke all on function %s from public, anon, authenticated',
      f.sig);
  end loop;
end $$;
grant execute on function public.season(text) to authenticated;
