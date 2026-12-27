-- 2 contra 2 com desconhecidos: quem comanda uma sala de 4 com lugar vago manda
-- completar, e o servidor junta salas que procuram o mesmo exercício. Quem
-- chegou junto fica no mesmo time. Continua amistoso: não vale runas.
--
-- Travas, na ordem do arquivo dos amigos: a pessoa, a das salas e as salas. Só
-- quem tem room_lock segura duas salas.

-- Nulo: não procura ninguém.
alter table public.rooms add column seeking_at timestamptz;
create index rooms_seeking on public.rooms (exercise, seeking_at)
  where seeking_at is not null;
-- A sala em que a pessoa procurou, se depois foi levada para outra.
alter table public.room_seats add column party uuid;

create or replace function public.room_view(r public.rooms, who uuid, t timestamptz)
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
      'seeking', r.seeking_at is not null,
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

-- Junta à sala [r] outras que procuram o mesmo e, com 4, marca a partida. Quem
-- chama já tem room_lock e a linha da sala.
create function public.room_match(r public.rooms, t timestamptz)
returns public.rooms
language plpgsql
set search_path = ''
as $$
declare
  other uuid;
  people public.room_seats[];
begin
  loop
    if (select count(*) from public.room_seats s where s.room_id = r.id) >= r.size
      or exists (select from public.room_seats s
        where s.room_id = r.id and s.seen_at < t - interval '12 seconds') then
      exit;
    end if;
    -- A que enche mais; entre iguais, a que espera há mais tempo.
    select x.id into other from public.rooms x
    cross join lateral (
      select count(*) n, min(s.seen_at) seen from public.room_seats s
      where s.room_id = x.id
    ) g
    where x.id <> r.id and x.seeking_at is not null and x.starts_at is null
      and x.exercise = r.exercise and g.seen >= t - interval '12 seconds'
      and g.n + (select count(*) from public.room_seats s
        where s.room_id = r.id) <= r.size
      and not exists (
        select from public.room_seats a, public.room_seats b
        where a.room_id = r.id and b.room_id = x.id
          and public.friend_blocked(a.user_id, b.user_id)
      )
    order by g.n desc, x.seeking_at, x.id
    limit 1 for update of x skip locked;
    exit when not found;
    select array_agg(s) into people from public.room_seats s
    where s.room_id in (r.id, other);
    -- Mudou enquanto a linha não era nossa: fica para a próxima pergunta.
    exit when cardinality(people) > r.size;
    delete from public.room_seats s where s.room_id in (r.id, other);
    delete from public.rooms x where x.id = other;
    insert into public.room_seats
      (room_id, seat, user_id, card, joined_at, seen_at, party)
    select r.id, (array[0, 2, 1, 3])[row_number() over (
        order by p.together desc, p.party, p.joined_at, p.seat)],
      p.user_id, p.card, p.joined_at, p.seen_at, p.party
    from (
      select u.user_id, u.card, u.joined_at, u.seen_at, u.seat,
        coalesce(u.party, u.room_id) party,
        count(*) over (partition by coalesce(u.party, u.room_id)) together
      from unnest(people) u
    ) p;
  end loop;
  if (select count(*) from public.room_seats s where s.room_id = r.id) < r.size then
    return r;
  end if;
  -- Encheu. Se foi pela procura, começa sozinha; se foi por um amigo que entrou
  -- pelo código, todos confirmam como sempre.
  if people is null then
    update public.rooms x set seeking_at = null
    where x.id = r.id returning x.* into r;
    return r;
  end if;
  update public.rooms x set seeking_at = null, round = x.round + 1,
    touched_at = t, starts_at = t + interval '12 seconds'
  where x.id = r.id returning x.* into r;
  update public.room_seats s set ready = true, seen_at = r.starts_at
  where s.room_id = r.id;
  delete from public.room_invites i where i.room_id = r.id;
  return r;
end;
$$;

create or replace function public.room_state_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms;
  seeking boolean := exists (
    select from public.room_seats s join public.rooms x on x.id = s.room_id
    where s.user_id = who and not s.gone and x.seeking_at is not null
  );
begin
  if seeking then
    update public.friend_people p set seen_at = t where p.user_id = who;
    perform public.room_lock();
  end if;
  r := public.room_hold(who, t);
  if r.id is null then
    return jsonb_build_object('now', t, 'room', null);
  end if;
  update public.room_seats s set seen_at = greatest(s.seen_at, t)
  where s.room_id = r.id and s.user_id = who;
  if not seeking then
    update public.friend_people p set seen_at = t where p.user_id = who;
  end if;
  update public.rooms x set touched_at = t where x.id = r.id;
  perform public.room_sweep(r, t);
  if seeking and r.seeking_at is not null and r.starts_at is null then
    r := public.room_match(r, t);
  end if;
  return public.room_view(r, who, t);
end;
$$;

-- Só quem comanda a sala: completar com desconhecidos, ou parar.
create function public.room_seek_at(
  who uuid, seek boolean, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  r public.rooms;
begin
  perform public.room_lock();
  r := public.room_hold(who, t);
  if r.id is null then
    perform public.friend_refuse('no_room');
  elsif r.starts_at is not null then
    -- Encheu no mesmo instante: a resposta já leva à partida.
    return public.room_view(r, who, t);
  elsif public.room_host(r.id) <> who then
    perform public.friend_refuse('forbidden');
  elsif r.size <> 4 then
    raise exception 'só no 2 contra 2' using errcode = '22023';
  end if;
  update public.room_seats s set seen_at = greatest(s.seen_at, t)
  where s.room_id = r.id and s.user_id = who;
  perform public.room_sweep(r, t);
  if seek and (select count(*) from public.room_seats s
    where s.room_id = r.id) >= r.size then
    perform public.friend_refuse('room_full');
  end if;
  update public.room_seats s set ready = false where s.room_id = r.id;
  update public.rooms x set touched_at = t,
    seeking_at = case when seek then coalesce(x.seeking_at, t) end
  where x.id = r.id returning x.* into r;
  if r.seeking_at is not null then
    r := public.room_match(r, t);
  end if;
  return public.room_view(r, who, t);
end;
$$;

create function public.room_seek(seek boolean)
returns jsonb language sql security definer set search_path = ''
as $$ select public.room_seek_at(public.friend_me(), $1) $$;

revoke all on function public.room_match(public.rooms, timestamptz),
  public.room_seek_at(uuid, boolean, timestamptz),
  public.room_seek(boolean) from public, anon, authenticated;
grant execute on function public.room_seek(boolean) to authenticated;
