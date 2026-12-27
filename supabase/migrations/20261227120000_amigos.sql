-- Amigos e salas: a pessoa adiciona pelo código, convida para uma sala de 1x1 ou
-- 2x2 e cada um joga no próprio celular. É amistoso: não vale runas nem gasta
-- fôlego, para dois amigos não combinarem resultado.
-- O app só fala com as funções friend_* e room_*; as tabelas ficam fechadas.
-- Não há tarefa agendada: o que vence é resolvido na próxima chamada.
--
-- Travas, sempre nesta ordem: 1. friend_people, por user_id; 2. a das salas
-- (pg_advisory_xact_lock), só para quem entra ou sai; 3. a linha da sala;
-- 4. os lugares. Apagar a conta mexe nos lugares sem segurar a sala.

create table public.friend_people (
  user_id uuid primary key references auth.users (id) on delete cascade,
  -- Sem o "#".
  code text not null unique check (code ~ '^[2-9A-HJ-NP-Z]{6}$'),
  card jsonb not null,
  seen_at timestamptz not null
);

-- Pedido ou amizade: uma linha por par.
create table public.friend_links (
  id uuid primary key default gen_random_uuid(),
  low uuid not null
    references public.friend_people (user_id) on delete cascade,
  high uuid not null
    references public.friend_people (user_id) on delete cascade,
  -- Quem pediu.
  sender uuid not null,
  at timestamptz not null,
  accepted boolean not null default false,
  check (low < high and sender in (low, high)),
  unique (low, high)
);
create index friend_links_high on public.friend_links (high);

create table public.friend_blocks (
  user_id uuid not null
    references public.friend_people (user_id) on delete cascade,
  target uuid not null
    references public.friend_people (user_id) on delete cascade,
  primary key (user_id, target)
);
create index friend_blocks_target on public.friend_blocks (target);

create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[2-9A-HJ-NP-Z]{6}$'),
  size integer not null check (size in (2, 4)),
  exercise text not null check (exercise in ('pushUp', 'sitUp', 'squat')),
  -- Conta as partidas: a sala continua aberta para a revanche.
  round integer not null default 0,
  -- Nulo enquanto os lugares não estão prontos.
  starts_at timestamptz,
  -- Da última partida, sem nome nem aparência: {round, reps, winner}.
  result jsonb,
  touched_at timestamptz not null
);
create index rooms_touched on public.rooms (touched_at);

-- Lugar par joga no time 0 e ímpar no time 1.
create table public.room_seats (
  room_id uuid not null references public.rooms (id) on delete cascade,
  seat integer not null check (seat between 0 and 3),
  user_id uuid references auth.users (id) on delete set null,
  card jsonb not null,
  joined_at timestamptz not null,
  seen_at timestamptz not null,
  ready boolean not null default false,
  reps integer not null default 0,
  final integer,
  -- Saiu no meio: o lugar fica até a partida acabar.
  gone boolean not null default false,
  primary key (room_id, seat)
);
-- Uma sala por vez.
create unique index room_seats_user on public.room_seats (user_id)
  where not gone;
create index room_seats_past on public.room_seats (user_id);

create table public.room_invites (
  room_id uuid not null references public.rooms (id) on delete cascade,
  user_id uuid not null
    references public.friend_people (user_id) on delete cascade,
  sender uuid not null
    references public.friend_people (user_id) on delete cascade,
  at timestamptz not null,
  primary key (room_id, user_id)
);
create index room_invites_user on public.room_invites (user_id);
create index room_invites_sender on public.room_invites (sender);

alter table public.friend_people enable row level security;
alter table public.friend_links enable row level security;
alter table public.friend_blocks enable row level security;
alter table public.rooms enable row level security;
alter table public.room_seats enable row level security;
alter table public.room_invites enable row level security;
revoke all on public.friend_people, public.friend_links, public.friend_blocks,
  public.rooms, public.room_seats, public.room_invites
  from public, anon, authenticated;

---------------------------------------------------------------- Ajudantes

create function public.friend_me()
returns uuid
language plpgsql
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  return auth.uid();
end;
$$;

-- Recusa pela regra do jogo; o app traduz o código.
create function public.friend_refuse(code text)
returns void
language plpgsql
set search_path = ''
as $$
begin
  raise exception using errcode = 'PF001', message = code;
end;
$$;

