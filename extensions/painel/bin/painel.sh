#!/bin/sh
# Painel relogio + clima animado + cotacoes para Kindle com jailbreak
export PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH
DIR=/mnt/us/extensions/painel
FBINK=/mnt/us/libkh/bin/fbink
ICONS=$DIR/icons
# ---------- valores padrao (personalize em config.sh) ----------
LAT=-23.5505
LON=-46.6333
CIDADE="São Paulo"
FUSO_POSIX='<-03>3'             # fuso no formato POSIX (Brasilia = <-03>3)
FUSO_API="America/Sao_Paulo"    # fuso no formato da Open-Meteo
WEATHER_EVERY=1800      # segundos entre buscas de clima
COTACAO_EVERY=600       # segundos entre cotacoes
MOSTRAR_DOLAR=1
MOSTRAR_BTC=1
FULL_EVERY=10           # flash completo a cada N minutos (limpa fantasmas)
ANIMAR=1                # 1 = icone animado, 0 = icone parado
ANIM_DELAY=1            # segundos entre quadros da animacao
VENTO_FORTE=30          # km/h: acima disso, ceu limpo/nublado vira icone de vento
[ -f "$DIR/config.sh" ] && . "$DIR/config.sh"
export TZ="$FUSO_POSIX"
FUSO_URL=$(echo "$FUSO_API" | sed 's#/#%2F#g')

# posicao do icone (360x360)
IX=60
IY=540

PIDF=/tmp/painel.pid
CACHE=/var/tmp/painel_weather.json
echo $$ > "$PIDF"

LOG=$DIR/painel.log
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }
[ -f "$LOG" ] && [ $(wc -c < "$LOG") -gt 200000 ] && mv "$LOG" "$LOG.old"

# ---------- fonte ----------
FONT=""
for f in "$DIR/font.ttf" \
         /usr/java/lib/fonts/Amazon-Ember-Bold.ttf \
         /usr/java/lib/fonts/Futura-Medium.ttf \
         /usr/java/lib/fonts/Bookerly-Bold.ttf ; do
  [ -f "$f" ] && { FONT="$f"; break; }
