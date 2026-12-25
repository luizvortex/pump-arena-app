#!/bin/bash
# Duas chamadas no mesmo instante não podem travar uma à outra. Precisa de um
# Postgres em que se possa criar banco (PGHOST, PGPORT, PGUSER); depois do
# cla_test.sql, que deixa os ajudantes prontos:
#   createdb travas && psql -v ON_ERROR_STOP=1 -d travas -f supabase/tests/cla_test.sql
#   PGDATABASE=travas bash supabase/tests/travas_test.sh
run() { psql -XqAt -v ON_ERROR_STOP=1 "$@" 2>&1; }
out=$(mktemp); trap 'rm -f "$out"' EXIT
run -c "delete from public.duels; delete from public.duel_queue; select teste.limpa();
  insert into auth.users select teste.id(n) from generate_series(1, 3) n on conflict do nothing" >/dev/null

echo "apagar a conta enquanto o rival fecha o duelo"
run -c "select teste.sou(1)" -c "select public.duel_find('squat', '{}')" \
  -c "select teste.sou(2)" -c "select public.duel_find('squat', '{}')" \
  -c "update public.duels set starts_at = now() - interval '80 seconds'" >/dev/null
duel=$(run -c "select id from public.duels")
# Só abre a janela: segura os pontos do rival, lidos antes dos de quem apaga.
run -c "begin; select 1 from public.duel_profiles where user_id = teste.id(1) for update;
  select pg_sleep(1.5); commit" >/dev/null &
sleep 0.4
run -c "select teste.sou(1)" -c "select public.duel_finish('$duel', 10)" >>"$out" &
sleep 0.4
run -c "select teste.sou(2)" -c "select public.delete_account()" >>"$out" &
wait

echo "mudar a aparência enquanto entra em um clã por outro aparelho"
clan=$(run -c "select teste.funda(3, t => now())")
run -c "begin; select teste.entra(1, '$clan', now()); select pg_sleep(1.2); commit" >/dev/null &
sleep 0.4
run -c "select public.clan_card_at(teste.id(1), '{}')" >>"$out" &
sleep 0.4
# Como um golpe que paga prêmio: segura o clã e depois a pessoa.
run -c "begin; select 1 from public.clans for no key update; select pg_sleep(0.3);
  select 1 from public.clan_people where user_id = teste.id(1) for no key update; commit" >>"$out" &
wait

if grep ERROR "$out"; then exit 1; fi
[ "$(run -c "select count(*) from auth.users where id = teste.id(2)")" = 0 ] || exit 1
echo OK
