-- Duelo ao vivo, um contra um: 60 segundos, quem fizer mais repetições vence.
-- O app só fala com as funções duel_*; as tabelas ficam fechadas.
-- Toda resposta leva "now", para o app acertar o relógio dele.

create table public.duel_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  rating integer not null default 1000 check (rating >= 0),
  wins integer not null default 0,
  losses integer not null default 0,
  draws integer not null default 0
);

-- Quem está procurando rival agora.
create table public.duel_queue (
  user_id uuid primary key references auth.users (id) on delete cascade,
  exercise text not null check (exercise in ('pushUp', 'sitUp', 'squat')),
  card jsonb not null,
  rating integer not null,
  since timestamptz not null,
  seen_at timestamptz not null
);

-- Conta apagada vira nulo: o duelo continua no histórico do rival.
create table public.duels (
  id uuid primary key default gen_random_uuid(),
  exercise text not null check (exercise in ('pushUp', 'sitUp', 'squat')),
  player_a uuid references auth.users (id) on delete set null,
  player_b uuid references auth.users (id) on delete set null,
  card_a jsonb not null,
  card_b jsonb not null,
  rating_a integer not null,
  rating_b integer not null,
  starts_at timestamptz not null,
  reps_a integer not null default 0,
  reps_b integer not null default 0,
  -- Último sinal de cada um. '-infinity' é de quem desistiu.
  seen_a timestamptz not null,
  seen_b timestamptz not null,
  final_a integer,
  final_b integer,
  settled_at timestamptz,
  winner text check (winner in ('a', 'b', 'draw')),
  change_a integer,
  change_b integer,
  check (player_a <> player_b)
);

create index duels_player_a on public.duels (player_a);
create index duels_player_b on public.duels (player_b);

alter table public.duel_profiles enable row level security;
alter table public.duel_queue enable row level security;
alter table public.duels enable row level security;
revoke all on public.duel_profiles, public.duel_queue, public.duels
  from public, anon, authenticated;

-- Quem apaga a conta some do duelo: nome e aparência não ficam guardados, e o
-- rival não espera por ele.
create function public.duel_forget()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.player_a is null and old.player_a is not null then
    new.card_a := '{}';
    if new.settled_at is null then
      new.final_a := coalesce(new.final_a, new.reps_a);
      new.seen_a := '-infinity';
    end if;
  end if;
  if new.player_b is null and old.player_b is not null then
    new.card_b := '{}';
    if new.settled_at is null then
      new.final_b := coalesce(new.final_b, new.reps_b);
      new.seen_b := '-infinity';
    end if;
  end if;
  return new;
end;
$$;

create trigger duel_forget before update of player_a, player_b on public.duels
  for each row execute function public.duel_forget();

-- Só o que o rival pode ver, no tamanho certo.
create function public.duel_card(card jsonb)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  shown text;
begin
  if card is null or jsonb_typeof(card) <> 'object'
    or octet_length(card::text) >= 4096 then
    raise exception 'cartão inválido' using errcode = '22023';
  end if;
  if jsonb_typeof(card -> 'name') = 'string' then
    shown := regexp_replace(card ->> 'name', '[[:cntrl:][:space:]]+', ' ', 'g');
    shown := btrim(left(btrim(shown), 16));
  end if;
  return jsonb_build_object(
    'name', coalesce(nullif(shown, ''), 'Caçador'),
    'avatar', case when jsonb_typeof(card -> 'avatar') = 'object'
      then card -> 'avatar' else '{}' end,
    'class', case when jsonb_typeof(card -> 'class') = 'string'
      then left(card ->> 'class', 20) else '' end
  );
end;
$$;

-- Fecha o duelo se os dois terminaram ou o prazo acabou, uma única vez.
-- Quem chama já segurou a linha com "for update".
create function public.duel_settle(d public.duels, t timestamptz)
returns public.duels
language plpgsql
set search_path = ''
as $$
declare
  score double precision;
  delta integer;
  who record;
