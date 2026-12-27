-- Guerra de clãs: dois clãs somam golpes por 3 dias e o que somar mais ganha
-- ouro. O app só fala com clan_war, clan_war_find e clan_war_cancel.
-- Não há tarefa agendada: o que vence é resolvido na próxima chamada.
--
-- Travas, depois das do arquivo do clã: a da procura (pg_advisory_xact_lock)
-- vem antes do clã; a linha da guerra, depois dele e antes de clan_people. O
-- clã rival só é seguro sem esperar (skip locked), para nunca travar.

create table public.clan_wars (
  id uuid primary key default gen_random_uuid(),
  -- Dias em Brasília: começa no primeiro e termina à meia-noite do terceiro.
  first_day date not null,
  -- Quantos de cada lado contam: o tamanho do clã menor.
  size integer not null check (size between 3 and 30),
  -- Depois de fechada, ninguém pontua mais.
  closed boolean not null default false
);

create table public.clan_war_sides (
  war_id uuid not null references public.clan_wars (id) on delete cascade,
  side integer not null check (side in (0, 1)),
  -- Nulo se o clã foi desfeito. O nome e o brasão ficam para o rival ver.
  clan_id uuid references public.clans (id) on delete set null,
  name text not null,
  crest jsonb not null,
  -- Só depois de fechada; antes, a soma é feita na hora.
  points integer,
  -- O clã já recebeu a experiência e o aviso no mural.
  settled boolean not null default false,
  primary key (war_id, side)
);
-- Uma guerra de cada vez.
create unique index clan_war_sides_open on public.clan_war_sides (clan_id)
  where not settled;
create index clan_war_sides_clan on public.clan_war_sides (clan_id);

-- Quem estava em cada clã no começo. Entrar no meio não vale para esta guerra.
create table public.clan_war_people (
  id bigint generated always as identity primary key,
  war_id uuid not null,
  side integer not null,
  -- Nulo se apagou a conta: os golpes ficam, a pessoa não.
  user_id uuid references public.clan_people (user_id) on delete set null,
  days integer[] not null default '{0,0,0}',
  paid boolean not null default false,
  foreign key (war_id, side) references public.clan_war_sides (war_id, side)
    on delete cascade,
  unique (war_id, user_id)
);
create index clan_war_people_side on public.clan_war_people (war_id, side);
create index clan_war_people_user on public.clan_war_people (user_id)
  where not paid;

-- Clãs à procura de rival.
create table public.clan_war_queue (
  clan_id uuid primary key references public.clans (id) on delete cascade,
  at timestamptz not null
);

alter table public.clan_wars enable row level security;
alter table public.clan_war_sides enable row level security;
alter table public.clan_war_people enable row level security;
alter table public.clan_war_queue enable row level security;
revoke all on public.clan_wars, public.clan_war_sides, public.clan_war_people,
  public.clan_war_queue from public, anon, authenticated;

alter table public.clan_wall drop constraint clan_wall_kind_check;
alter table public.clan_wall add constraint clan_wall_kind_check
  check (kind in ('joined', 'left', 'kicked', 'promoted', 'demoted', 'leader',
    'goal', 'gift', 'phrase', 'founded', 'war', 'warWon', 'warLost', 'warDraw'));

---------------------------------------------------------------- Pontos

-- O que vale de uma pessoa: os 2 melhores dias dos 3.
create function public.clan_war_worth(days integer[])
returns integer
language sql
immutable
set search_path = ''
as $$ select days[1] + days[2] + days[3] - least(days[1], days[2], days[3]) $$;

create function public.clan_war_points(war uuid, side integer, size integer)
returns integer
language sql
stable
set search_path = ''
as $$
  select coalesce(sum(x.worth), 0)::integer from (
    select public.clan_war_worth(p.days) worth from public.clan_war_people p
    where p.war_id = $1 and p.side = $2
    order by worth desc limit $3
  ) x
$$;