done
[ -z "$FONT" ] && FONT=$(ls /usr/java/lib/fonts/*.ttf /mnt/us/fonts/*.ttf 2>/dev/null | head -n 1)
FONT_R=/usr/java/lib/fonts/Amazon-Ember-Regular.ttf
[ -f "$FONT_R" ] || FONT_R="$FONT"
log "inicio pid=$$ fonte='$FONT'"

# ---------- suporte a imagem / forma de onda rapida ----------
IMG=0; WFM=""
if [ -f "$ICONS/sol_1.png" ]; then
  if $FBINK -q -b -g file="$ICONS/sol_1.png",x=$IX,y=$IY 2>>"$LOG"; then
    IMG=1
    $FBINK -q -b -W DU -g file="$ICONS/sol_1.png",x=$IX,y=$IY 2>/dev/null && WFM="-W DU"
  fi
fi
log "imagem=$IMG waveform='$WFM'"

# ---------- energia / rede ----------
# O sistema as vezes desfaz o "nao descansar"; por isso reafirmamos a cada minuto
keep_awake() {
  lipc-set-prop com.lab126.powerd preventScreenSaver 1 2>/dev/null
  lipc-set-prop com.lab126.powerd touchScreenSaverTimeout 1 2>/dev/null
}
keep_awake
log "preventScreenSaver=$(lipc-get-prop com.lab126.powerd preventScreenSaver 2>&1) estado=$(lipc-get-prop com.lab126.powerd state 2>&1)"
lipc-set-prop com.lab126.cmd wirelessEnable 1 2>/dev/null

cleanup() {
  log "parando"
  [ -n "$WATCH" ] && kill "$WATCH" 2>/dev/null
  lipc-set-prop com.lab126.powerd preventScreenSaver 0
  rm -f "$PIDF"
  exit 0
}
trap cleanup INT TERM

# Botao liga/desliga: desliga o painel e o Kindle volta ao normal
MAIN=$$
( lipc-wait-event com.lab126.powerd goingToScreenSaver >/dev/null 2>&1 && { log "descanso de tela acionado (botao ou tempo) prevent=$(lipc-get-prop com.lab126.powerd preventScreenSaver 2>&1): saindo"; kill -TERM $MAIN; } ) &
WATCH=$!

# ---------- clima ----------
URL="api.open-meteo.com/v1/forecast?latitude=$LAT&longitude=$LON&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m,is_day&daily=temperature_2m_max,temperature_2m_min&timezone=$FUSO_URL&forecast_days=1"

fetch_weather() {
  tmp=/var/tmp/painel_w.tmp
  rm -f "$tmp"
  if command -v curl >/dev/null 2>&1; then
    curl -s -m 20 "https://$URL" -o "$tmp" || curl -s -m 20 "http://$URL" -o "$tmp"
  fi
  if ! grep -q '"current":' "$tmp" 2>/dev/null; then
    wget -q -T 20 -O "$tmp" "http://$URL"
  fi
  if grep -q '"current":' "$tmp" 2>/dev/null; then
    mv "$tmp" "$CACHE"; W_OK=1; W_TIME=$(date +%H:%M); log "clima ok"
  else
    W_OK=0; log "falha ao buscar clima"
  fi
}

# ---------- bitcoin ----------
fetch_btc() {
  r=$(curl -s -m 15 "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd&include_24hr_change=true" 2>/dev/null)
  P=$(echo "$r" | sed -n 's/.*"usd":\([0-9.]*\).*/\1/p')
  CH=$(echo "$r" | sed -n 's/.*"usd_24h_change":\([-0-9.]*\).*/\1/p')
  if [ -z "$P" ]; then
    r=$(curl -s -m 15 "https://api.binance.com/api/v3/ticker/24hr?symbol=BTCUSDT" 2>/dev/null)
    P=$(echo "$r" | sed -n 's/.*"lastPrice":"\([0-9.]*\)".*/\1/p')
    CH=$(echo "$r" | sed -n 's/.*"priceChangePercent":"\([-0-9.]*\)".*/\1/p')
  fi
  if [ -n "$P" ]; then BTC_P=$P; BTC_C=$CH; log "btc ok $P"; else log "falha btc: $(echo "$r" | head -c 120)"; fi
}
fetch_usd() {
  r=$(curl -s -m 15 "https://economia.awesomeapi.com.br/json/last/USD-BRL" 2>/dev/null)
  P=$(echo "$r" | sed -n 's/.*"bid":"\([0-9.]*\)".*/\1/p')
  CH=$(echo "$r" | sed -n 's/.*"pctChange":"\([-0-9.]*\)".*/\1/p')
  if [ -n "$P" ]; then USD_P=$P; USD_C=$CH; log "dolar ok $P"; else log "falha dolar: $(echo "$r" | head -c 120)"; fi
}
fmt_brl() { awk -v p="$1" 'BEGIN{ printf "%.2f", p }' | sed 's/\./,/'; }
fmt_usd() { awk -v p="$1" 'BEGIN{ s=sprintf("%d", p+0.5); o=""; while (length(s)>3) { o="." substr(s,length(s)-2) o; s=substr(s,1,length(s)-3) } print s o }'; }
fmt_pct() { [ -n "$1" ] && awk -v c="$1" 'BEGIN{ printf "%+.1f%%", c }' | sed 's/\./,/'; }

num() { sed -n "s/$1/\\1/p" "$CACHE" 2>/dev/null; }
rnd() { awk -v v="$1" 'BEGIN{ if (v=="") exit; printf "%d", (v<0 ? v-0.5 : v+0.5) }'; }

desc() {
  case "$1" in
    0) echo "Céu limpo";; 1) echo "Predomínio de sol";; 2) echo "Parcialmente nublado";;
    3) echo "Nublado";; 45|48) echo "Neblina";;
    51|53|55|56|57) echo "Garoa";; 61|63|66) echo "Chuva";; 65|67) echo "Chuva forte";;
    71|73|75|77|85|86) echo "Neve";; 80|81) echo "Pancadas de chuva";; 82) echo "Pancadas fortes";;
    95|96|99) echo "Trovoadas";; *) echo "";;
  esac
}

