#!/bin/bash
# prova.py copia esta pasta para a raiz do projeto.
set -u
bot=tests/robot/robot.gd
{
 sha256sum "$bot"
 echo "Escrita de propriedades (esperadas apenas no evento e RNG do robô)"
 grep -nE '[.][[:alnum:]_]+[[:space:]]*[-+*/]?=[^=]' "$bot"
 echo "Operações em nós, setters ou chamadas indiretas no jogo"
 if grep -nE '[.](set|set_.*|call|call_deferred|emit_signal|add_child|remove_child|queue_free|translate|rotate|move_and_slide)\(' "$bot" | grep -Ev '^[0-9]+:[ ]+(iniciar\.call_deferred\(\)|if teste\.call\(\): return true|while not teste\.call\(\):)$'; then exit 1; else echo "Nenhuma"; fi
 echo "Eventos, atribuições de propriedades, chamadas e acessos externos para revisão"
 grep -nE 'Input|[.][a-zA-Z_]+[[:space:]]*=[^=]|[.][a-zA-Z_]+\(' "$bot"
} > "$SAIDA/auditoria.txt"
run(){
 local d="$SAIDA/$1-$2" rc
 export XDG_DATA_HOME="$R/perfil/$1-$2"
 mkdir -p "$d" "$XDG_DATA_HOME"
 timeout 1500 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --disable-render-loop --audio-driver Dummy --resolution 1280x720 --fixed-fps "${3:-60}" --path . --script res://tests/robot/robot.gd -- "$d" "$1" "$2" "${4:-jogar}" "$3" >"$d/jogo.log" 2>&1
 rc=$?
 echo "$1 $2 $rc" >>"$SAIDA/status.log"
}
export -f run
for par in 795:30 740:60 829:144; do
 for modo in teclado comando; do echo "${par%:*} $modo ${par#*:}"; done
done | xargs -P 6 -n3 bash -c 'run "$@"' _
run 101 teclado 60 jogar
run 3 controle 60 parado
ok=0
esperas=0
falha=0
for d in "$SAIDA"/*-teclado "$SAIDA"/*-comando "$SAIDA"/3-controle; do
 log="$d/jogo.log"
 nome=$(basename "$d")
 rc=$(awk -v n="$nome" '$1"-"$2==n{print $3}' "$SAIDA/status.log")
 n=$(grep -c "^ESPERA DESBLOQUEADA " "$log")
 esperas=$((esperas+n))
 echo "$nome esperas=$n contornos=$(grep -c "^CONTORNO " "$log")"
 fotos=$(grep -c '^FOTO .*rc=0' "$log")
 etapas=$(grep -c '^ETAPA ' "$log")
 echo "$nome $(grep -m1 '^PARTIDA ' "$log") rc=$rc etapas=$etapas fotos=$fotos entradas=$(grep -c '^INPUT ' "$log")"
 grep -m1 NVIDIA "$log" || falha=1
 grep '^RESULTADO ' "$log" || falha=1
 if grep -m1 -E 'SCRIPT ERROR|Parse Error|llvmpipe' "$log"; then falha=1; fi
 if [ "$rc" = 0 ] && grep -q '^RESULTADO TITULO' "$log"; then
   [ "$etapas" = 28 ] && [ "$fotos" = 28 ] && [ -s "$d/27-titulo.jpg" ] || falha=1
   if [ "$nome" != 101-teclado ]; then ok=$((ok+1)); fi
 else
   [ "$rc" = 1 ] && [ "$fotos" = "$((etapas+1))" ] && [ -s "$d/parou.jpg" ] || falha=1
 fi
done
grep -q '^3 controle 1$' "$SAIDA/status.log" && grep -q 'parado_s=50.*motivo=sem progresso' "$SAIDA/3-controle/jogo.log" || falha=1
grep -q "^RESULTADO TITULO" "$SAIDA/101-teclado/jogo.log" && grep -q "^101 teclado 0$" "$SAIDA/status.log" || falha=1
echo "esperas_desbloqueadas=$esperas 101 separado da matriz"
echo "Total de partidas=$(grep -Ec ' (teclado|comando) ' "$SAIDA/status.log") títulos=$ok controle=1 falha_de_prova=$falha"
[ "$ok" -ge 5 ] && [ "$falha" = 0 ]
