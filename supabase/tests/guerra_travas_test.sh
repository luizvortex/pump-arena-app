#!/usr/bin/env bash
# Chamadas ao mesmo tempo na guerra de clãs: nada trava nem conta errado.
# Uso, com PGHOST e afins apontando para um Postgres de teste:
#   createdb guerra && psql -d guerra -f supabase/tests/guerra_test.sql
#   bash supabase/tests/guerra_travas_test.sh guerra
set -euo pipefail
db=$1
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
psql -Xq -v ON_ERROR_STOP=1 -d "$db" -c "
  delete from public.clans; delete from public.clan_wars;
  select teste.cla(1000 + c * 10, 1003 + c * 10, 'Clan ' || c)
  from generate_series(0, 5) c" >/dev/null
for round in 0 1 2; do
  for c in 0 1 2 3 4 5; do
    for p in 0 1 2 3; do
      n=$((1000 + c * 10 + p))
      lead=$((1000 + c * 10))
      day=$((round * 5))
      {
        for i in 1 2 3 4 5 6 7 8; do
          [ "$p" = 0 ] && echo "do \$\$ begin perform public.clan_war_find_at(teste.id($lead), teste.h('$day days')); exception when raise_exception or sqlstate 'PC001' then null; end \$\$;"
          echo "select teste.bate($n, $((i * 5)), '$((day + 1)) days');"
          echo "select teste.guerra($n, '$((day + 1)) days');"
        done
      } | psql -Xq -d "$db" >/dev/null 2>>"$out/erros" &
    done
  done
  wait
  for c in 0 1 2 3 4 5; do
    for p in 0 1 2 3; do
      n=$((1000 + c * 10 + p))
      echo "select teste.guerra($n, '$((round * 5 + 4)) days'); select teste.guerra($n, '$((round * 5 + 4)) days');" |
        psql -Xq -d "$db" >/dev/null 2>>"$out/erros" &
    done
  done
  wait
done
if [ -s "$out/erros" ]; then
  sort "$out/erros" | uniq -c | head
  exit 1
fi
psql -Xq -v ON_ERROR_STOP=1 -d "$db" -c "do \$\$ begin
  assert (select count(*) from public.clan_wars where closed) >= 6, 'poucas guerras';
  assert not exists (select from public.clan_war_sides where not settled), 'ficou aberta';
  assert not exists (select war_id from public.clan_war_people group by war_id
    having count(*) <> 8), 'gente a mais';
  -- Cada pessoa bateu 120 em um dia de cada guerra em que esteve.
  assert not exists (select from public.clan_war_people p
    where public.clan_war_worth(days) > 120), 'golpe em dobro';
  assert not exists (select from public.clan_war_people where not paid), 'sem pagar';
end \$\$"
echo "travas da guerra OK"
