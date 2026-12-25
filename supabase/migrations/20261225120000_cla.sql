-- Clã: grupo de até 30 pessoas, com cargos, mural, fôlego doado e a Fenda da
-- Semana. O app só fala com as funções clan_*; as tabelas ficam fechadas.
-- Não há tarefa agendada: o que vence é resolvido na próxima chamada.
--
-- Travas, sempre nesta ordem, para duas chamadas não travarem uma à outra:
--   1. a da fila (pg_advisory_xact_lock); 2. as linhas de duels, por id;
--   3. as de duel_profiles e depois as de ranked, por user_id;
--   4. a linha do clã; 5. as de clan_people, por user_id;
--   6. as de ranked_breath, por user_id.
-- Ninguém usa todas: os duelos vão de 1 a 3 e à 6; o clã, de 4 a 6; só
-- delete_account junta os dois. Linhas de duel_queue: com a trava 1 na mão, ou
-- sem esperar (skip locked).
-- Quem muda gente, cargo, pedido de fôlego, mural ou Fenda segura o clã. Quem
-- muda ouro, espera ou pedido de entrada de alguém segura a pessoa.

-- O que é da pessoa e não se perde ao trocar de clã.
create table public.clan_people (
  user_id uuid primary key references auth.users (id) on delete cascade,
  -- Todo o ouro já ganho em clãs; nunca diminui.
  gold integer not null default 0 check (gold >= 0),
  wait_until timestamptz,
  asked_at timestamptz,
  said_at timestamptz,
  kicked_at timestamptz,
  gift_day date,
  gifts integer not null default 0
);

-- Sem acento, em minúsculas, só letras e números separados por um espaço.
create function public.clan_plain(said text)
returns text
language sql
immutable
set search_path = ''
as $$
  select btrim(regexp_replace(lower(translate(said,
    'ÀÁÂÃÄÅÈÉÊËÌÍÎÏÒÓÔÕÖÙÚÛÜÇÑÝàáâãäåèéêëìíîïòóôõöùúûüçñýÿ',
    'AAAAAAEEEEIIIIOOOOOUUUUCNYaaaaaaeeeeiiiiooooouuuucnyy')),
    '[^a-z0-9]+', ' ', 'g'))
$$;

-- As palavras do nome, para a busca achar pelo começo de qualquer uma.
create function public.clan_words(name text)
returns tsvector
language sql
immutable
set search_path = ''
as $$
  select array_to_tsvector(string_to_array(public.clan_plain($1), ' '))
$$;

create table public.clans (
  id uuid primary key default gen_random_uuid(),
  -- Sem o "#".
  tag text not null unique check (tag ~ '^[2-9A-HJ-NP-Z]{6}$'),
  name text not null check (char_length(name) between 3 and 16),
  description text not null default '' check (char_length(description) <= 120),
  crest jsonb not null,
  entry text not null check (entry in ('open', 'request', 'closed')),
  min_runes integer not null
    check (min_runes between 0 and 2000 and min_runes % 100 = 0),
  xp integer not null default 0,
  -- Só a moderação liga, direto no banco.
  hidden boolean not null default false,
  -- Mantido por gatilho.
  members integer not null default 0 check (members between 0 and 30),
  -- A última Fenda em que o clã bateu; em semana nova, começa de novo.
  rift_week date,
  rift_hp integer not null default 0,
  rift_damage integer not null default 0,
  rift_reached integer not null default 0 check (rift_reached between 0 and 3),
  words tsvector generated always as (public.clan_words(name)) stored
);

create index clans_words on public.clans using gin (words);
create index clans_active on public.clans
  (rift_week desc nulls last, rift_damage desc, members desc, id)
  where not hidden and entry <> 'closed' and members < 30;

create table public.clan_members (
  -- É por este número que o app conhece a pessoa; user_id nunca sai daqui.
  id uuid primary key default gen_random_uuid(),
  clan_id uuid not null references public.clans (id) on delete cascade,
  user_id uuid not null unique
    references public.clan_people (user_id) on delete cascade,
  card jsonb not null,
  role text not null check (role in ('leader', 'vice', 'captain', 'hunter')),
  joined_at timestamptz not null,
  -- Desde quando tem o cargo: decide quem é o mais antigo na sucessão.
  role_at timestamptz not null,
  seen_at timestamptz not null
);
create index clan_members_clan on public.clan_members (clan_id);
create unique index clan_members_leader on public.clan_members (clan_id)
  where role = 'leader';

create table public.clan_requests (
  id uuid primary key default gen_random_uuid(),
  clan_id uuid not null references public.clans (id) on delete cascade,
  user_id uuid not null
    references public.clan_people (user_id) on delete cascade,
  card jsonb not null,
  at timestamptz not null,
  unique (clan_id, user_id)
);
create index clan_requests_user on public.clan_requests (user_id);

-- Conta apagada leva junto as linhas com o nome dela.
create table public.clan_wall (
  seq bigint generated always as identity primary key,
  id uuid not null default gen_random_uuid(),
  clan_id uuid not null references public.clans (id) on delete cascade,
  at timestamptz not null,
  kind text not null check (kind in ('joined', 'left', 'kicked', 'promoted',
    'demoted', 'leader', 'goal', 'gift', 'phrase', 'founded')),
  user_id uuid references public.clan_people (user_id) on delete cascade,
  who text,
  value integer
);
create index clan_wall_clan on public.clan_wall (clan_id, seq);
create index clan_wall_user on public.clan_wall (user_id);

-- Quem sai do clã leva o pedido junto.
create table public.clan_asks (
  id uuid primary key default gen_random_uuid(),
  clan_id uuid not null references public.clans (id) on delete cascade,
  member_id uuid not null unique
    references public.clan_members (id) on delete cascade,
  want integer not null check (want between 1 and 2),
  got integer not null default 0 check (got between 0 and want),
  at timestamptz not null
);
create index clan_asks_clan on public.clan_asks (clan_id);

create table public.clan_gifts (
  ask_id uuid not null references public.clan_asks (id) on delete cascade,
  user_id uuid not null
    references public.clan_people (user_id) on delete cascade,
  primary key (ask_id, user_id)
);
create index clan_gifts_user on public.clan_gifts (user_id);

-- Maior total de hoje em cada exercício. Uma linha por pessoa.
create table public.clan_reps (
  user_id uuid primary key
    references public.clan_people (user_id) on delete cascade,
  day date not null,
  push_up integer not null,
  sit_up integer not null,
  squat integer not null
);

