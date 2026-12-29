#!/usr/bin/env bash
# Windows 11 look + Wine capability for the CloudPC Linux desktop.
# Installs tooling only: no Windows applications (Tally, Office, Acrobat...) are
# installed here. Safe to re-run, every step checks before it acts.
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
XFCE_CFG="$HOME/.config/xfce4/xfconf/xfce-perchannel-xml"
WALL="$HOME/.local/share/wall-win11.png"
WINE8_DIR="${WINE8_DIR:-$HOME/wine8}"
WINE8_URL="${WINE8_URL:-https://github.com/Kron4ek/Wine-Builds/releases/download/8.0.2/wine-8.0.2-amd64.tar.xz}"
log() { printf '[windows-theme] %s\n' "$*"; }

# 1. Wine 8.0 portable build -------------------------------------------------
# Tally Prime crashes on Wine 9.x, which is what the distro ships, so we do not
# install a distro wine package. Wine 8.0 comes from the Kron4ek portable build
# and lives next to the repo in ~/wine8, with its own prefix ~/.wine8.
if [ ! -x "$WINE8_DIR/bin/wine" ]; then
  log "installing Wine 8.0 into $WINE8_DIR"
  tmp="$(mktemp -d)"
  if command -v curl >/dev/null 2>&1; then
    curl -fL --retry 3 -o "$tmp/wine8.tar.xz" "$WINE8_URL" || log "wine download failed"
  else
    wget -O "$tmp/wine8.tar.xz" "$WINE8_URL" || log "wine download failed"
  fi
  if [ -s "$tmp/wine8.tar.xz" ]; then
    tar -xf "$tmp/wine8.tar.xz" -C "$tmp" || true
    src="$(find "$tmp" -maxdepth 1 -type d -name 'wine-8*' | head -1)"
    if [ -n "$src" ]; then mkdir -p "$WINE8_DIR"; cp -a "$src"/. "$WINE8_DIR"/; fi
  fi
  rm -rf "$tmp"
fi

mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/wine8" <<'SH'
#!/usr/bin/env bash
export WINEPREFIX="${WINEPREFIX:-$HOME/.wine8}"
export WINEARCH="${WINEARCH:-win64}"
export PATH="$HOME/wine8/bin:$PATH"
exec "$HOME/wine8/bin/wine" "$@"
SH
chmod +x "$HOME/.local/bin/wine8"

# 2. winetricks, ODBC, fonts and the native office apps ----------------------
if ! command -v winetricks >/dev/null 2>&1; then
  log "installing winetricks, ODBC, fonts and LibreOffice"
  echo "ttf-mscorefonts-installer msttcorefonts/accepted-mscorefonts-eula select true" \
    | sudo debconf-set-selections
  sudo apt-get update -qq
  sudo apt-get install -y -qq --no-install-recommends \
    winetricks cabextract p7zip-full xz-utils \
    unixodbc odbcinst libodbc2 \
    fonts-liberation fonts-crosextra-carlito ttf-mscorefonts-installer \
    libreoffice-writer libreoffice-calc
fi

# 3. .NET 4.8, Windows core fonts, MDAC/ODBC inside the Wine 8.0 prefix ------
export WINEPREFIX="${WINEPREFIX:-$HOME/.wine8}"
export WINEARCH="${WINEARCH:-win64}"
export WINEDLLOVERRIDES="mscoree,mshtml="
export PATH="$WINE8_DIR/bin:$HOME/.local/bin:$PATH"
if [ -x "$WINE8_DIR/bin/wine" ] && [ ! -d "$WINEPREFIX/drive_c/windows/Microsoft.NET/Framework64/v4.0.30319" ]; then
  log "preparing the Wine 8.0 prefix and installing .NET 4.8 (takes several minutes)"
  "$WINE8_DIR/bin/wineboot" -u >/dev/null 2>&1 || true
  winetricks -q dotnet48 || log "winetricks dotnet48 did not finish cleanly"
  winetricks -q corefonts || true
  winetricks -q mdac28 || true
fi

# 4. Windows 11 GTK theme and icon theme ------------------------------------
if ! ls -d "$HOME"/.themes/Win11-Dark* >/dev/null 2>&1; then
  log "installing the Win11 GTK theme"
  tmp="$(mktemp -d)"
  git clone --depth 1 https://github.com/vinceliuice/Win11-gtk-theme.git "$tmp/gtk" || true
  ( cd "$tmp/gtk" && ./install.sh -c dark -t default --tweaks compact ) || true
  rm -rf "$tmp"
fi

if [ ! -d "$HOME/.local/share/icons/Win11" ]; then
  log "installing the Win11 icon theme"
  tmp="$(mktemp -d)"
  git clone --depth 1 https://github.com/yeyushengfan258/Win11-icon-theme.git "$tmp/icons" || true
  ( cd "$tmp/icons" && ./install.sh ) || true
  rm -rf "$tmp"
