#!/bin/bash
# Quatro celulares ao mesmo tempo: entrar, trocar de sala, confirmar, contar e
# apagar a conta não podem travar um ao outro. Depois do amigos_test.sql:
#   createdb amigos && psql -v ON_ERROR_STOP=1 -d amigos -f supabase/tests/amigos_test.sql
#   PGDATABASE=amigos bash supabase/tests/amigos_travas_test.sh
run() { psql -XqAt -v ON_ERROR_STOP=1 "$@" 2>&1; }
out=$(mktemp); trap 'rm -f "$out"' EXIT
run -c "delete from public.rooms; delete from auth.users;
  insert into auth.users select teste.id(n) from generate_series(1, 5) n" >/dev/null
echo "quatro pessoas em volta de duas salas"
one=$(run -c "select public.room_open_at(teste.id(1), 4, 'squat', '{}')->'room'->>'code'")
two=$(run -c "select public.room_open_at(teste.id(2), 4, 'squat', '{}')->'room'->>'code'")
for n in 1 2 3 4; do
  for i in $(seq 30); do
    [ $(((i + n) % 2)) = 0 ] && code=$one || code=$two
    echo "do \$\$ begin
      perform public.room_join_at(teste.id($n), '$code', null, '{}');
      exception when sqlstate 'PF001' then null; end \$\$;
      do \$\$ begin perform public.room_ready_at(teste.id($n), true);
      exception when sqlstate 'PF001' then null; end \$\$;
      select public.room_state_at(teste.id($n));"
  done | run >>"$out" &
done
wait
echo "todos confirmam, contam e terminam juntos, e um apaga a conta"
run -c "delete from public.rooms" >/dev/null
code=$(run -c "select public.room_open_at(teste.id(1), 4, 'squat', '{}')->'room'->>'code'")
for n in 2 3 4; do run -c "select public.room_join_at(teste.id($n), '$code', null, '{}')" >/dev/null & done; wait
for n in 1 2 3 4; do run -c "select public.room_ready_at(teste.id($n), true)" >>"$out" & done; wait
[ "$(run -c "select round from public.rooms where starts_at is not null")" = 1 ] || { echo "não começou"; exit 1; }
room=$(run -c "update public.rooms set starts_at = now() - interval '61 seconds' returning id")
for n in 1 2 3 4; do
  { for i in $(seq 15); do echo "select public.room_count_at(teste.id($n), '$room', 1, $((n * 5 + i)), false);"; done
    [ $n = 4 ] && echo "delete from auth.users where id = teste.id(4);" ||
      echo "select public.room_count_at(teste.id($n), '$room', 1, 40, true);"; } | run >>"$out" &
done
wait
if grep ERROR "$out"; then exit 1; fi
# O app repete a pergunta até fechar.
run -c "select public.room_count_at(teste.id(1), '$room', 1, 40, true)" >/dev/null
got=$(run -c "select jsonb_agg(x order by x) from public.rooms, jsonb_array_elements(result->'reps') x")
[ "$got" = "[35, 40, 40, 40]" ] || { echo "placar: $got"; exit 1; }
echo "vinte e quatro pessoas procuram ao mesmo tempo"
run -c "delete from public.rooms; delete from auth.users;
  insert into auth.users select teste.id(n) from generate_series(1, 24) n" >/dev/null
: >"$out"
for n in $(seq 24); do
  {
    echo "do \$\$ begin perform public.room_open_at(teste.id($n), 4, 'squat', '{}'); end \$\$;"
    for i in $(seq 25); do
      [ "$i" = 1 ] && echo "do \$\$ begin perform public.room_seek_at(teste.id($n), true); end \$\$;"
      echo "do \$\$ begin perform public.room_state_at(teste.id($n)); perform pg_sleep(0.03); end \$\$;"
    done
  } | run >>"$out" &
done
wait
if grep ERROR "$out"; then exit 1; fi
got=$(run -c "select count(*) || ' ' || count(starts_at) || ' ' ||
  (select count(*) from public.room_seats) from public.rooms")
[ "$got" = "6 6 24" ] || { echo "salas: $got"; exit 1; }
echo OK
