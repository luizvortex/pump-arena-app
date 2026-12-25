-- Correções nos duelos e na ranqueada, já aplicados. Não depende do clã.

---------------------------------------------------------------- Fôlego

-- Quem está na fila pode gastar o último fôlego antes de o rival chegar, doando
-- no clã. Aqui ranked_start já cobrou, com as duas linhas seguras: faltar mais
-- de 5 fôlegos é ter duelado sem nenhum.
create function public.ranked_debt()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  owing uuid[] := array(
    select x.user_id from public.ranked_breath x
    where x.user_id in (new.player_a, new.player_b)
      and x.full_at > clock_timestamp() + interval '75 minutes'
  );
begin
  if new.player_b = any (owing) then
    raise exception 'sem fôlego' using errcode = 'PA001';
  elsif new.player_a = any (owing) then
    -- Para duel_find, é como o rival que apagou a conta: quem chamou não tem
    -- culpa e entra na fila.
    raise exception 'rival sem fôlego' using errcode = 'foreign_key_violation';
  end if;
  return null;
end;
$$;

-- Os gatilhos rodam em ordem alfabética: este vem depois de ranked_start.
create trigger ranked_start_debt after insert on public.duels
  for each row execute function public.ranked_debt();

---------------------------------------------------------------- Limpeza

-- Os abertos são poucos; assim ninguém percorre o histórico para achá-los.
create index duels_open_a on public.duels (player_a) where settled_at is null;
create index duels_open_b on public.duels (player_b) where settled_at is null;
create index duels_settled on public.duels (settled_at)
  where settled_at is not null;

-- Cada duelo novo leva embora até 10 fechados há mais de 30 dias. O resultado só
-- é pedido pela tela do próprio duelo, logo depois dele; runas, vitórias e
-- derrotas ficam em ranked. Aberto não sai: ainda falta contar para alguém.
create function public.duel_prune()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  delete from public.duels d where d.id in (
    select x.id from public.duels x
    where x.settled_at < clock_timestamp() - interval '30 days'
    order by x.settled_at limit 10 for update skip locked
  );
  return null;
end;
$$;

create trigger duel_prune after insert on public.duels
  for each row execute function public.duel_prune();

-- Os dois apagaram a conta: o duelo não é de mais ninguém.
create function public.duel_orphan()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.duels d where d.id = new.id;
  return null;
end;
$$;

create trigger duel_orphan after update of player_a, player_b on public.duels
  for each row when (new.player_a is null and new.player_b is null)
  execute function public.duel_orphan();

delete from public.duels where player_a is null and player_b is null;

---------------------------------------------------------------- Nome

-- A mesma de antes, sem deixar passar nome invisível nem escrito ao contrário.
-- Só vale para cartão novo; os guardados ficam como estão.
create or replace function public.duel_card(card jsonb)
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
    -- Largura zero e direção do texto somem. O que une emojis fica.
    shown := regexp_replace(card ->> 'name',
      '[\u00AD\u061C\u180E\u200B\u200E\u200F\u202A-\u202E\u2060-\u206F\uFEFF]',
      '', 'g');
    shown := regexp_replace(shown,
      '[[:cntrl:][:space:]\u0080-\u00A0\u1680\u2000-\u200A\u2028\u2029\u202F\u205F\u3000]+',
      ' ', 'g');
    shown := btrim(left(btrim(shown), 16));
    -- Sobrou só o que não se vê sozinho.
    if shown ~ '^[ \u034F\u115F\u1160\u17B4\u17B5\u200C\u200D\u2800\u3164\uFE00-\uFE0F\uFFA0]*$' then
      shown := null;
    end if;
  end if;
  return jsonb_build_object(
    'name', coalesce(shown, 'Caçador'),
    'avatar', case when jsonb_typeof(card -> 'avatar') = 'object'
      then card -> 'avatar' else '{}' end,
    'class', case when jsonb_typeof(card -> 'class') = 'string'
      then left(card ->> 'class', 20) else '' end
  );
end;
$$;

-- Peças internas: ninguém chama de fora.
revoke all on function public.ranked_debt() from public, anon, authenticated;
revoke all on function public.duel_prune() from public, anon, authenticated;
revoke all on function public.duel_orphan() from public, anon, authenticated;
revoke all on function public.duel_card(jsonb) from public, anon, authenticated;