fi

GTK_THEME="$(basename "$(ls -d "$HOME"/.themes/Win11-Dark* 2>/dev/null | head -1)")"
GTK_THEME="${GTK_THEME:-Win11-Dark-compact}"
ICON_THEME="Win11"
[ -d "$HOME/.local/share/icons/Win11" ] || ICON_THEME="Win11-dark"

# 5. Windows 11 style wallpaper (generated, no download needed) --------------
if [ ! -f "$WALL" ]; then
  log "generating wallpaper"
  python3 - "$WALL" <<'PY'
import struct, sys, zlib
W, H = 1920, 1080
rows = []
for y in range(H):
    row = bytearray([0])
    t = y / (H - 1)
    for x in range(W):
        u = x / (W - 1)
        d = min(1.0, ((u - 0.5) ** 2 * 2.2 + (t - 0.55) ** 2 * 1.6) ** 0.5)
        r = int(30 + 70 * (1 - d) + 30 * u)
        g = int(80 + 95 * (1 - d) + 40 * (1 - t))
        b = int(170 + 70 * (1 - d))
        row += bytes((min(r, 255), min(g, 255), min(b, 255)))
    rows.append(bytes(row))
def chunk(tag, data):
    return (struct.pack(">I", len(data)) + tag + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(b"".join(rows), 6)) + chunk(b"IEND", b"")
open(sys.argv[1], "wb").write(png)
PY
fi

# 6. LibreOffice: .docx and .xlsx by default, Excel A1 formulas --------------
LO_XCU="$HOME/.config/libreoffice/4/user/registrymodifications.xcu"
mkdir -p "$(dirname "$LO_XCU")"
if [ ! -f "$LO_XCU" ]; then
  printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>' \
    '<oor:items xmlns:oor="http://openoffice.org/2001/registry" xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">' \
    '</oor:items>' > "$LO_XCU"
fi
if pgrep -f soffice.bin >/dev/null 2>&1; then
  log "LibreOffice is running: close it and re-run to set the default formats"
elif ! grep -q 'DefaultFilter_Calc' "$LO_XCU"; then
  log "setting LibreOffice defaults: .docx / .xlsx and Excel A1 formulas"
  sed -i 's#</oor:items>##' "$LO_XCU"
  cat >> "$LO_XCU" <<'XCU'
<item oor:path="/org.openoffice.Office.Common/Save/Document"><prop oor:name="DefaultFilter" oor:op="fuse"><value>MS Word 2007 XML</value></prop></item>
<item oor:path="/org.openoffice.Office.Common/Save/Document"><prop oor:name="DefaultFilter_Calc" oor:op="fuse"><value>Calc MS Excel 2007 XML</value></prop></item>
<item oor:path="/org.openoffice.Office.Calc/Formula/Load"><prop oor:name="FormulaSyntax" oor:op="fuse"><value>Excel A1</value></prop></item>
XCU
  printf '%s\n' '</oor:items>' >> "$LO_XCU"
fi

# 7. XFCE: same desktop as the live PC - theme, icons, bottom panel, wallpaper
mkdir -p "$XFCE_CFG"
if [ -d "$REPO_ROOT/config/xfce" ]; then
  cp -f "$REPO_ROOT"/config/xfce/*.xml "$XFCE_CFG"/ 2>/dev/null || true
fi

export DISPLAY="${DISPLAY:-:1}"
xfconf-query -c xsettings -p /Net/ThemeName -s "$GTK_THEME" 2>/dev/null || true
xfconf-query -c xsettings -p /Net/IconThemeName -s "$ICON_THEME" 2>/dev/null || true
xfconf-query -c xfwm4 -p /general/theme -s "$GTK_THEME" 2>/dev/null || true
xfconf-query -c xfwm4 -p /general/button_layout -s "O|HMC" 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-1/position -s "p=8;x=0;y=0" 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-1/size -s 38 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-1/background-style -s 1 2>/dev/null || true

# Start menu (whiskermenu) and task list, if the panel has neither yet.
if ! xfconf-query -c xfce4-panel -p /plugins -l 2>/dev/null | grep -q whiskermenu; then
  xfce4-panel --add=whiskermenu 2>/dev/null || true
fi
if ! xfconf-query -c xfce4-panel -p /plugins -l 2>/dev/null | grep -q tasklist; then
  xfce4-panel --add=tasklist 2>/dev/null || true
fi

for p in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep last-image); do
  xfconf-query -c xfce4-desktop -p "$p" -s "$WALL" 2>/dev/null || true
done

xfce4-panel -r 2>/dev/null || true
xfdesktop --reload 2>/dev/null || true
log "done: theme=$GTK_THEME icons=$ICON_THEME wine=$($HOME/.local/bin/wine8 --version 2>/dev/null || echo missing)"
