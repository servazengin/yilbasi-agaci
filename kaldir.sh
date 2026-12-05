#!/bin/bash
# Yılbaşı Ağacı'nı durdurur ve tamamen kaldırır.
LABEL="local.yilbasi.agaci"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -rf "$HOME/Applications/YilbasiAgaci.app"
echo "Ağaç kaldırıldı."
