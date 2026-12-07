#!/bin/sh
# Liga (ou reinicia) o painel.  "start.sh auto" = so liga se ainda nao estiver rodando.
DIR=/mnt/us/extensions/painel
PIDF=/tmp/painel.pid
running() { ps | grep 'painel.sh' | grep -v grep | awk '{print $1}'; }
if [ "$1" = auto ] && [ -n "$(running)" ]; then exit 0; fi
for p in $(running); do kill "$p" 2>/dev/null; done
rm -f "$PIDF"
sleep 1
nohup /bin/sh "$DIR/bin/painel.sh" > /dev/null 2>&1 &