-- Golpes de cada pessoa em cada clã na semana. Sem ligação com clans de
-- propósito: desfazer o clã não pode zerar o teto da pessoa.
create table public.clan_blows (
  clan_id uuid not null,
  week date not null,
  user_id uuid not null
    references public.clan_people (user_id) on delete cascade,
  -- Golpes dados em cada dia, de segunda a domingo.
  days integer[] not null default '{0,0,0,0,0,0,0}',
  -- Quanto vale para a Fenda: só os melhores dias. Nunca diminui.
  blows integer not null default 0,
  primary key (clan_id, week, user_id)
);
create index clan_blows_user on public.clan_blows (user_id);

-- Marcos já pagos na semana: cada um só uma vez por pessoa, em qualquer clã.
create table public.clan_prizes (
  user_id uuid not null
    references public.clan_people (user_id) on delete cascade,
  week date not null,
  goal integer not null check (goal between 1 and 3),
  primary key (user_id, week, goal)
);

-- Só a moderação lê. Guarda como estava, porque o clã pode mudar de nome.
create table public.clan_reports (
  id bigint generated always as identity primary key,
  at timestamptz not null,
  reporter uuid references public.clan_people (user_id) on delete set null,
  clan_id uuid not null,
  clan_name text not null,
  clan_description text not null,
  target uuid references public.clan_people (user_id) on delete cascade,
  target_name text,
  reason text not null
    check (reason in ('name', 'description', 'behavior', 'cheating'))
);
create index clan_reports_reporter on public.clan_reports (reporter, at);
create index clan_reports_target on public.clan_reports (target);
create index clan_reports_at on public.clan_reports (at);

alter table public.clan_people enable row level security;
alter table public.clans enable row level security;
alter table public.clan_members enable row level security;
alter table public.clan_requests enable row level security;
alter table public.clan_wall enable row level security;
alter table public.clan_asks enable row level security;
alter table public.clan_gifts enable row level security;
alter table public.clan_reps enable row level security;
alter table public.clan_blows enable row level security;
alter table public.clan_prizes enable row level security;
alter table public.clan_reports enable row level security;
revoke all on public.clan_people, public.clans, public.clan_members,
  public.clan_requests, public.clan_wall, public.clan_asks, public.clan_gifts,
  public.clan_reps, public.clan_blows, public.clan_prizes, public.clan_reports
  from public, anon, authenticated;

---------------------------------------------------------------- Ajudantes

create function public.clan_me()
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
create function public.clan_refuse(code text)
returns void
language plpgsql
set search_path = ''
as $$
begin
  raise exception using errcode = 'PC001', message = code;
end;
$$;

create function public.clan_day(t timestamptz)
returns date
language sql
immutable
set search_path = ''
as $$ select (t at time zone 'America/Sao_Paulo')::date $$;

-- A segunda-feira da semana, no horário de Brasília.
create function public.clan_week(t timestamptz)
returns date
language sql
immutable
set search_path = ''
as $$
  select date_trunc('week', t at time zone 'America/Sao_Paulo')::date
$$;

-- Segundos de [t] até [until], sem ficar negativo.
create function public.clan_seconds(until timestamptz, t timestamptz)
returns integer
language sql
immutable
set search_path = ''
as $$
  select greatest(0, coalesce(ceil(extract(epoch from until - t)), 0))::integer
$$;

create function public.clan_rank(role text)
returns integer
language sql
immutable
set search_path = ''
as $$
  select case role when 'leader' then 3 when 'vice' then 2
    when 'captain' then 1 else 0 end
$$;

-- Do nível n para o n+1 são 6*n de experiência; o total até n é 3*n*(n-1).
create function public.clan_level(xp integer)
returns integer
language sql
immutable
set search_path = ''
as $$ select max(n) from generate_series(1, 10) n where 3 * n * (n - 1) <= xp $$;

-- Falso se o texto tem palavrão ou ofensa. Para aumentar, basta pôr a palavra
-- na lista certa, sem acento e em minúsculas.
create function public.clan_clean(said text)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  -- Só a palavra inteira: "puta" existe dentro de "disputa" e "computador".
  whole text[] := '{puta,puto,putaria,puteiro,cu,cuzao,cuzinho,porra,merda,
    bosta,foda,fode,foder,fodase,fodido,fodida,pica,piroca,boquete,xoxota,
    xereca,siririca,viado,viadinho,bicha,bichona,boiola,traveco,sapatao,vadia,
    vagabunda,vagabundo,corno,otario,retardado,retardada,mongoloide,penis,
    porno,porn,nazi,fdp,vsf,vtnc,pqp,bitch,cunt,whore,slut,pussy,putinha,
    fuder,fudido,fudida,viadao,viadagem}';
  -- Em qualquer lugar: não aparecem dentro de palavra comum.
  inside text[] := '{bucet,bocet,caralh,punhet,arrombad,estupr,pedofil,nazist,
    nazism,hitler,filhodaput,filhadaput,putaquepari,fuck,nigger,nigga,faggot}';
  -- Expressões comuns que têm uma palavra da primeira lista.
  fine text := '\mpica pau';
  raw text := public.clan_plain(translate(said, '@$', 'as'));
  word text;
begin
  raw := regexp_replace(raw, fine, ' ', 'g');
  -- Números usados como letra: "p0rr4".
  said := translate(raw, '013457', 'oieast');
  -- Letras soltas viram palavra: "p.u.t.a".
  said := regexp_replace(said, '\m([a-z]) (?=[a-z]\M)', '\1', 'g');
  said := regexp_replace(said, fine, ' ', 'g');
  foreach word in array whole loop
    -- Cada letra pode vir repetida ou como número, e a palavra pode ter números
    -- em volta: "puuuta", "puta1", "p0rr477".
    word := regexp_replace(word, '(.)', '[\1]+', 'g');
    word := replace(replace(replace(word, 'o', 'o0'), 'i', 'i1'), 'e', 'e3');
    word := replace(replace(replace(word, 'a', 'a4'), 's', 's5'), 't', 't7');
    word := '\m[0-9]*' || word || 's*[0-9]*\M';
    if said ~ word or raw ~ word then
      return false;
    end if;
  end loop;
  foreach word in array inside loop
    if said ~ regexp_replace(word, '(.)', '\1+', 'g') then
      return false;
    end if;
  end loop;
  return true;
end;
$$;