-- Todo golpe novo na Fenda também vale na guerra do clã. Já vem com o teto do
-- dia e sem repetição, e quem bate já segurou o clã.
create function public.clan_war_blow()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  war public.clan_wars;
  slot integer;
  fresh integer;
begin
  select w.* into war from public.clan_war_sides s
  join public.clan_wars w on w.id = s.war_id
  where s.clan_id = new.clan_id and not s.settled;
  if not found then
    return null;
  end if;
  -- Quem fecha a guerra espera este golpe, ou este golpe a vê fechada.
  perform 1 from public.clan_wars w
  where w.id = war.id and not w.closed for share;
  if not found then
    return null;
  end if;
  for i in 1..7 loop
    fresh := new.days[i] - old.days[i];
    slot := new.week + i - war.first_day;
    if fresh > 0 and slot between 1 and 3 then
      update public.clan_war_people p set days[slot] = p.days[slot] + fresh
      where p.war_id = war.id and p.user_id = new.user_id and p.side = (
        select s.side from public.clan_war_sides s
        where s.war_id = war.id and s.clan_id = new.clan_id
      );
    end if;
  end loop;
  return null;
end;
$$;

create trigger clan_war_blow after update of days on public.clan_blows
  for each row execute function public.clan_war_blow();

---------------------------------------------------------------- Começo e fim

-- Fecha a guerra se o prazo passou. Verdadeiro se já está fechada.
create function public.clan_war_close(war uuid, t timestamptz)
returns boolean
language plpgsql
set search_path = ''
as $$
declare
  w public.clan_wars;
begin
  select * into w from public.clan_wars x where x.id = war for update;
  if not found then
    return false;
  elsif w.closed then
    return true;
  elsif public.clan_day(t) < w.first_day + 3 then
    return false;
  end if;
  update public.clan_war_sides s
  set points = public.clan_war_points(w.id, s.side, w.size)
  where s.war_id = w.id;
  update public.clan_wars x set closed = true where x.id = w.id;
  return true;
end;
$$;

-- 1 se [side] venceu, 0 se empatou, -1 se perdeu. Só com a guerra fechada.
create function public.clan_war_result(war uuid, side integer)
returns integer
language sql
stable
set search_path = ''
as $$
  select sign(sum(case when s.side = $2 then s.points else -s.points end))::integer
  from public.clan_war_sides s where s.war_id = war
$$;

