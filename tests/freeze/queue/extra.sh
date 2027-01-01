#!/bin/bash
set -u
run(){
 local d="$SAIDA/$1" rc
 export XDG_DATA_HOME="$R/perfil/teste-$1"
 mkdir -p "$d" "$XDG_DATA_HOME"
 local args=()
 if [ "$#" -gt 3 ] && [ "$4" != "-" ]; then args=("$4" "$SAIDA/controle/$4.cfg"); fi
 timeout 1300 "$GODOT" --headless --fixed-fps "$3" --path . --script res://tests/freeze/robot.gd -- "$d" "$2" teclado "${1%[BC]}" "${args[@]}" >"$d/jogo.log" 2>&1
 rc=$?
 echo "$1 $2 $3 $rc" >>"$SAIDA/status.log"
}
export -f run
printf '%s\n' 'controle 740 60' 'bloqueio 8079 30' 'troca 829 144' 'agua 740 60' 'fuga 740 60' 'tudo 740 60' | xargs -P 6 -n3 bash -c 'run "$@"' _
{ echo "bloqueioB 24974 60 -"; echo "bloqueioC 16347 144 -"; echo "agua3 740 60 -"; echo "pausa 740 60 -"; for i in $(seq 2 26); do if [ -f "$SAIDA/controle/$i.cfg" ]; then if [ "$i" = 25 ]; then echo "salvo25 33134 30 25"; else echo "salvo$i 740 60 $i"; fi; fi; done; } | xargs -r -P 6 -n4 bash -c 'run "$@"' _
sort "$SAIDA/status.log"
grep -hE 'RESULTADO PAROU|SCRIPT ERROR' "$SAIDA"/*/jogo.log | head -10
test "$(wc -l < "$SAIDA/status.log")" = 35 && ! grep -qv ' 0$' "$SAIDA/status.log"
