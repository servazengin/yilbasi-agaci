#!/bin/bash
# Yılbaşı Ağacı'nı derler, ~/Applications içine kurar ve oturum açılışında otomatik başlatır.
set -euo pipefail
cd "$(dirname "$0")"

APP="$HOME/Applications/YilbasiAgaci.app"
LABEL="local.yilbasi.agaci"
AGENT="$HOME/Library/LaunchAgents/$LABEL.plist"

echo "Derleniyor..."
mkdir -p "$APP/Contents/MacOS"
swiftc -O -o "$APP/Contents/MacOS/YilbasiAgaci" YilbasiAgaci.swift -framework Cocoa -framework QuartzCore

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>YilbasiAgaci</string>
<key>CFBundleIdentifier</key><string>$LABEL</string>
<key>CFBundleName</key><string>Yılbaşı Ağacı</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
EOF
codesign --force --sign - "$APP"

echo "Otomatik başlatma ayarlanıyor..."
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$AGENT" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$LABEL</string>
<key>ProgramArguments</key><array><string>$APP/Contents/MacOS/YilbasiAgaci</string></array>
<key>RunAtLoad</key><true/>
<key>LimitLoadToSessionType</key><string>Aqua</string>
<key>ProcessType</key><string>Interactive</string>
</dict></plist>
EOF

if launchctl print "gui/$(id -u)/$LABEL" >/dev/null 2>&1; then
  launchctl kickstart -k "gui/$(id -u)/$LABEL"
else
  launchctl bootstrap "gui/$(id -u)" "$AGENT"
fi
echo "Hazır! Ağaç masaüstünün sağ alt köşesinde. 🎄"