# escolhe o icone: codigo, is_day, vento(km/h)
icone() {
  c=$1; d=$2; v=${3:-0}
  case "$c" in
    0|1|2|3) if [ "$v" -ge "$VENTO_FORTE" ] 2>/dev/null; then echo vento; return; fi;;
  esac
  case "$c" in
    0|1) [ "$d" = 0 ] && echo lua || echo sol;;
    2) [ "$d" = 0 ] && echo parcial_noite || echo parcial;;
    3|71|73|75|77|85|86) echo nublado;;
    45|48) echo neblina;;
    51|53|55|56|57) echo garoa;;
    61|63|65|66|67|80|81|82) echo chuva;;
    95|96|99) echo tempestade;;
    *) echo "";;
  esac
}

dia_semana() { case "$1" in 0) echo Domingo;; 1) echo Segunda-feira;; 2) echo Terça-feira;; 3) echo Quarta-feira;; 4) echo Quinta-feira;; 5) echo Sexta-feira;; 6) echo Sábado;; esac; }
mes() { case "$1" in 01) echo janeiro;; 02) echo fevereiro;; 03) echo março;; 04) echo abril;; 05) echo maio;; 06) echo junho;; 07) echo julho;; 08) echo agosto;; 09) echo setembro;; 10) echo outubro;; 11) echo novembro;; 12) echo dezembro;; esac; }

# ---------- desenho ----------
ascii() { echo "$1" | sed 's/á/a/g;s/à/a/g;s/ã/a/g;s/â/a/g;s/é/e/g;s/ê/e/g;s/í/i/g;s/ó/o/g;s/ô/o/g;s/õ/o/g;s/ú/u/g;s/ç/c/g;s/Á/A/g;s/É/E/g;s/°//g;s/·/-/g'; }

# txt TOP SIZE LEFT(-1 = centralizado) BITMAP_SCALE BITMAP_ROW "texto" [fonte]
txt() {
  if [ -n "$FONT" ]; then
    F=${7:-$FONT}
    if [ "$3" -lt 0 ]; then
      $FBINK -q -b -m -t regular="$F",px=$2,top=$1,bottom=0,left=0,right=0 "$6"
    else
      $FBINK -q -b -t regular="$F",px=$2,top=$1,bottom=0,left=$3,right=0 "$6"
    fi
  else
    $FBINK -q -b -m -S $4 -y $5 "$(ascii "$6")"
  fi
}

FRAME=1
icon_frame() {   # $1 = norefresh|refresh
  [ "$IMG" = 1 ] && [ -n "$ICON" ] || return
  if [ "$1" = norefresh ]; then
    $FBINK -q -b -g file="$ICONS/${ICON}_$FRAME.png",x=$IX,y=$IY
  else
    $FBINK -q $WFM -g file="$ICONS/${ICON}_$FRAME.png",x=$IX,y=$IY
  fi
}

