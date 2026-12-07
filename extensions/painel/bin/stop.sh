#!/bin/sh
for p in $(ps | grep 'painel.sh' | grep -v grep | awk '{print $1}'); do kill "$p" 2>/dev/null; done
rm -f /tmp/painel.pid
lipc-set-prop com.lab126.powerd preventScreenSaver 0
lipc-set-prop com.lab126.appmgrd start app://com.lab126.booklet.home 2>/dev/null
