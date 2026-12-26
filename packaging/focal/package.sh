#!/bin/bash
set -euo pipefail
bin="$CARGO_TARGET_DIR/release/ps-ams"
ldd -r "$bin" > /tmp/deps
grep -E 'webkit|soup|javascriptcore' /tmp/deps
grep -q 'libwebkit2gtk-4.0.so' /tmp/deps
if grep -Eq 'undefined symbol|not found|webkit2gtk-4.1|libsoup-3' /tmp/deps; then exit 1; fi
version=$(python3 -c "import json;print(json.load(open('package.json'))['version'])")
root=$(mktemp -d)
install -Dm755 "$bin" "$root/usr/bin/ps-ams"
install -Dm644 src-tauri/icons/128x128.png "$root/usr/share/icons/hicolor/128x128/apps/ps-ams.png"
mkdir -p "$root/DEBIAN" "$root/usr/share/applications" dist
cat > "$root/usr/share/applications/ps-ams.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=PS-AMS
Comment=Pattern Sports Academy Management System
Exec=ps-ams
Icon=ps-ams
Categories=Education;Office;
Terminal=false
EOF
mkdir -p debian
printf 'Source: ps-ams\nSection: utils\nPriority: optional\nMaintainer: Pattern Sports Academy <noreply@users.noreply.github.com>\n\nPackage: ps-ams\nArchitecture: amd64\nDescription: Pattern Sports Academy Management System\n' > debian/control
deps=$(dpkg-shlibdeps -O "$root/usr/bin/ps-ams" | sed -n 's/^shlibs:Depends=//p')
test -n "$deps"
cat > "$root/DEBIAN/control" <<EOF
Package: ps-ams
Version: $version-1~focal1
Section: utils
Priority: optional
Architecture: amd64
Maintainer: Pattern Sports Academy <noreply@users.noreply.github.com>
Depends: $deps
Description: Pattern Sports Academy Management System for Ubuntu 20.04
EOF
chmod 755 "$root"
dpkg-deb -Zxz --build "$root" "dist/ps-ams_${version}-1~focal1_amd64.deb"
dpkg -i dist/*.deb
gcc -shared -fPIC packaging/focal/console.c -o /tmp/console.so $(pkg-config --cflags --libs webkit2gtk-4.0) -ldl
useradd -m tester
runuser -u tester -- dbus-run-session -- xvfb-run -a -s '-screen 0 1600x1000x24' bash -ec '
  JSC_useJIT=false WEBKIT_DISABLE_COMPOSITING_MODE=1 LD_PRELOAD=/tmp/console.so ps-ams &
  pid=$!
  trap "kill $pid || true" EXIT
  sleep 14
  ps -eo pid,comm,wchan:24,pcpu,rss | head -30
  sleep 24
  kill -0 "$pid"
  xdotool search --onlyvisible --name ".*" getwindowname %@ || true
  find "$HOME" -iname "*.db"
  import -window root /tmp/desktop.png
  convert /tmp/desktop.png -format "%k colors" info:
  find "$HOME" -iname "*.log" -exec tail -10 {} \;
  ! grep -q failsafe "$HOME/.local/share/PS-AMS/boot.log" || exit 1
  xdotool search --onlyvisible --name "Pattern Sports|PS-AMS"
  find "$HOME" -iname "ps-ams.db" -size +0 -print | grep .
'
python3 - <<'PY'
import sqlite3, pathlib
db = next(pathlib.Path("/home/tester").rglob("ps-ams.db"))
conn = sqlite3.connect(db.as_uri() + "?mode=ro", uri=True)
tables = conn.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()
print(tables)
assert len(tables) >= 5 and conn.execute("PRAGMA quick_check").fetchone()[0] == "ok"
PY
sha256sum dist/*.deb