begin
  if d.settled_at is not null or (
    (d.final_a is null or d.final_b is null)
    and t < d.starts_at + interval '70 seconds'
  ) then
    return d;
  end if;
  -- De quem não terminou, vale o último total informado.
  d.reps_a := coalesce(d.final_a, d.reps_a);
  d.reps_b := coalesce(d.final_b, d.reps_b);
  d.winner := case when d.reps_a > d.reps_b then 'a'
    when d.reps_b > d.reps_a then 'b' else 'draw' end;
  score := case d.winner when 'a' then 1 when 'b' then 0 else 0.5 end;
  delta := round(32 * (score
    - 1 / (1 + power(10::double precision, (d.rating_b - d.rating_a) / 400.0))));
  d.change_a := delta;
  d.change_b := -delta;
  -- Sempre na mesma ordem, para dois fechamentos não travarem um ao outro.
  for who in
    select p.user_id, p.rating from public.duel_profiles p
    where p.user_id in (d.player_a, d.player_b)
    order by p.user_id for update
  loop
    if who.user_id = d.player_a then
      d.change_a := greatest(d.change_a, -who.rating);
    else
      d.change_b := greatest(d.change_b, -who.rating);
    end if;
  end loop;
  update public.duel_profiles p set
    rating = p.rating
      + case when p.user_id = d.player_a then d.change_a else d.change_b end,
    wins = p.wins + (d.winner = case when p.user_id = d.player_a
      then 'a' else 'b' end)::integer,
    losses = p.losses + (d.winner = case when p.user_id = d.player_a
      then 'b' else 'a' end)::integer,
    draws = p.draws + (d.winner = 'draw')::integer
  where p.user_id in (d.player_a, d.player_b);
  update public.duels x set
    reps_a = d.reps_a, reps_b = d.reps_b, settled_at = t, winner = d.winner,
    change_a = d.change_a, change_b = d.change_b
  where x.id = d.id
  returning x.* into d;
  return d;
end;
$$;

-- [me] desiste do duelo: vale o que já tinha feito.
create function public.duel_quit(d public.duels, me uuid, t timestamptz)
returns public.duels
language plpgsql
set search_path = ''
as $$
begin
  if d.player_a = me then
    update public.duels x set final_a = x.reps_a, seen_a = '-infinity'
    where x.id = d.id returning x.* into d;
  else
    update public.duels x set final_b = x.reps_b, seen_b = '-infinity'
    where x.id = d.id returning x.* into d;
  end if;
  return public.duel_settle(d, t);
end;
$$;

-- Segura os duelos abertos de [me] e fecha os vencidos: se os dois sumiram,
-- ninguém mais chamaria duel_finish.
create function public.duel_sweep(me uuid)
returns void
language plpgsql
set search_path = ''
as $$
declare
  d public.duels;
begin
  -- Segura todos antes de mexer em pontos, para não travar com o rival.
  perform 1 from public.duels x
  where me in (x.player_a, x.player_b) and x.settled_at is null
  order by x.id for update;
  for d in
    select * from public.duels x
    where me in (x.player_a, x.player_b) and x.settled_at is null
    order by x.id
  loop
    perform public.duel_settle(d, clock_timestamp());
  end loop;
end;
$$;

create function public.duel_record()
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
    'draws', coalesce(p.draws, 0)
  );
end;
$$;