draw() {
  H=$(date +%H); M=$(date +%M)
  DATA="$(dia_semana $(date +%w)), $(date +%d) de $(mes $(date +%m))"
  T=$(rnd "$(num '.*"current":{[^}]*"temperature_2m":\([-0-9.]*\).*')")
  U=$(num '.*"current":{[^}]*"relative_humidity_2m":\([0-9.]*\).*')
  C=$(num '.*"current":{[^}]*"weather_code":\([0-9]*\).*')
  V=$(rnd "$(num '.*"current":{[^}]*"wind_speed_10m":\([0-9.]*\).*')")
  D=$(num '.*"current":{[^}]*"is_day":\([01]\).*')
  MX=$(rnd "$(num '.*"temperature_2m_max":\[\([-0-9.]*\).*')")
  MN=$(rnd "$(num '.*"temperature_2m_min":\[\([-0-9.]*\).*')")
  ICON=$(icone "$C" "$D" "$V")

  $FBINK -q -b -c
  txt 60   60  -1 5  2  "$DATA" "$FONT_R"
  txt 150  320 -1 18 2  "$H:$M"
  if [ -n "$T" ]; then
    if [ "$IMG" = 1 ] && [ -n "$ICON" ]; then
      icon_frame norefresh
      txt 580  230 470 12 8  "${T}°"
      txt 850  52  470 5  24 "$(desc "$C")" "$FONT_R"
    else
      txt 600  230 -1 12 8  "${T}°C"
      txt 870  60  -1 5  24 "$(desc "$C")" "$FONT_R"
    fi
    txt 990  50  -1 4  33 "Mín ${MN}°    Máx ${MX}°" "$FONT_R"
    txt 1070 50  -1 4  36 "Umidade ${U}%    Vento ${V} km/h" "$FONT_R"
  else
    txt 800  60  -1 5  20 "Sem dados do clima"
  fi
  if [ -n "$USD_P" ]; then
    txt 1165 60  -1 5  39 "Dólar  R\$ $(fmt_brl "$USD_P")   $(fmt_pct "$USD_C")"
  fi
  if [ -n "$BTC_P" ]; then
    txt 1250 60  -1 5  42 "BTC  US\$ $(fmt_usd "$BTC_P")   $(fmt_pct "$BTC_C")"
  fi
  ST="atualizado às ${W_TIME:-?}"; [ "$W_OK" = 1 ] || ST="sem conexão · último: ${W_TIME:--}"
  txt 1360 32  -1 3  56 "$CIDADE · $ST" "$FONT_R"

  if [ "$1" = full ]; then
    $FBINK -q -f -s top=0,left=0,width=0,height=0
  else
    $FBINK -q -s top=0,left=0,width=0,height=0
  fi
}

# ---------- loop ----------
sleep 6   # deixa o KUAL fechar e a tela inicial terminar de desenhar
LAST_W=0; LAST_B=0; N=0; W_OK=0; BTC_P=""; BTC_C=""; USD_P=""; USD_C=""
FIRST=1
while :; do
  NOW=$(date +%s)
  if [ $((NOW - LAST_W)) -ge $WEATHER_EVERY ] || { [ "$W_OK" != 1 ] && [ $((NOW - LAST_W)) -ge 90 ]; }; then
    fetch_weather; LAST_W=$NOW
  fi
  if [ $((NOW - LAST_B)) -ge $COTACAO_EVERY ] || { { { [ "$MOSTRAR_BTC" = 1 ] && [ -z "$BTC_P" ]; } || { [ "$MOSTRAR_DOLAR" = 1 ] && [ -z "$USD_P" ]; }; } && [ $((NOW - LAST_B)) -ge 90 ]; }; then
    [ "$MOSTRAR_BTC" = 1 ] && fetch_btc; [ "$MOSTRAR_DOLAR" = 1 ] && fetch_usd; LAST_B=$NOW
  fi
  keep_awake
  # nos primeiros minutos redesenha tudo (a tela inicial do Kindle pode se desenhar por cima)
  if [ $((N % FULL_EVERY)) -eq 0 ] || [ $N -lt 4 ]; then draw full; else draw; fi
  N=$((N + 1))
  # segunda limpeza completa logo apos ligar (apaga restos do menu do KUAL)
  if [ "$FIRST" = 1 ]; then FIRST=0; sleep 4 & wait $!; draw full; fi

  S=$(date +%S); S=${S#0}
  END=$(( $(date +%s) - S + 60 ))
  if [ "$ANIMAR" = 1 ] && [ "$IMG" = 1 ] && [ -n "$ICON" ]; then
    while [ $(date +%s) -lt $((END - 1)) ]; do
      sleep $ANIM_DELAY & wait $!
      FRAME=$((FRAME % 4 + 1))
      icon_frame refresh
    done
  fi
  R=$(( END - $(date +%s) )); [ $R -gt 0 ] && { sleep $R & wait $!; }
done