-- Nome pronto para guardar, ou recusa.
create function public.clan_name(said text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
begin
  said := btrim(regexp_replace(coalesce(said, ''), '[[:space:]]+', ' ', 'g'));
  if said !~ '^[A-Za-z0-9À-ÖØ-öø-ÿ -]{3,16}$' or public.clan_plain(said) = ''
    or not public.clan_clean(said) then
    perform public.clan_refuse('name');
  end if;
  return said;
end;
$$;

-- Descrição sem quebra de linha nem caractere invisível.
create function public.clan_description(said text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
begin
  said := regexp_replace(coalesce(said, ''),
    '[\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF\u00AD]', '', 'g');
  said := btrim(regexp_replace(said, '[[:cntrl:][:space:]]+', ' ', 'g'));
  if char_length(said) > 120 then
    raise exception 'descrição longa' using errcode = '22023';
  end if;
  if not public.clan_clean(said) then
    perform public.clan_refuse('name');
  end if;
  return said;
end;
$$;

-- Lê de [data] o inteiro [key], entre 0 e [most].
create function public.clan_number(data jsonb, key text, most integer)
returns integer
language plpgsql
immutable
set search_path = ''
as $$
begin
  if jsonb_typeof(data -> key) is distinct from 'number'
    or (data ->> key)::numeric not between 0 and most
    or (data ->> key)::numeric % 1 <> 0 then
    raise exception 'número inválido em %', key using errcode = '22023';
  end if;
  return (data ->> key)::numeric::integer;
end;
$$;

create function public.clan_crest(crest jsonb)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  parts text[] := '{shape,field,symbol,frame,colorA,colorB,colorC}';
begin
  if crest is null or jsonb_typeof(crest) <> 'object'
    or crest - parts <> '{}' then
    raise exception 'brasão inválido' using errcode = '22023';
  end if;
  return (select jsonb_object_agg(part, public.clan_number(crest, part, 63))
    from unnest(parts) part);
end;
$$;

create function public.clan_rules(entry text, min_runes integer)
returns void
language plpgsql
immutable
set search_path = ''
as $$
begin
  if entry is null or entry not in ('open', 'request', 'closed')
    or min_runes is null or min_runes not between 0 and 2000
    or min_runes % 100 <> 0 then
    raise exception 'entrada inválida' using errcode = '22023';
  end if;
end;
$$;

-- A maior marca de [who] entre as três torres.
create function public.clan_best(who uuid)
returns integer
language sql
stable
set search_path = ''
as $$
  select coalesce(max(r.best), 0) from public.ranked r where r.user_id = who
$$;

-- Segura o clã de [who] e devolve o lugar dele, ou nulo se não tem clã.
create function public.clan_hold(who uuid)
returns public.clan_members
language plpgsql
set search_path = ''
as $$
declare
  home uuid;
  m public.clan_members;
begin
  loop
    select x.clan_id into home from public.clan_members x where x.user_id = who;
    if not found then
      return null;
    end if;
    perform 1 from public.clans c where c.id = home for no key update;
    -- Pode ter saído enquanto esperava a vez.
    select * into m from public.clan_members x
    where x.user_id = who and x.clan_id = home;
    if found then
      return m;
    end if;
  end loop;
end;
$$;

-- O mesmo, exigindo clã e cargo de pelo menos [least_rank].
create function public.clan_mine(who uuid, least_rank integer default 0)
returns public.clan_members
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members := public.clan_hold(who);
begin
  if m.id is null then
    perform public.clan_refuse('no_clan');
  elsif public.clan_rank(m.role) < least_rank then
    perform public.clan_refuse('forbidden');
  end if;
  return m;
end;
$$;

-- Segura a linha da pessoa, criando se for a primeira vez.
create function public.clan_person(who uuid)
returns public.clan_people
language plpgsql
set search_path = ''
as $$
declare
  p public.clan_people;
begin
  insert into public.clan_people (user_id) values (who)
  on conflict (user_id) do nothing;
  select * into strict p from public.clan_people x
  where x.user_id = who for no key update;
  return p;
exception when foreign_key_violation or no_data_found then
  -- A conta foi apagada neste instante.
  perform public.clan_refuse('not_found');
end;
$$;

-- Escreve no mural e guarda só as últimas 60 linhas.
create function public.clan_note(
  clan uuid, kind text, who uuid, value integer, t timestamptz
)
returns void
language plpgsql
set search_path = ''
as $$
begin
  insert into public.clan_wall (clan_id, at, kind, user_id, who, value)
  values (clan, t, $2, $3, (
    select m.card ->> 'name' from public.clan_members m where m.user_id = $3
  ), $4);
  delete from public.clan_wall w where w.clan_id = clan and w.seq <= (
    select x.seq from public.clan_wall x where x.clan_id = clan
    order by x.seq desc offset 60 limit 1
  );
end;
$$;

---------------------------------------------------------------- Cargos

-- Quem herda a liderança: o maior cargo e, nele, o mais antigo. Só conta quem
-- abriu o clã depois de [since].
create function public.clan_heir(clan uuid, since timestamptz)
returns uuid
language sql
stable
set search_path = ''
as $$
  select m.id from public.clan_members m
  where m.clan_id = clan and m.role <> 'leader' and m.seen_at >= since
  order by public.clan_rank(m.role) desc, m.role_at, m.joined_at, m.id
  limit 1
$$;

-- [heir] vira Mestre; o Mestre de antes, se ainda está lá, vira Vice-Mestre.
create function public.clan_crown(heir uuid, t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members;
begin
  select * into m from public.clan_members x where x.id = heir;
  if not found then
    return;
  end if;
  update public.clan_members x set role = 'vice', role_at = t
  where x.clan_id = m.clan_id and x.role = 'leader';
  update public.clan_members x set role = 'leader', role_at = t
  where x.id = heir;
  perform public.clan_note(m.clan_id, 'leader', m.user_id, null, t);
end;
$$;

create function public.clan_entered()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.clans c set members = c.members + 1 where c.id = new.clan_id;
  return null;
end;
$$;

create trigger clan_entered after insert on public.clan_members
  for each row execute function public.clan_entered();

-- Vale para quem saiu, foi expulso ou apagou a conta: acerta a contagem, passa
-- a liderança e, se não sobrou ninguém, apaga o clã.
create function public.clan_gone()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  rest integer;
begin
  update public.clans c set members = c.members - 1
  where c.id = old.clan_id returning c.members into rest;
  -- O clã está sendo desfeito.
  if not found then
    return null;
  end if;
  if rest = 0 then
    delete from public.clans c where c.id = old.clan_id;
    return null;
  end if;
  if not exists (
    select from public.clan_people p where p.user_id = old.user_id
  ) then
    -- Conta apagada: fica só que alguém saiu.
    perform public.clan_note(old.clan_id, 'left', null, null,
      clock_timestamp());
  end if;
  if old.role = 'leader' then
    perform public.clan_crown(public.clan_heir(old.clan_id, '-infinity'),
      clock_timestamp());
  end if;
  return null;
end;
$$;

create trigger clan_gone after delete on public.clan_members
  for each row execute function public.clan_gone();

-- A mesma de antes, segurando primeiro, na ordem do topo do arquivo, a fila, os
-- duelos abertos e os clãs em que a pessoa aparece: sem isso, poderia travar com
-- o rival fechando o duelo ou com um golpe dado no mesmo instante.
create or replace function public.delete_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('pump_arena.duel_queue', 0));
  perform 1 from public.duels d
  where auth.uid() in (d.player_a, d.player_b) and d.settled_at is null
  order by d.id for update;
  perform 1 from public.clans c where c.id in (
    select m.clan_id from public.clan_members m where m.user_id = auth.uid()
    union
    select b.clan_id from public.clan_blows b where b.user_id = auth.uid()
  ) order by c.id for no key update;
  delete from auth.users where id = auth.uid();
end;
$$;

---------------------------------------------------------------- Respostas

create function public.clan_brief(c public.clans)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'id', c.id,
    'tag', '#' || c.tag,
    'name', case when c.hidden then 'Clã' else c.name end,
    'crest', c.crest,
    'entry', c.entry,
    'min_runes', c.min_runes,
    'level', public.clan_level(c.xp),
    'count', c.members,
    'max', 30
  )
$$;

-- As pessoas do clã, por cargo e runas. Com [week], leva os golpes da semana.
create function public.clan_roster(clan uuid, week date)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select coalesce(jsonb_agg(
    jsonb_build_object('member', m.id, 'card', m.card, 'role', m.role,
      'runes', r.runes)
    || case when $2 is null then '{}'
      else jsonb_build_object('blows', coalesce(b.blows, 0)) end
    order by public.clan_rank(m.role) desc, r.runes desc, m.joined_at, m.id
  ), '[]')
  from public.clan_members m
  cross join lateral (
    select coalesce(max(x.runes), 0) runes from public.ranked x
    where x.user_id = m.user_id
  ) r
  left join public.clan_blows b
    on b.clan_id = m.clan_id and b.week = $2 and b.user_id = m.user_id
  where m.clan_id = clan
$$;

create function public.clan_rift(c public.clans, who uuid, t timestamptz)
returns jsonb
language plpgsql
stable
set search_path = ''
as $$
declare
  -- Uma chamada que esperou a vez na virada da semana já vê a semana nova.
  w date := greatest(public.clan_week(t), c.rift_week);
  live boolean := c.rift_week is not distinct from w;
  given integer;
  days integer[];
begin
  select b.blows into given from public.clan_blows b
  where b.clan_id = c.id and b.week = w and b.user_id = who;
  -- O teto é da pessoa: conta também o que ela deu em outro clã.
  select array_agg(x.total order by x.i) into days from (
    select g.i, coalesce(sum(b.days[g.i]), 0)::integer total
    from generate_series(1, 7) g (i)
    left join public.clan_blows b on b.user_id = who and b.week = w
    group by g.i
  ) x;
  return jsonb_build_object(
    'boss', (w - date '2024-01-01') / 7 % 6,
    'hp', case when live then c.rift_hp
      else 240 * greatest(3, c.members) end,
    'damage', case when live then least(c.rift_damage, c.rift_hp) else 0 end,
    'ends_in_s', public.clan_seconds(
      (w + 7)::timestamp at time zone 'America/Sao_Paulo', t),
    'goals', '[40, 70, 100]'::jsonb,
    'reached', case when live then c.rift_reached else 0 end,
    'mine', jsonb_build_object(
      'blows', coalesce(given, 0),
      'today', days[greatest(public.clan_day(t), w) - w + 1],
      'days', least(4, (select count(*) from unnest(days) d where d > 0)),
      'enough', coalesce(given, 0) >= 60
    )
  );
end;
$$;

-- Tudo o que a tela do clã mostra. Também é o sinal de que a pessoa abriu o
-- clã, e é aqui que o Mestre sumido perde o lugar.
create function public.clan_home_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members := public.clan_hold(who);
  c public.clans;
  p public.clan_people;
  answer jsonb;
begin
  if m.id is not null then
    update public.clan_members x set seen_at = greatest(x.seen_at, t)
    where x.id = m.id;
    if exists (
      select from public.clan_members x where x.clan_id = m.clan_id
        and x.role = 'leader' and x.seen_at < t - interval '21 days'
    ) then
      perform public.clan_crown(
        public.clan_heir(m.clan_id, t - interval '7 days'), t);
    end if;
    delete from public.clan_asks a
    where a.clan_id = m.clan_id and a.at <= t - interval '8 hours';
    select * into m from public.clan_members x where x.id = m.id;
    select * into c from public.clans x where x.id = m.clan_id;
  end if;
  select * into p from public.clan_people x where x.user_id = who;

  answer := jsonb_build_object(
    'now', t,
    'gold', coalesce(p.gold, 0),
    'wait_s', case when m.id is null
      then public.clan_seconds(p.wait_until, t) else 0 end,
    'clan', null,
    'me', null,
    'requests_sent', (
      select coalesce(jsonb_agg(r.clan_id order by r.at), '[]')
      from public.clan_requests r
      where r.user_id = who and r.at > t - interval '3 days'
    )
  );
  if m.id is null then
    return answer;
  end if;

  answer := answer || jsonb_build_object(
    'me', jsonb_build_object(
      'member', m.id,
      'role', m.role,
      'ask_wait_s', public.clan_seconds(p.asked_at + interval '8 hours', t),
      'gifts_left', greatest(0, 3 - case when p.gift_day = public.clan_day(t)
        then p.gifts else 0 end)
    ),
    'clan', public.clan_brief(c) || jsonb_build_object(
      'description', case when c.hidden then '' else c.description end,
      'xp', c.xp,
      'members', public.clan_roster(c.id,
        greatest(public.clan_week(t), c.rift_week)),
      'requests', case when public.clan_rank(m.role) = 0 then '[]' else (
        select coalesce(jsonb_agg(jsonb_build_object('request', r.id,
          'card', r.card, 'runes', public.clan_best(r.user_id))
          order by r.at), '[]')
        from public.clan_requests r
        where r.clan_id = c.id and r.at > t - interval '3 days'
      ) end,
      'rift', public.clan_rift(c, who, t),
      'wall', (
        select coalesce(jsonb_agg(jsonb_build_object('id', w.id, 'at', w.at,
          'kind', w.kind, 'who', w.who, 'member', x.id, 'value', w.value)
          order by w.seq desc), '[]')
        from public.clan_wall w
        left join public.clan_members x
          on x.user_id = w.user_id and x.clan_id = w.clan_id
        where w.clan_id = c.id
      ),
      'asks', (
        select coalesce(jsonb_agg(jsonb_build_object('ask', a.id,
          'card', x.card, 'mine', x.user_id = who, 'got', a.got,
          'want', a.want, 'given', exists (
            select from public.clan_gifts g
            where g.ask_id = a.id and g.user_id = who),
          'ends_in_s', public.clan_seconds(a.at + interval '8 hours', t))
          order by a.at desc), '[]')
        from public.clan_asks a
        join public.clan_members x on x.id = a.member_id
        where a.clan_id = c.id
      )
    )
  );
  -- Por último e sem esperar por ninguém, para nunca travar com outra chamada.
  delete from public.clan_requests r where r.id in (
    select x.id from public.clan_requests x
    where x.clan_id = c.id and x.at <= t - interval '3 days'
    for update skip locked
  );
  return answer;
end;
$$;

---------------------------------------------------------------- Entrar e sair

-- Põe [who] no clã. Quem chama já segurou o clã e a pessoa, e conferiu tudo.
create function public.clan_enter(
  clan uuid, who uuid, card jsonb, role text, t timestamptz
)
returns void
language plpgsql
set search_path = ''
as $$
begin
  insert into public.clan_members
    (clan_id, user_id, card, role, joined_at, role_at, seen_at)
  values (clan, who, $3, $4, t, t, t);
  delete from public.clan_requests r where r.user_id = who;
  perform public.clan_note(clan,
    case when $4 = 'leader' then 'founded' else 'joined' end, who, null, t);
end;
$$;

-- Segura [who] e recusa se já tem clã ou acabou de sair de um.
create function public.clan_free(who uuid, t timestamptz)
returns void
language plpgsql
set search_path = ''
as $$
declare
  p public.clan_people := public.clan_person(who);
begin
  if exists (select from public.clan_members m where m.user_id = who) then
    perform public.clan_refuse('in_clan');
  elsif p.wait_until > t then
    perform public.clan_refuse('wait');
  end if;
end;
$$;

create function public.clan_create_at(
  who uuid, name text, description text, crest jsonb, entry text,
  min_runes integer, card jsonb, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  letters text := '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
  made uuid;
begin
  card := public.duel_card(card);
  crest := public.clan_crest(crest);
  perform public.clan_rules(entry, min_runes);
  perform public.clan_free(who, t);
  name := public.clan_name(name);
  description := public.clan_description(description);
  while made is null loop
    insert into public.clans (tag, name, description, crest, entry, min_runes)
    values ((
      select string_agg(substr(letters, 1 + floor(random() * 32)::integer, 1), '')
      from generate_series(1, 6)
    ), $2, $3, $4, $5, $6)
    on conflict (tag) do nothing
    returning id into made;
  end loop;
  perform public.clan_enter(made, who, card, 'leader', t);
  return public.clan_home_at(who, t);
end;
$$;

create function public.clan_edit_at(
  who uuid, name text, description text, crest jsonb, entry text,
  min_runes integer, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members;
begin
  crest := public.clan_crest(crest);
  perform public.clan_rules(entry, min_runes);
  m := public.clan_mine(who, 2);
  name := public.clan_name(name);
  description := public.clan_description(description);
  update public.clans c set name = $2, description = $3, crest = $4,
    entry = $5, min_runes = $6
  where c.id = m.clan_id;
  return public.clan_home_at(who, t);
end;
$$;

-- Entra na hora ou deixa um pedido, conforme o clã.
create function public.clan_join_at(
  who uuid, clan uuid, card jsonb, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  c public.clans;
begin
  card := public.duel_card(card);
  select * into c from public.clans x where x.id = clan for no key update;
  perform public.clan_free(who, t);
  if c.id is null or c.hidden then
    perform public.clan_refuse('not_found');
  elsif c.entry = 'closed' then
    perform public.clan_refuse('closed');
  elsif public.clan_best(who) < c.min_runes then
    perform public.clan_refuse('runes');
  elsif c.members >= 30 then
    perform public.clan_refuse('full');
  elsif c.entry = 'open' then
    perform public.clan_enter(c.id, who, card, 'hunter', t);
  else
    delete from public.clan_requests r
    where r.user_id = who and r.at <= t - interval '3 days';
    if exists (select from public.clan_requests r
      where r.user_id = who and r.clan_id = c.id) then
      perform public.clan_refuse('already');
    elsif (select count(*) from public.clan_requests r
      where r.user_id = who) >= 5 then
      perform public.clan_refuse('limit');
    end if;
    insert into public.clan_requests (clan_id, user_id, card, at)
    values (c.id, who, card, t);
  end if;
  return public.clan_home_at(who, t);
end;
$$;

create function public.clan_cancel_at(
  who uuid, clan uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
begin
  perform public.clan_person(who);
  delete from public.clan_requests r where r.user_id = who and r.clan_id = clan;
  if not found then
    perform public.clan_refuse('not_found');
  end if;
  -- Aqui não há clã para segurar: quem tem pedido aberto não está em nenhum.
  return public.clan_home_at(who, t);
end;
$$;

create function public.clan_answer_at(
  who uuid, request uuid, accept boolean,
  t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members;
  r public.clan_requests;
begin
  if accept is null then
    raise exception 'resposta inválida' using errcode = '22023';
  end if;
  m := public.clan_mine(who, 1);
  select * into r from public.clan_requests x
  where x.id = request and x.clan_id = m.clan_id;
  if found then
    perform public.clan_person(r.user_id);
    -- Pode ter cancelado ou entrado em outro enquanto esperava a vez.
    select * into r from public.clan_requests x
    where x.id = request and x.at > t - interval '3 days';
  end if;
  if r.id is null then
    perform public.clan_refuse('not_found');
  end if;
  if not accept then
    delete from public.clan_requests x where x.id = r.id;
  elsif (select c.members from public.clans c where c.id = m.clan_id) >= 30 then
    perform public.clan_refuse('full');
  else
    perform public.clan_free(r.user_id, t);
    perform public.clan_enter(m.clan_id, r.user_id, r.card, 'hunter', t);
  end if;
  return public.clan_home_at(who, t);
end;
$$;

create function public.clan_leave_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members := public.clan_mine(who);
begin
  update public.clan_people p set wait_until = t + interval '1 hour'
  where p.user_id = who;
  perform public.clan_note(m.clan_id, 'left', who, null, t);
  delete from public.clan_members x where x.id = m.id;
  return public.clan_home_at(who, t);
end;
$$;

create function public.clan_kick_at(
  who uuid, member uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members := public.clan_mine(who, 1);
  x public.clan_members;
begin
  select * into x from public.clan_members y
  where y.id = member and y.clan_id = m.clan_id;
  if not found then
    perform public.clan_refuse('not_found');
  elsif public.clan_rank(x.role) >= public.clan_rank(m.role) then
    perform public.clan_refuse('forbidden');
  end if;
  perform 1 from public.clan_people p where p.user_id in (who, x.user_id)
  order by p.user_id for no key update;
  if m.role = 'captain' then
    update public.clan_people p set kicked_at = t
    where p.user_id = who
      and (p.kicked_at is null or p.kicked_at <= t - interval '20 minutes');
    if not found then
      perform public.clan_refuse('limit');
    end if;
  end if;
  update public.clan_people p set wait_until = t + interval '1 hour'
  where p.user_id = x.user_id;
  perform public.clan_note(m.clan_id, 'kicked', x.user_id, null, t);
  delete from public.clan_members y where y.id = x.id;
  return public.clan_home_at(who, t);
end;
$$;

-- Sobe ou desce um degrau. No mural, value é o cargo novo: 0 Caçador,
-- 1 Capitão, 2 Vice-Mestre.
create function public.clan_role_at(
  who uuid, member uuid, up boolean, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members;
  x public.clan_members;
  target integer;
begin
  if up is null then
    raise exception 'cargo inválido' using errcode = '22023';
  end if;
  m := public.clan_mine(who, 2);
  select * into x from public.clan_members y
  where y.id = member and y.clan_id = m.clan_id;
  if not found then
    perform public.clan_refuse('not_found');
  end if;
  target := public.clan_rank(x.role) + case when up then 1 else -1 end;
  -- Só mexe em quem está abaixo, e o Vice-Mestre só promove até Capitão.
  if public.clan_rank(x.role) >= public.clan_rank(m.role) or target < 0
    or (m.role = 'vice' and target > 1) then
    perform public.clan_refuse('forbidden');
  end if;
  if target = 3 then
    perform public.clan_crown(x.id, t);
  else
    update public.clan_members y
    set role = (array['hunter', 'captain', 'vice'])[target + 1], role_at = t
    where y.id = x.id;
    perform public.clan_note(m.clan_id,
      case when up then 'promoted' else 'demoted' end, x.user_id, target, t);
  end if;
  return public.clan_home_at(who, t);
end;
$$;

-- Só quem desfaz o clã espera 1 hora; os outros podem entrar em outro já.
create function public.clan_disband_at(
  who uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members := public.clan_mine(who, 3);
begin
  update public.clan_people p set wait_until = t + interval '1 hour'
  where p.user_id = who;
  delete from public.clans c where c.id = m.clan_id;
  return public.clan_home_at(who, t);
end;
$$;

---------------------------------------------------------------- Dia a dia

create function public.clan_say_at(
  who uuid, phrase integer, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members;
begin
  if phrase is null or phrase not between 0 and 11 then
    raise exception 'frase inválida' using errcode = '22023';
  end if;
  m := public.clan_mine(who);
  update public.clan_people p set said_at = t
  where p.user_id = who
    and (p.said_at is null or p.said_at <= t - interval '5 seconds');
  if not found then
    perform public.clan_refuse('limit');
  end if;
  perform public.clan_note(m.clan_id, 'phrase', who, phrase, t);
  return public.clan_home_at(who, t);
end;
$$;

create function public.clan_ask_at(
  who uuid, amount integer, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members;
begin
  if amount is null or amount not between 1 and 2 then
    raise exception 'quantidade inválida' using errcode = '22023';
  end if;
  m := public.clan_mine(who);
  update public.clan_people p set asked_at = t
  where p.user_id = who
    and (p.asked_at is null or p.asked_at <= t - interval '8 hours');
  if not found then
    perform public.clan_refuse('limit');
  end if;
  delete from public.clan_asks a where a.member_id = m.id;
  insert into public.clan_asks (clan_id, member_id, want, at)
  values (m.clan_id, m.id, amount, t);
  return public.clan_home_at(who, t);
end;
$$;

-- Passa 1 de fôlego: 15 minutos a mais para quem doa, 15 a menos para quem
-- recebe.
create function public.clan_give_at(
  who uuid, ask uuid, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members := public.clan_mine(who);
  a public.clan_asks;
  p public.clan_people;
  friend uuid;
  today date := public.clan_day(t);
begin
  select * into a from public.clan_asks x where x.id = ask
    and x.clan_id = m.clan_id and x.at > t - interval '8 hours';
  if not found then
    perform public.clan_refuse('not_found');
  end if;
  select x.user_id into friend from public.clan_members x
  where x.id = a.member_id;
  p := public.clan_person(who);
  if friend = who then
    perform public.clan_refuse('forbidden');
  elsif exists (select from public.clan_gifts g
    where g.ask_id = a.id and g.user_id = who) then
    perform public.clan_refuse('already');
  elsif a.got >= a.want then
    -- O pedido já foi atendido.
    perform public.clan_refuse('breath_full');
  elsif p.gift_day = today and p.gifts >= 3 then
    perform public.clan_refuse('limit');
  end if;

  -- Segura as duas linhas em ordem, criando a que faltar, como em ranked_start.
  insert into public.ranked_breath as b (user_id, full_at)
  select x, t from unnest(array[who, friend]) x order by x
  on conflict (user_id) do update set full_at = b.full_at;
  if (public.ranked_breath_state(who, t) ->> 'left')::integer < 1 then
    perform public.clan_refuse('no_breath');
  elsif (public.ranked_breath_state(friend, t) ->> 'left')::integer >= 5 then
    perform public.clan_refuse('breath_full');
  end if;
  update public.ranked_breath b set full_at = case when b.user_id = who
    then greatest(b.full_at, t) + interval '15 minutes'
    else b.full_at - interval '15 minutes' end
  where b.user_id in (who, friend);
  -- Doou o último: sai da fila de duelos, e a próxima procura avisa que falta
  -- fôlego. Se a linha está presa, ranked_debt resolve.
  if (public.ranked_breath_state(who, t) ->> 'left')::integer < 1 then
    delete from public.duel_queue q where q.user_id in (
      select x.user_id from public.duel_queue x where x.user_id = who
      for update skip locked
    );
  end if;

  insert into public.clan_gifts (ask_id, user_id) values (a.id, who);
  update public.clan_asks x set got = x.got + 1 where x.id = a.id;
  update public.clan_people x set gold = x.gold + 10, gift_day = today,
    gifts = case when x.gift_day = today then x.gifts else 0 end + 1
  where x.user_id = who;
  perform public.clan_note(m.clan_id, 'gift', who, 1, t);
  return public.clan_home_at(who, t);
end;
$$;

-- Paga os marcos alcançados a quem deu 60 golpes ou mais na semana neste clã,
-- mesmo que já tenha saído. Repetir não paga de novo.
create function public.clan_pay(clan uuid, w date, reached integer)
returns void
language plpgsql
set search_path = ''
as $$
begin
  perform 1 from public.clan_people p where p.user_id in (
    select b.user_id from public.clan_blows b
    where b.clan_id = clan and b.week = w and b.blows >= 60
  ) order by p.user_id for no key update;
  with paid as (
    insert into public.clan_prizes (user_id, week, goal)
    select b.user_id, w, goal
    from public.clan_blows b cross join generate_series(1, reached) goal
    where b.clan_id = clan and b.week = w and b.blows >= 60
    on conflict (user_id, week, goal) do nothing
    returning user_id, goal
  )
  update public.clan_people p set gold = p.gold + x.gold
  from (
    select user_id, sum((array[50, 75, 125])[goal])::integer gold
    from paid group by user_id
  ) x
  where p.user_id = x.user_id;
end;
$$;

-- [reps] é o total de hoje no aparelho; repetir a chamada não soma de novo.
create function public.clan_strike_at(
  who uuid, reps jsonb, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m public.clan_members;
  c public.clans;
  r public.clan_reps;
  pushes integer := public.clan_number(reps, 'pushUp', 2000);
  sits integer := public.clan_number(reps, 'sitUp', 2000);
  squats integer := public.clan_number(reps, 'squat', 2000);
  w date;
  today date;
  slot integer;
  fresh integer;
  given public.clan_blows;
  slots integer;
  worth integer;
  goal integer;
begin
  m := public.clan_mine(who);
  select * into c from public.clans x where x.id = m.clan_id;
  -- Se esperou a vez na virada da semana, vale já a semana nova.
  w := greatest(public.clan_week(t), c.rift_week);
  today := greatest(public.clan_day(t), w);
  slot := today - w + 1;

  insert into public.clan_reps as x (user_id, day, push_up, sit_up, squat)
  values (who, today, pushes, sits, squats)
  on conflict (user_id) do update set
    day = excluded.day,
    push_up = case when x.day = excluded.day
      then greatest(x.push_up, excluded.push_up) else excluded.push_up end,
    sit_up = case when x.day = excluded.day
      then greatest(x.sit_up, excluded.sit_up) else excluded.sit_up end,
    squat = case when x.day = excluded.day
      then greatest(x.squat, excluded.squat) else excluded.squat end
  returning * into r;

  -- Golpes de hoje que ainda não foram dados, neste clã nem em outro.
  fresh := least(120, 3 * r.push_up + 2 * r.sit_up + 4 * r.squat) - (
    select coalesce(sum(b.days[slot]), 0) from public.clan_blows b
    where b.user_id = who and b.week = w
  );
  if fresh > 0 then
    -- O que é de semana passada já foi pago.
    delete from public.clan_blows b where b.user_id = who and b.week < w;
    delete from public.clan_prizes x where x.user_id = who and x.week < w;
    insert into public.clan_blows (clan_id, week, user_id)
    values (c.id, w, who) on conflict do nothing;
    update public.clan_blows b set days[slot] = b.days[slot] + fresh
    where b.clan_id = c.id and b.week = w and b.user_id = who
    returning * into given;

    -- São 4 dias por pessoa: os que ela usou só em outro clã saem da conta.
    select 4 - count(distinct i) into slots
    from public.clan_blows b, generate_series(1, 7) i
    where b.user_id = who and b.week = w and b.clan_id <> c.id
      and b.days[i] > 0 and given.days[i] = 0;
    select coalesce(sum(x.d), 0) into worth from (
      select d from unnest(given.days) d order by d desc
      limit greatest(0, slots)
    ) x;
    worth := greatest(worth, given.blows);

    if worth > given.blows then
      update public.clan_blows b set blows = worth
      where b.clan_id = c.id and b.week = w and b.user_id = who;
      if c.rift_week is distinct from w then
        c.rift_hp := 240 * greatest(3, c.members);
        c.rift_damage := 0;
        c.rift_reached := 0;
      end if;
      c.rift_damage := c.rift_damage + worth - given.blows;
      goal := c.rift_reached;
      while goal < 3
        and c.rift_damage * 100 >= c.rift_hp * (array[40, 70, 100])[goal + 1]
      loop
        goal := goal + 1;
        c.xp := c.xp + goal;
        perform public.clan_note(c.id, 'goal', null,
          (array[40, 70, 100])[goal], t);
      end loop;
      update public.clans x set rift_week = w, rift_hp = c.rift_hp,
        rift_damage = c.rift_damage, rift_reached = goal, xp = c.xp
      where x.id = c.id;
      -- Sempre, e não só no marco novo: quem chega a 60 depois também ganha.
      perform public.clan_pay(c.id, w, goal);
    end if;
  end if;
  return public.clan_home_at(who, t);
end;
$$;

-- Aparência nova, no clã e nos pedidos abertos. Sem clã não é erro.
create function public.clan_card_at(
  who uuid, card jsonb, t timestamptz default clock_timestamp()
)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  answer jsonb;
begin
  card := public.duel_card(card);
  perform public.clan_hold(who);
  update public.clan_members m set card = $2 where m.user_id = who;
  answer := public.clan_home_at(who, t);
  -- A pessoa por último: depois dela não se pode mais segurar um clã. A
  -- resposta não mostra a aparência dos próprios pedidos.
  perform public.clan_person(who);
  update public.clan_requests r set card = $2 where r.user_id = who;
  return answer;
end;
$$;

create function public.clan_report_at(
  who uuid, clan uuid, member uuid, reason text,
  t timestamptz default clock_timestamp()
)
returns void
language plpgsql
set search_path = ''
as $$
declare
  c public.clans;
  x public.clan_members;
  -- Começo do dia, em Brasília.
  since timestamptz := public.clan_day(t)::timestamp
    at time zone 'America/Sao_Paulo';
begin
  if reason is null
    or reason not in ('name', 'description', 'behavior', 'cheating')
    or (clan is null and member is null) then
    raise exception 'denúncia inválida' using errcode = '22023';
  end if;
  if member is not null then
    select * into x from public.clan_members y where y.id = member;
  end if;
  select * into c from public.clans y where y.id = coalesce(clan, x.clan_id);
  if c.id is null
    or (member is not null and x.clan_id is distinct from c.id) then
    perform public.clan_refuse('not_found');
  elsif x.user_id = who then
    perform public.clan_refuse('forbidden');
  end if;
  perform public.clan_person(who);
  if exists (
    select from public.clan_reports r where r.reporter = who and r.at >= since
      and r.clan_id = c.id and r.target is not distinct from x.user_id
      and r.reason = $4
  ) then
    perform public.clan_refuse('already');
  elsif (select count(*) from public.clan_reports r
    where r.reporter = who and r.at >= since) >= 10 then
    perform public.clan_refuse('limit');
  end if;
  begin
    insert into public.clan_reports (at, reporter, clan_id, clan_name,
      clan_description, target, target_name, reason)
    values (t, who, c.id, c.name, c.description, x.user_id,
      x.card ->> 'name', $4);
  exception when foreign_key_violation then
    -- A pessoa denunciada apagou a conta neste instante.
    perform public.clan_refuse('not_found');
  end;
  -- Seis meses bastam para a moderação.
  delete from public.clan_reports r where r.id in (
    select y.id from public.clan_reports y where y.at < t - interval '180 days'
    limit 100 for update skip locked
  );
end;
$$;

---------------------------------------------------------------- Busca

create function public.clan_search_at(who uuid, query text, open_only boolean)
returns jsonb
language plpgsql
stable
set search_path = ''
as $$
declare
  mine integer := public.clan_best(who);
  said text := btrim(left(coalesce(query, ''), 60));
  plain text := public.clan_plain(said);
  sought tsquery;
  found_ones public.clans[];
begin
  open_only := coalesce(open_only, false);
  if said = '' then
    -- Os mais ativos primeiro: quem bateu mais na Fenda mais recente.
    found_ones := array(
      select c from public.clans c
      where not c.hidden and c.entry <> 'closed' and c.members < 30
        and c.min_runes <= mine and (not open_only or c.entry = 'open')
      order by c.rift_week desc nulls last, c.rift_damage desc,
        c.members desc, c.id
      limit 30
    );
  elsif said like '#%' then
    found_ones := array(
      select c from public.clans c
      where c.tag = upper(btrim(substr(said, 2))) and not c.hidden
        and (not open_only or (c.entry = 'open' and c.members < 30
          and c.min_runes <= mine))
    );
  elsif plain <> '' then
    select string_agg('''' || word || ''':*', ' & ')::tsquery into sought
    from unnest(string_to_array(plain, ' ')) word;
    found_ones := array(
      select c from public.clans c
      where c.words @@ sought and not c.hidden
        and (not open_only or (c.entry = 'open' and c.members < 30
          and c.min_runes <= mine))
      order by public.clan_plain(c.name) = plain desc,
        c.rift_week desc nulls last, c.rift_damage desc, c.members desc, c.id
      limit 30
    );
  end if;
  return (
    select coalesce(jsonb_agg(public.clan_brief(x.c) order by x.place), '[]')
    from (
      select place, found_ones[place] c
      from generate_subscripts(found_ones, 1) place
    ) x
  );
end;
$$;

---------------------------------------------------------------- Para o app

create function public.clan_home()
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_home_at(public.clan_me()) $$;

create function public.clan_search(query text, open_only boolean)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_search_at(public.clan_me(), $1, $2) $$;

create function public.clan_view(id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.clans;
begin
  perform public.clan_me();
  select * into c from public.clans x where x.id = $1;
  if not found then
    perform public.clan_refuse('not_found');
  end if;
  return public.clan_brief(c) || jsonb_build_object(
    'description', case when c.hidden then '' else c.description end,
    'members', public.clan_roster(c.id, null)
  );
end;
$$;

create function public.clan_create(
  name text, description text, crest jsonb, entry text, min_runes integer,
  card jsonb
)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_create_at(public.clan_me(), $1, $2, $3, $4, $5, $6) $$;

create function public.clan_edit(
  name text, description text, crest jsonb, entry text, min_runes integer
)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_edit_at(public.clan_me(), $1, $2, $3, $4, $5) $$;

create function public.clan_join(id uuid, card jsonb)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_join_at(public.clan_me(), $1, $2) $$;

create function public.clan_cancel(id uuid)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_cancel_at(public.clan_me(), $1) $$;

create function public.clan_answer(request uuid, accept boolean)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_answer_at(public.clan_me(), $1, $2) $$;

create function public.clan_leave()
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_leave_at(public.clan_me()) $$;

create function public.clan_kick(member uuid)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_kick_at(public.clan_me(), $1) $$;

create function public.clan_role(member uuid, up boolean)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_role_at(public.clan_me(), $1, $2) $$;

create function public.clan_disband()
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_disband_at(public.clan_me()) $$;

create function public.clan_say(phrase integer)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_say_at(public.clan_me(), $1) $$;

create function public.clan_ask(amount integer)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_ask_at(public.clan_me(), $1) $$;

create function public.clan_give(ask uuid)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_give_at(public.clan_me(), $1) $$;

create function public.clan_strike(reps jsonb)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_strike_at(public.clan_me(), $1) $$;

create function public.clan_card(card jsonb)
returns jsonb language sql security definer set search_path = ''
as $$ select public.clan_card_at(public.clan_me(), $1) $$;

create function public.clan_report(clan uuid, member uuid, reason text)
returns void language sql security definer set search_path = ''
as $$ select public.clan_report_at(public.clan_me(), $1, $2, $3) $$;

-- Tudo fechado, inclusive as peças internas; depois abre só o que o app chama.
do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as sig, p.proname as named
    from pg_catalog.pg_proc p
    where p.pronamespace = 'public'::regnamespace and p.proname like 'clan\_%'
  loop
    execute format('revoke all on function %s from public, anon, authenticated',
      f.sig);
    if f.named in ('clan_home', 'clan_search', 'clan_view', 'clan_create',
      'clan_edit', 'clan_join', 'clan_cancel', 'clan_answer', 'clan_leave',
      'clan_kick', 'clan_role', 'clan_disband', 'clan_say', 'clan_ask',
      'clan_give', 'clan_strike', 'clan_card', 'clan_report') then
      execute format('grant execute on function %s to authenticated', f.sig);
    end if;
  end loop;
end $$;