-- Procura rival. O app repete a chamada enquanto espera: é ela que mantém a
-- pessoa na fila. "duel" vem nulo até achar alguém.
create function public.duel_find(exercise text, card jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  t timestamptz;
  mine jsonb;
  points integer;
  rival public.duel_queue;
  d public.duels;
begin
  if me is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  if duel_find.exercise is null
    or duel_find.exercise not in ('pushUp', 'sitUp', 'squat') then
    raise exception 'exercício inválido' using errcode = '22023';
  end if;
  mine := public.duel_card(duel_find.card);

  -- Um de cada vez: ninguém é combinado com dois rivais ao mesmo tempo.
  perform pg_advisory_xact_lock(hashtextextended('pump_arena.duel_queue', 0));
  perform public.duel_sweep(me);
  t := clock_timestamp();

  select * into d from public.duels x
  where x.settled_at is null and (
    (x.player_a = me and x.final_a is null)
    or (x.player_b = me and x.final_b is null)
  )
  limit 1;
  if found then
    if d.exercise = duel_find.exercise
      and t < d.starts_at + interval '5 seconds' then
      -- Combinado na chamada do rival, ou a resposta anterior se perdeu.
      null;
    elsif d.starts_at <= t
      and (case when d.player_a = me then d.seen_a else d.seen_b end)
        >= t - interval '8 seconds' then
      -- Ainda está duelando; não entra na fila.
      return jsonb_build_object('now', t, 'duel', null);
    else
      -- Voltou a procurar sem terminar: largou o anterior.
      perform public.duel_quit(d, me, t);
      d := null;
    end if;
  end if;

  if d.id is null then
    insert into public.duel_profiles (user_id) values (me)
    on conflict (user_id) do nothing;
    select p.rating into points from public.duel_profiles p
    where p.user_id = me;

    select * into rival from public.duel_queue q
    where q.exercise = duel_find.exercise
      and q.user_id <> me
      and q.seen_at > t - interval '5 seconds'
    order by abs(q.rating - points), q.since
    limit 1
    for update skip locked;

    if found then
      begin
        insert into public.duels (
          exercise, player_a, player_b, card_a, card_b, rating_a, rating_b,
          starts_at, seen_a, seen_b
        ) values (
          rival.exercise, rival.user_id, me, rival.card, mine,
          rival.rating, points, t + interval '6 seconds',
          t + interval '6 seconds', t + interval '6 seconds'
        ) returning * into d;
        delete from public.duel_queue q where q.user_id in (me, rival.user_id);
      exception when foreign_key_violation then
        -- O rival apagou a conta neste instante.
        d := null;
      end;
    end if;
  end if;

  if d.id is null then
    insert into public.duel_queue as q
      (user_id, exercise, card, rating, since, seen_at)
    values (me, duel_find.exercise, mine, points, t, t)
    on conflict (user_id) do update set
      exercise = excluded.exercise, card = excluded.card,
      rating = excluded.rating, seen_at = excluded.seen_at,
      since = case when q.exercise = excluded.exercise
        and q.seen_at > excluded.seen_at - interval '5 seconds'
        then q.since else excluded.since end;
    return jsonb_build_object('now', t, 'duel', null);
  end if;

  return jsonb_build_object('now', t, 'duel', jsonb_build_object(
    'id', d.id,
    'exercise', d.exercise,
    'starts_at', d.starts_at,
    'me', case when d.player_a = me
      then jsonb_build_object('card', d.card_a, 'rating', d.rating_a)
      else jsonb_build_object('card', d.card_b, 'rating', d.rating_b) end,
    'rival', case when d.player_a = me
      then jsonb_build_object('card', d.card_b, 'rating', d.rating_b)
      else jsonb_build_object('card', d.card_a, 'rating', d.rating_a) end
  ));
end;
$$;

-- Sai da fila. Se um rival chegou no mesmo instante, conta como desistência:
-- ele é avisado e não fica esperando.
create function public.duel_leave()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  t timestamptz;
  d public.duels;
begin
  if me is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('pump_arena.duel_queue', 0));
  delete from public.duel_queue q where q.user_id = me;
  perform public.duel_sweep(me);
  t := clock_timestamp();
  select * into d from public.duels x
  where x.settled_at is null and x.starts_at > t and (
    (x.player_a = me and x.final_a is null)
    or (x.player_b = me and x.final_b is null)
  )
  limit 1;
  if found then
    perform public.duel_quit(d, me, t);
  end if;
  return jsonb_build_object('now', t);
end;
$$;

-- Anota o total de quem chama, sem confiar nele, e devolve o placar.
create function public.duel_count(id uuid, reps integer, finished boolean)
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
      total := greatest(total, least(
        coalesce(duel_count.reps, 0),
        120,
        floor(2 + 2 * extract(epoch from
          least(t - d.starts_at, interval '60 seconds')))::integer
      ));
    end if;
    -- Final fora do prazo não vale mais: fecha com o último total informado.
    finished := finished and t < d.starts_at + interval '70 seconds';
    if is_a then
      update public.duels x set
        reps_a = total, seen_a = greatest(x.seen_a, t),
        final_a = case when finished then total end
      where x.id = d.id returning x.* into d;
    else
      update public.duels x set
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

-- Total até agora. O app chama de tempos em tempos, mesmo sem repetição nova.
create function public.duel_report(id uuid, reps integer)
returns jsonb
language sql
security definer
set search_path = ''
as $$ select public.duel_count($1, $2, false) $$;

-- Total final. "settled" fica falso até o rival terminar ou o prazo acabar;
-- repetir a chamada devolve sempre o mesmo resultado.
create function public.duel_finish(id uuid, reps integer)
returns jsonb
language sql
security definer
set search_path = ''
as $$ select public.duel_count($1, $2, true) $$;

-- Peças internas: ninguém chama de fora.
revoke all on function public.duel_forget() from public, anon, authenticated;
revoke all on function public.duel_card(jsonb) from public, anon, authenticated;
revoke all on function public.duel_settle(public.duels, timestamptz)
  from public, anon, authenticated;
revoke all on function public.duel_quit(public.duels, uuid, timestamptz)
  from public, anon, authenticated;
revoke all on function public.duel_sweep(uuid) from public, anon, authenticated;
revoke all on function public.duel_count(uuid, integer, boolean)
  from public, anon, authenticated;

revoke all on function public.duel_record() from public, anon;
revoke all on function public.duel_find(text, jsonb) from public, anon;
revoke all on function public.duel_leave() from public, anon;
revoke all on function public.duel_report(uuid, integer) from public, anon;
revoke all on function public.duel_finish(uuid, integer) from public, anon;
grant execute on function public.duel_record() to authenticated;
grant execute on function public.duel_find(text, jsonb) to authenticated;
grant execute on function public.duel_leave() to authenticated;
grant execute on function public.duel_report(uuid, integer) to authenticated;
grant execute on function public.duel_finish(uuid, integer) to authenticated;