-- Sem as letras que se confundem: 0, 1, I e O.
create function public.friend_code()
returns text
language sql
volatile
set search_path = ''
as $$
  select string_agg(substr('23456789ABCDEFGHJKLMNPQRSTUVWXYZ',
    1 + floor(random() * 32)::integer, 1), '')
  from generate_series(1, 6)
$$;

-- Como a pessoa digita: com "#", espaço ou em minúsculas.
create function public.friend_typed(code text)
returns text
language sql
immutable
set search_path = ''
as $$ select upper(regexp_replace(coalesce(code, ''), '[^0-9A-Za-z]', '', 'g')) $$;

-- Guarda a aparência de [who], criando o código na primeira vez.
create function public.friend_person(who uuid, card jsonb, t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
begin
  card := public.duel_card(card);
  loop
    update public.friend_people p set card = $2, seen_at = t
    where p.user_id = who;
    exit when found;
    insert into public.friend_people (user_id, code, card, seen_at)
    values (who, public.friend_code(), $2, t)
    on conflict do nothing;
  end loop;
end;
$$;

create function public.friend_blocked(x uuid, y uuid)
returns boolean
language sql
stable
set search_path = ''
as $$
  select exists (
    select from public.friend_blocks b
    where (b.user_id = x and b.target = y) or (b.user_id = y and b.target = x)
  )
$$;

---------------------------------------------------------------- Amigos

-- Tudo o que a tela de amigos mostra.
create function public.friend_home_at(
  who uuid, card jsonb, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
begin
  perform public.friend_person(who, card, t);
  return (
    with others as (
      select l.id, l.accepted, l.sender = who as sent, l.at, p.card,
        p.seen_at > t - interval '40 seconds' as online,
        exists (
          select from public.room_seats s join public.rooms r on r.id = s.room_id
          where s.user_id = p.user_id and not s.gone
            and r.starts_at > t - interval '70 seconds'
        ) as playing
      from public.friend_links l
      join public.friend_people p
        on p.user_id = case when l.low = who then l.high else l.low end
      where who in (l.low, l.high)
    )
    select jsonb_build_object(
      'now', t,
      'code', (select p.code from public.friend_people p where p.user_id = who),
      'friends', coalesce(jsonb_agg(jsonb_build_object('id', o.id,
        'card', o.card, 'online', o.online, 'playing', o.online and o.playing)
        order by o.online desc, lower(o.card ->> 'name'), o.id)
        filter (where o.accepted), '[]'),
      'received', coalesce(jsonb_agg(jsonb_build_object('id', o.id,
        'card', o.card) order by o.at desc)
        filter (where not o.accepted and not o.sent), '[]'),
      'sent', coalesce(jsonb_agg(jsonb_build_object('id', o.id,
        'card', o.card) order by o.at desc)
        filter (where not o.accepted and o.sent), '[]')
    ) from others o
  );
end;
$$;

-- Pede amizade a quem tem [code]. Se a pessoa já tinha pedido, vira amizade.
create function public.friend_add_at(
  who uuid, code text, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  other uuid;
  l public.friend_links;
begin
  select p.user_id into other from public.friend_people p
  where p.code = public.friend_typed($2);
  if other is null then
    perform public.friend_refuse('not_found');
  elsif other = who then
    perform public.friend_refuse('self');
  end if;
  -- Segura os dois, para os limites valerem.
  perform 1 from public.friend_people p where p.user_id in (who, other)
  order by p.user_id for update;
  if exists (select from public.friend_blocks b
    where b.user_id = other and b.target = who) then
    -- Não conta para ninguém que foi bloqueado.
    perform public.friend_refuse('not_found');
  end if;
  -- Quem bloqueou e adiciona de novo mudou de ideia.
  delete from public.friend_blocks b where b.user_id = who and b.target = other;
  select * into l from public.friend_links x
  where x.low = least(who, other) and x.high = greatest(who, other);
  if l.accepted then
    perform public.friend_refuse('already');
  elsif l.id is not null and l.sender = who then
    perform public.friend_refuse('waiting');
  end if;
  if public.friend_count(who) >= 50 then
    perform public.friend_refuse('full');
  elsif public.friend_count(other) >= 50 then
    perform public.friend_refuse('other_full');
  end if;
  if l.id is not null then
    update public.friend_links x set accepted = true, at = t where x.id = l.id;
    return jsonb_build_object('now', t, 'accepted', true);
  end if;
  if (select count(*) from public.friend_links x
    where x.sender = who and not x.accepted) >= 20
    or (select count(*) from public.friend_links x
    where other in (x.low, x.high) and x.sender <> other
      and not x.accepted) >= 50 then
    perform public.friend_refuse('too_many');
  end if;
  insert into public.friend_links (low, high, sender, at)
  values (least(who, other), greatest(who, other), who, t);
  return jsonb_build_object('now', t, 'accepted', false);
end;
$$;

create function public.friend_count(who uuid)
returns bigint
language sql
stable
set search_path = ''
as $$
  select count(*) from public.friend_links l
  where who in (l.low, l.high) and l.accepted
$$;

create function public.friend_answer_at(
  who uuid, id uuid, accept boolean, t timestamptz default clock_timestamp()
)
returns void
language plpgsql
set search_path = ''
as $$
declare
  l public.friend_links;
begin
  select * into l from public.friend_links x where x.id = $2;
  perform 1 from public.friend_people p where p.user_id in (l.low, l.high)
  order by p.user_id for update;
  select * into l from public.friend_links x
  where x.id = $2 and who in (x.low, x.high) and x.sender <> who
    and not x.accepted;
  if not found then
    perform public.friend_refuse('not_found');
  end if;
  if accept is not true then
    delete from public.friend_links x where x.id = l.id;
    return;
  end if;
  if public.friend_count(who) >= 50 then
    perform public.friend_refuse('full');
  elsif public.friend_count(l.sender) >= 50 then
    perform public.friend_refuse('other_full');
  end if;
  update public.friend_links x set accepted = true, at = t where x.id = l.id;
end;
$$;

-- Desfaz a amizade ou cancela o pedido. Com [block], a pessoa também não
-- consegue mais pedir nem entrar em sala onde [who] está.
create function public.friend_remove_at(who uuid, id uuid, block boolean)
returns void
language plpgsql
set search_path = ''
as $$
declare
  l public.friend_links;
  other uuid;
begin
  select * into l from public.friend_links x
  where x.id = $2 and who in (x.low, x.high);
  if not found then
    perform public.friend_refuse('not_found');
  end if;
  other := case when l.low = who then l.high else l.low end;
  perform 1 from public.friend_people p where p.user_id in (who, other)
  order by p.user_id for update;
  delete from public.friend_links x where x.id = l.id;
  delete from public.room_invites i
  where (i.user_id = who and i.sender = other)
    or (i.user_id = other and i.sender = who);
  if block then
    insert into public.friend_blocks (user_id, target) values (who, other)
    on conflict do nothing;
  end if;
end;
$$;

---------------------------------------------------------------- Salas

-- Quem apaga a conta some da sala: o lugar fica vazio de nome até o fim da
-- partida, e os outros não esperam por ele.
create function public.room_forget()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.card := '{}';
  new.gone := true;
  new.final := coalesce(new.final, new.reps);
  return new;
end;
$$;
create trigger room_forget before update of user_id on public.room_seats
  for each row when (new.user_id is null and old.user_id is not null)
  execute function public.room_forget();

create function public.room_lock()
returns void
language sql
set search_path = ''
as $$
  select pg_advisory_xact_lock(hashtextextended('pump_arena.rooms', 0))
$$;

-- Fecha a partida se todos terminaram ou o prazo acabou, uma única vez, e
-- devolve a sala à espera. Quem chama já segurou a linha.
create function public.room_settle(r public.rooms, t timestamptz)
returns public.rooms
language plpgsql
set search_path = ''
as $$
declare
  one integer;
  two integer;
  total jsonb;
begin
  if r.starts_at is null or (t < r.starts_at + interval '70 seconds'
    and exists (select from public.room_seats s
      where s.room_id = r.id and s.final is null)) then
    return r;
  end if;
  select coalesce(sum(coalesce(s.final, s.reps)) filter (where s.seat % 2 = 0), 0),
    coalesce(sum(coalesce(s.final, s.reps)) filter (where s.seat % 2 = 1), 0),
    jsonb_agg(coalesce(s.final, s.reps) order by s.seat)
  into one, two, total
  from public.room_seats s where s.room_id = r.id;
  delete from public.room_seats s where s.room_id = r.id and s.gone;
  update public.room_seats s set ready = false, reps = 0, final = null
  where s.room_id = r.id;
  update public.rooms x set starts_at = null, touched_at = t,
    result = jsonb_build_object('round', x.round, 'reps', total,
      'winner', case when one > two then 0 when two > one then 1 end)
  where x.id = r.id returning x.* into r;
  return r;
end;
$$;

-- A sala de [who], segura e em dia; nula se não está em nenhuma.
create function public.room_hold(who uuid, t timestamptz)
returns public.rooms
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms;
begin
  select x.* into r from public.rooms x
  where x.id = (select s.room_id from public.room_seats s
    where s.user_id = who and not s.gone)
  for update;
  if not found then
    return null;
  end if;
  r := public.room_settle(r, t);
  -- Pode ter saído enquanto esperava a linha.
  if not exists (select from public.room_seats s
    where s.room_id = r.id and s.user_id = who and not s.gone) then
    return null;
  end if;
  return r;
end;
$$;

-- O mesmo, exigindo estar em uma sala que ainda não começou.
create function public.room_waiting(who uuid, t timestamptz)
returns public.rooms
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms := public.room_hold(who, t);
begin
  if r.id is null then
    perform public.friend_refuse('no_room');
  elsif r.starts_at is not null then
    perform public.friend_refuse('playing');
  end if;
  return r;
end;
$$;

-- Quem manda na sala: o mais antigo que ainda está nela.
create function public.room_host(room uuid)
returns uuid
language sql
stable
set search_path = ''
as $$
  select s.user_id from public.room_seats s
  where s.room_id = room and not s.gone order by s.joined_at, s.seat limit 1
$$;

create function public.room_view(r public.rooms, who uuid, t timestamptz)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object('now', t, 'room', case when r.id is null then null
    else jsonb_build_object(
      'id', r.id,
      'code', r.code,
      'size', r.size,
      'exercise', r.exercise,
      'round', r.round,
      'starts_at', r.starts_at,
      'result', r.result,
      'seats', (
        select jsonb_agg(jsonb_build_object(
          'seat', s.seat,
          'card', s.card,
          'me', coalesce(s.user_id = who, false),
          'host', coalesce(s.user_id = public.room_host(r.id), false),
          'ready', s.ready,
          'away', s.gone or s.seen_at < t - interval '12 seconds'
        ) order by s.seat)
        from public.room_seats s where s.room_id = r.id
      ),
      -- Amigos já chamados, pelo número da amizade.
      'invited', coalesce((
        select jsonb_agg(l.id) from public.room_invites i
        join public.friend_links l
          on l.low = least(i.user_id, who) and l.high = greatest(i.user_id, who)
        where i.room_id = r.id and i.user_id <> who
      ), '[]')
    ) end)
$$;

-- [who] deixa a sala em que está. Quem chama já tem room_lock.
create function public.room_quit(who uuid, t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms := public.room_hold(who, t);
begin
  if r.id is null then
    return;
  end if;
  if r.starts_at is null then
    delete from public.room_seats s where s.room_id = r.id and s.user_id = who;
    -- A formação mudou: todos confirmam de novo.
    update public.room_seats s set ready = false where s.room_id = r.id;
  else
    -- No meio da partida, vale o que já tinha feito.
    update public.room_seats s set gone = true, final = coalesce(s.final, s.reps)
    where s.room_id = r.id and s.user_id = who;
    perform public.room_settle(r, t);
  end if;
  delete from public.rooms x where x.id = r.id and not exists (
    select from public.room_seats s where s.room_id = r.id and not s.gone);
end;
$$;

-- Tira da sala à espera quem sumiu: dá tempo de sair do app para mandar o
-- código, e não prende o lugar para sempre.
create function public.room_sweep(r public.rooms, t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
begin
  if r.starts_at is not null then
    return;
  end if;
  delete from public.room_seats s
  where s.room_id = r.id and s.seen_at < t - interval '3 minutes';
  if found then
    update public.room_seats s set ready = false where s.room_id = r.id;
  end if;
end;
$$;

create function public.room_open_at(
  who uuid, size integer, exercise text, card jsonb,
  t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms;
begin
  if size is null or size not in (2, 4) or exercise is null
    or exercise not in ('pushUp', 'sitUp', 'squat') then
    raise exception 'sala inválida' using errcode = '22023';
  end if;
  perform public.friend_person(who, card, t);
  perform public.room_lock();
  perform public.room_quit(who, t);
  -- Cada sala nova leva embora as esquecidas.
  delete from public.rooms x where x.id in (
    select y.id from public.rooms y
    where y.touched_at < t - interval '30 minutes'
    limit 20 for update skip locked
  );
  while r.id is null loop
    insert into public.rooms (code, size, exercise, touched_at)
    values (public.friend_code(), $2, $3, t)
    on conflict (code) do nothing returning * into r;
  end loop;
  insert into public.room_seats (room_id, seat, user_id, card, joined_at, seen_at)
  values (r.id, 0, who, public.duel_card(card), t, t);
  return public.room_view(r, who, t);
end;
$$;

-- Entra com o código que o amigo mandou, ou pelo convite [invite].
create function public.room_join_at(
  who uuid, code text, invite uuid, card jsonb,
  t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms;
  free integer;
begin
  perform public.friend_person(who, card, t);
  perform public.room_lock();
  select x.* into r from public.rooms x
  where (invite is null and x.code = public.friend_typed($2))
    or (x.id = invite and exists (select from public.room_invites i
      where i.room_id = x.id and i.user_id = who))
  for update;
  if not found or exists (select from public.room_seats s
    where s.room_id = r.id and public.friend_blocked(who, s.user_id)) then
    perform public.friend_refuse('no_room');
  end if;
  r := public.room_settle(r, t);
  if exists (select from public.room_seats s
    where s.room_id = r.id and s.user_id = who and not s.gone) then
    return public.room_view(r, who, t);
  end if;
  perform public.room_sweep(r, t);
  if r.starts_at is not null then
    perform public.friend_refuse('playing');
  end if;
  -- Primeiro o lado com menos gente; em caso de igualdade, o do lugar menor.
  select n into free from generate_series(0, r.size - 1) n
  where not exists (select from public.room_seats s
    where s.room_id = r.id and s.seat = n)
  order by (select count(*) from public.room_seats s
    where s.room_id = r.id and s.seat % 2 = n % 2), n
  limit 1;
  if free is null then
    perform public.friend_refuse('room_full');
  end if;
  perform public.room_quit(who, t);
  insert into public.room_seats (room_id, seat, user_id, card, joined_at, seen_at)
  values (r.id, free, who, public.duel_card(card), t, t);
  delete from public.room_invites i where i.room_id = r.id and i.user_id = who;
  update public.rooms x set touched_at = t where x.id = r.id;
  return public.room_view(r, who, t);
end;
$$;

-- A sala agora. O app repete a chamada enquanto a pessoa está nela.
create function public.room_state_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms := public.room_hold(who, t);
begin
  if r.id is null then
    return jsonb_build_object('now', t, 'room', null);
  end if;
  update public.room_seats s set seen_at = greatest(s.seen_at, t)
  where s.room_id = r.id and s.user_id = who;
  update public.friend_people p set seen_at = t where p.user_id = who;
  update public.rooms x set touched_at = t where x.id = r.id;
  perform public.room_sweep(r, t);
  return public.room_view(r, who, t);
end;
$$;

create function public.room_leave_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns void
language plpgsql
set search_path = ''
as $$
begin
  perform public.room_lock();
  perform public.room_quit(who, t);
end;
$$;

-- Chama um amigo, pelo número da amizade.
create function public.room_invite_at(
  who uuid, friend uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms := public.room_waiting(who, t);
  other uuid;
begin
  select case when l.low = who then l.high else l.low end into other
  from public.friend_links l
  where l.id = friend and who in (l.low, l.high) and l.accepted;
  if other is null then
    perform public.friend_refuse('not_found');
  end if;
  insert into public.room_invites as i (room_id, user_id, sender, at)
  values (r.id, other, who, t)
  on conflict (room_id, user_id) do update set sender = who, at = t;
  return public.room_view(r, who, t);
end;
$$;

-- Troca para um lugar vazio, para escolher de que lado jogar.
create function public.room_move_at(
  who uuid, seat integer, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms := public.room_waiting(who, t);
begin
  if $2 is null or $2 not between 0 and r.size - 1 then
    raise exception 'lugar inválido' using errcode = '22023';
  elsif exists (select from public.room_seats s
    where s.room_id = r.id and s.seat = $2 and s.user_id <> who) then
    perform public.friend_refuse('taken');
  end if;
  update public.room_seats s set seat = $2
  where s.room_id = r.id and s.user_id = who;
  update public.room_seats s set ready = false where s.room_id = r.id;
  return public.room_view(r, who, t);
end;
$$;

-- Só quem manda na sala: troca o exercício ou tira alguém. Nulo não muda.
create function public.room_rule_at(
  who uuid, exercise text, kick integer,
  t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms := public.room_waiting(who, t);
begin
  if public.room_host(r.id) <> who then
    perform public.friend_refuse('forbidden');
  elsif exercise not in ('pushUp', 'sitUp', 'squat') then
    raise exception 'exercício inválido' using errcode = '22023';
  end if;
  update public.rooms x set exercise = coalesce($2, x.exercise)
  where x.id = r.id returning x.* into r;
  delete from public.room_seats s
  where s.room_id = r.id and s.seat = kick and s.user_id <> who;
  update public.room_seats s set ready = false where s.room_id = r.id;
  return public.room_view(r, who, t);
end;
$$;

-- Pronto ou não. Com todos os lugares cheios, prontos e presentes, a partida é
-- marcada para daqui a 10 segundos, o tempo de apoiar o celular.
create function public.room_ready_at(
  who uuid, ready boolean, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms := public.room_hold(who, t);
begin
  if r.id is null then
    perform public.friend_refuse('no_room');
  elsif r.starts_at is not null then
    -- Os outros confirmaram no mesmo instante, ou a resposta se perdeu.
    return public.room_view(r, who, t);
  end if;
  update public.room_seats s set ready = coalesce($2, false), seen_at = t
  where s.room_id = r.id and s.user_id = who;
  update public.room_seats s set ready = false
  where s.room_id = r.id and s.seen_at < t - interval '12 seconds';
  if (select count(*) from public.room_seats s
    where s.room_id = r.id and s.ready) = r.size then
    update public.rooms x set round = x.round + 1, touched_at = t,
      starts_at = t + interval '10 seconds'
    where x.id = r.id returning x.* into r;
    update public.room_seats s set reps = 0, final = null, seen_at = r.starts_at
    where s.room_id = r.id;
    delete from public.room_invites i where i.room_id = r.id;
  end if;
  return public.room_view(r, who, t);
end;
$$;

-- Anota o total de quem chama, sem confiar nele, e devolve o placar por lugar.
create function public.room_count_at(
  who uuid, id uuid, round integer, reps integer, finished boolean,
  t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms;
begin
  select x.* into r from public.rooms x where x.id = $2 for update;
  if r.id is null or not exists (select from public.room_seats s
    where s.room_id = r.id and s.user_id = who) then
    perform public.friend_refuse('no_room');
  end if;
  -- Primeiro anota: um final que chega depois do prazo não vale mais.
  if r.round = $3 and r.starts_at is not null
    and t < r.starts_at + interval '70 seconds' then
    -- Só dentro do tempo (com folga para a rede), no ritmo de gente, e nunca
    -- para trás.
    update public.room_seats s set
      seen_at = greatest(s.seen_at, t),
      reps = case when t between r.starts_at and r.starts_at + interval '65 seconds'
        then greatest(s.reps, least(coalesce($4, 0), 120, floor(2 + 2 * extract(
          epoch from least(t - r.starts_at, interval '60 seconds')))::integer))
        else s.reps end
    where s.room_id = r.id and s.user_id = who and s.final is null;
    if finished and t >= r.starts_at + interval '55 seconds' then
      update public.room_seats s set final = s.reps
      where s.room_id = r.id and s.user_id = who and s.final is null;
    end if;
  end if;
  r := public.room_settle(r, t);
  if r.starts_at is null or r.round <> $3 then
    if (r.result ->> 'round')::integer is distinct from $3 then
      perform public.friend_refuse('no_room');
    end if;
    return jsonb_build_object('now', t, 'settled', true,
      'reps', r.result -> 'reps', 'winner', r.result -> 'winner');
  end if;
  return (
    select jsonb_build_object('now', t, 'settled', false,
      'reps', jsonb_agg(s.reps order by s.seat),
      'left', jsonb_agg(s.gone or (s.final is null
        and s.seen_at < t - interval '8 seconds') order by s.seat))
    from public.room_seats s where s.room_id = r.id
  );
end;
$$;

-- Leve, para o app chamar de tempos em tempos em qualquer tela: diz que a
-- pessoa está por perto e traz convites e pedidos.
create function public.friend_pulse_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
begin
  update public.friend_people p set seen_at = t where p.user_id = who;
  return jsonb_build_object(
    'now', t,
    'requests', (select count(*) from public.friend_links l
      where who in (l.low, l.high) and l.sender <> who and not l.accepted),
    'online', (select count(*) from public.friend_links l
      join public.friend_people p
        on p.user_id = case when l.low = who then l.high else l.low end
      where who in (l.low, l.high) and l.accepted
        and p.seen_at > t - interval '40 seconds'),
    'invites', coalesce((
      select jsonb_agg(jsonb_build_object('room', r.id, 'size', r.size,
        'exercise', r.exercise, 'from', p.card) order by i.at desc)
      from public.room_invites i
      join public.rooms r on r.id = i.room_id
      join public.friend_people p on p.user_id = i.sender
      where i.user_id = who and i.at > t - interval '5 minutes'
        and r.starts_at is null and r.touched_at > t - interval '3 minutes'
        and (select count(*) from public.room_seats s
          where s.room_id = r.id) < r.size
    ), '[]')
  );
end;
$$;

---------------------------------------------------------------- Para o app

create function public.friend_home(card jsonb)
returns jsonb language sql security definer set search_path = ''
as $$ select public.friend_home_at(public.friend_me(), $1) $$;

create function public.friend_pulse()
returns jsonb language sql security definer set search_path = ''
as $$ select public.friend_pulse_at(public.friend_me()) $$;

create function public.friend_add(code text, card jsonb)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := public.friend_me();
begin
  perform public.friend_person(me, $2, clock_timestamp());
  return public.friend_add_at(me, $1);
end;
$$;

create function public.friend_answer(id uuid, accept boolean)
returns void language sql security definer set search_path = ''
as $$ select public.friend_answer_at(public.friend_me(), $1, $2) $$;

create function public.friend_remove(id uuid, block boolean)
returns void language sql security definer set search_path = ''
as $$ select public.friend_remove_at(public.friend_me(), $1, $2) $$;

create function public.room_open(size integer, exercise text, card jsonb)
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_open_at(public.friend_me(), $1, $2, $3) $$;

create function public.room_join(code text, invite uuid, card jsonb)
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_join_at(public.friend_me(), $1, $2, $3) $$;

create function public.room_decline(invite uuid)
returns void language sql security definer set search_path = ''
as $$
  delete from public.room_invites i
  where i.room_id = $1 and i.user_id = public.friend_me()
$$;

create function public.room_state()
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_state_at(public.friend_me()) $$;

create function public.room_leave()
returns void language sql security definer set search_path = ''
as $$ select public.room_leave_at(public.friend_me()) $$;

create function public.room_invite(friend uuid)
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_invite_at(public.friend_me(), $1) $$;

create function public.room_move(seat integer)
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_move_at(public.friend_me(), $1) $$;

create function public.room_rule(exercise text, kick integer)
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_rule_at(public.friend_me(), $1, $2) $$;

create function public.room_ready(ready boolean)
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_ready_at(public.friend_me(), $1) $$;

create function public.room_report(id uuid, round integer, reps integer)
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_count_at(public.friend_me(), $1, $2, $3, false) $$;

create function public.room_finish(id uuid, round integer, reps integer)
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_count_at(public.friend_me(), $1, $2, $3, true) $$;

-- Tudo fechado, inclusive as peças internas; depois abre só o que o app chama.
do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as sig, p.proname as named
    from pg_catalog.pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and (p.proname like 'friend\_%' or p.proname like 'room\_%')
  loop
    execute format('revoke all on function %s from public, anon, authenticated',
      f.sig);
    if f.named in ('friend_home', 'friend_pulse', 'friend_add', 'friend_answer',
      'friend_remove', 'room_open', 'room_join', 'room_decline', 'room_state',
      'room_leave', 'room_invite', 'room_move', 'room_rule', 'room_ready',
      'room_report', 'room_finish') then
      execute format('grant execute on function %s to authenticated', f.sig);
    end if;
  end loop;
end $$;
