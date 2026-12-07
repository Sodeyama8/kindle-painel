#!/bin/sh
R=/mnt/us/extensions/painel/autostart.txt
mntroot rw
cp /mnt/us/extensions/painel/painel-autostart.conf /etc/upstart/painel.conf
chmod 644 /etc/upstart/painel.conf
mntroot ro
rm -f /mnt/us/extensions/painel/NO_AUTOSTART
{ date; echo "ativado"; ls -l /etc/upstart/painel.conf; echo "jobs:"; ls /etc/upstart | tr '\n' ' '; echo; initctl status lab126_gui; } > "$R" 2>&1
sync
