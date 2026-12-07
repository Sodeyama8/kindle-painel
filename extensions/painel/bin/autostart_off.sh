#!/bin/sh
R=/mnt/us/extensions/painel/autostart.txt
mntroot rw
rm -f /etc/upstart/painel.conf
mntroot ro
{ date; echo "desativado"; ls -l /etc/upstart/painel.conf; } > "$R" 2>&1
sync