-- Fecha a guerra vencida do clã, que quem chama já segurou, e dá a ele a
-- experiência e o aviso.
create function public.clan_war_settle(clan uuid, t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
declare
  s public.clan_war_sides;
  result integer;
begin
  select * into s from public.clan_war_sides x
  where x.clan_id = clan and not x.settled;
  if not found or not public.clan_war_close(s.war_id, t) then
    return;
  end if;
  result := public.clan_war_result(s.war_id, s.side);
  update public.clan_war_sides x set settled = true
  where x.war_id = s.war_id and x.side = s.side;
  update public.clans c set xp = c.xp + 2 + result where c.id = clan;
  perform public.clan_note(clan,
    (array['warLost', 'warDraw', 'warWon'])[result + 2], null, null, t);
end;
$$;

-- Paga a [who] as guerras fechadas em que deu 60 golpes ou mais, mesmo que já
-- tenha saído do clã: 100 se venceu, 60 se empatou, 30 se perdeu.
create function public.clan_war_pay(who uuid, t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
declare
  due record;
  won integer := 0;
begin
  for due in
    select p.id, p.war_id, p.side, p.days from public.clan_war_people p
    join public.clan_wars w on w.id = p.war_id
    where p.user_id = who and not p.paid
      and w.first_day + 3 <= public.clan_day(t)
    order by p.war_id
  loop
    if public.clan_war_close(due.war_id, t) then
      -- Outra chamada da mesma pessoa pode ter pago enquanto esta esperava.
      update public.clan_war_people p set paid = true
      where p.id = due.id and not p.paid;
      if found and public.clan_war_worth((
        select p.days from public.clan_war_people p where p.id = due.id
      )) >= 60 then
        won := won + (array[30, 60, 100])[
          public.clan_war_result(due.war_id, due.side) + 2];
      end if;
    end if;
  end loop;
  if won > 0 then
    update public.clan_people p set gold = p.gold + won where p.user_id = who;
  end if;
end;
$$;

-- Tenta casar [clan], que está na fila e já foi seguro, com outro da fila: o de
-- tamanho mais parecido e, entre iguais, o que espera há mais tempo.
create function public.clan_war_match(clan uuid, t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
declare
  mine public.clans;
  rival public.clans;
  made uuid;
begin
  select * into mine from public.clans c where c.id = clan;
  if mine.members < 3 then
    delete from public.clan_war_queue q where q.clan_id = clan;
    return;
  end if;
  select c.* into rival from public.clan_war_queue q
  join public.clans c on c.id = q.clan_id
  where c.id <> clan and c.members >= 3 and not c.hidden
    and q.at > t - interval '2 days'
  order by abs(c.members - mine.members), q.at, c.id
  limit 1 for no key update of c skip locked;
  if not found then
    return;
  end if;
  delete from public.clan_war_queue q where q.clan_id in (clan, rival.id);
  insert into public.clan_wars (first_day, size)
  values (public.clan_day(t), least(mine.members, rival.members))
  returning id into made;
  insert into public.clan_war_sides (war_id, side, clan_id, name, crest)
  values (made, 0, mine.id, mine.name, mine.crest),
    (made, 1, rival.id, rival.name, rival.crest);
  insert into public.clan_war_people (war_id, side, user_id)
  select made, case when m.clan_id = clan then 0 else 1 end, m.user_id
  from public.clan_members m where m.clan_id in (clan, rival.id);
  perform public.clan_note(mine.id, 'war', null, null, t);
  perform public.clan_note(rival.id, 'war', null, null, t);
  -- Dois meses bastam para quem ainda vem buscar o prêmio.
  delete from public.clan_wars w where w.id in (
    select x.id from public.clan_wars x
    where x.closed and x.first_day < public.clan_day(t) - 60
      and not exists (select from public.clan_war_sides s
        where s.war_id = x.id and s.clan_id is not null and not s.settled)
    limit 10 for update skip locked
  );
end;
$$;

---------------------------------------------------------------- Respostas

create function public.clan_war_side(
  war public.clan_wars, side integer, who uuid
)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'name', case when c.hidden then 'Clã' else coalesce(c.name, s.name) end,
    'crest', coalesce(c.crest, s.crest),
    'points', coalesce(s.points,
      public.clan_war_points(war.id, s.side, war.size)),
    -- Só quem já deu golpe. Quem saiu do clã conta, mas não aparece.
    'people', (
      select coalesce(jsonb_agg(jsonb_build_object('card', x.card,
        'blows', x.worth, 'me', x.user_id = who)
        order by x.worth desc, x.id), '[]')
      from (
        select p.id, p.user_id, m.card, public.clan_war_worth(p.days) worth
        from public.clan_war_people p
        join public.clan_members m
          on m.user_id = p.user_id and m.clan_id = s.clan_id
        where p.war_id = s.war_id and p.side = s.side
      ) x where x.worth > 0
    )
  )
  from public.clan_war_sides s
  left join public.clans c on c.id = s.clan_id
  where s.war_id = war.id and s.side = $2
$$;

-- A guerra de agora ou, por 3 dias, a que acabou. Quem chama já segurou o clã e
-- a procura, se o clã está na fila.
create function public.clan_war_state(
  who uuid, m public.clan_members, t timestamptz
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  s public.clan_war_sides;
  w public.clan_wars;
  mine public.clan_war_people;
  since timestamptz;
  shown jsonb;
begin
  if m.id is not null then
    perform public.clan_war_settle(m.clan_id, t);
    delete from public.clan_war_queue q
    where q.clan_id = m.clan_id and q.at <= t - interval '2 days';
    select q.at into since from public.clan_war_queue q
    where q.clan_id = m.clan_id;
    if found then
      perform public.clan_war_match(m.clan_id, t);
      select q.at into since from public.clan_war_queue q
      where q.clan_id = m.clan_id;
    end if;
  end if;
  perform public.clan_war_pay(who, t);
  if m.id is not null then
    select x.* into s from public.clan_war_sides x
    join public.clan_wars y on y.id = x.war_id
    where x.clan_id = m.clan_id
      and (not x.settled or y.first_day + 6 > public.clan_day(t))
    order by x.settled, y.first_day desc limit 1;
    if found then
      select * into w from public.clan_wars x where x.id = s.war_id;
      select * into mine from public.clan_war_people p
      where p.war_id = w.id and p.side = s.side and p.user_id = who;
      shown := jsonb_build_object(
        'size', w.size,
        'ends_in_s', public.clan_seconds(
          (w.first_day + 3)::timestamp at time zone 'America/Sao_Paulo', t),
        'result', case when w.closed
          then public.clan_war_result(w.id, s.side) end,
        'mine', public.clan_war_side(w, s.side, who),
        'rival', public.clan_war_side(w, 1 - s.side, who),
        'in', mine.id is not null,
        'blows', coalesce(public.clan_war_worth(mine.days), 0)
      );
    end if;
  end if;
  return jsonb_build_object(
    'gold', coalesce((select p.gold from public.clan_people p
      where p.user_id = who), 0),
    'searching', since is not null,
    'war', shown
  );
end;
$$;

create function public.clan_war_lock()
returns void
language sql
set search_path = ''
as $$
  select pg_advisory_xact_lock(hashtextextended('pump_arena.clan_war', 0))
$$;

create function public.clan_war_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
begin
  if exists (
    select from public.clan_war_queue q
    join public.clan_members m on m.clan_id = q.clan_id
    where m.user_id = who
  ) then
    perform public.clan_war_lock();
  end if;
  return public.clan_war_state(who, public.clan_hold(who), t);
end;
$$;

create function public.clan_war_find_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members;
  c public.clans;
begin
  perform public.clan_war_lock();
  m := public.clan_mine(who, 2);
  perform public.clan_war_settle(m.clan_id, t);
  select * into c from public.clans x where x.id = m.clan_id;
  if c.members < 3 then
    perform public.clan_refuse('few');
  elsif c.hidden then
    perform public.clan_refuse('forbidden');
  elsif exists (select from public.clan_war_sides s
    where s.clan_id = c.id and not s.settled) then
    perform public.clan_refuse('already');
  end if;
  insert into public.clan_war_queue as q (clan_id, at) values (c.id, t)
  on conflict (clan_id) do update set at = excluded.at;
  return public.clan_war_state(who, m, t);
end;
$$;

create function public.clan_war_cancel_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members;
begin
  perform public.clan_war_lock();
  m := public.clan_mine(who, 2);
  delete from public.clan_war_queue q where q.clan_id = m.clan_id;
  -- Se o rival chegou primeiro, a resposta já mostra a guerra.
  return public.clan_war_state(who, m, t);
end;
$$;

---------------------------------------------------------------- Para o app

create function public.clan_war()
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_war_at(public.clan_me()) $$;

create function public.clan_war_find()
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_war_find_at(public.clan_me()) $$;

create function public.clan_war_cancel()
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_war_cancel_at(public.clan_me()) $$;

do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as sig, p.proname as named
    from pg_catalog.pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname like 'clan\_war%'
  loop
    execute format('revoke all on function %s from public, anon, authenticated',
      f.sig);
    if f.named in ('clan_war', 'clan_war_find', 'clan_war_cancel') then
      execute format('grant execute on function %s to authenticated', f.sig);
    end if;
  end loop;
end $$;
