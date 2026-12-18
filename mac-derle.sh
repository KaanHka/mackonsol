#!/usr/bin/env bash
# Mackonsol'u macOS'ta kaynaktan derler, ~/Applications/Mackonsol.app olarak kurar ve açar.
# Kullanım: depo kökünde `bash mac-derle.sh`
# İsteğe bağlı: WEBKONSOL_SUNUCU=https://sunucu.ornek/yol bash mac-derle.sh  (adres uygulamaya gömülür;
# verilmezse ve sunucu.txt yoksa uygulama ilk açılışta adresi sorar).
set -euo pipefail
cd "$(dirname "$0")"
AD="Mackonsol"
IKILI="mackonsol"
KIMLIK="$(sed -n 's/.*"identifier": *"\([^"]*\)".*/\1/p' tauri.conf.json | head -1)"
HEDEF="$HOME/Applications/$AD.app"

[ "$(uname -s)" = "Darwin" ] || { echo "Bu betik macOS içindir."; exit 1; }

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Xcode komut satırı araçları gerekli; kurulum penceresi açılıyor."
  xcode-select --install || true
  echo "Kurulum bitince bu betiği yeniden çalıştırın."
  exit 1
fi

if ! command -v cargo >/dev/null 2>&1 && [ ! -x "$HOME/.cargo/bin/cargo" ]; then
  echo "Rust bulunamadı. https://rustup.rs adresindeki komutla kurun, sonra bu betiği yeniden çalıştırın:"
  echo "  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"
  exit 1
fi
export PATH="$HOME/.cargo/bin:$PATH"

if [ -n "${WEBKONSOL_SUNUCU:-}" ] || [ -s sunucu.txt ]; then
  echo "Varsayılan sunucu adresi uygulamaya gömülecek."
else
  echo "Sunucu adresi verilmedi: uygulama ilk açılışta soracak."
fi

echo "Derleniyor (ilk derleme birkaç dakika sürer)…"
cargo build --release

SURUM="$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -1)"
PAKET="target/$AD.app"
rm -rf "$PAKET"
mkdir -p "$PAKET/Contents/MacOS" "$PAKET/Contents/Resources"
cp "target/release/$IKILI" "$PAKET/Contents/MacOS/$IKILI"

# simge: simge.png → simge.icns
SET="target/simge.iconset"
rm -rf "$SET"; mkdir -p "$SET"
for b in 16 32 128 256 512; do
  sips -z $b $b simge.png --out "$SET/icon_${b}x${b}.png" >/dev/null
  b2=$((b * 2))
  sips -z $b2 $b2 simge.png --out "$SET/icon_${b}x${b}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o "$PAKET/Contents/Resources/simge.icns"

cat > "$PAKET/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>$AD</string>
  <key>CFBundleDisplayName</key><string>$AD</string>
  <key>CFBundleIdentifier</key><string>$KIMLIK</string>
  <key>CFBundleExecutable</key><string>$IKILI</string>
  <key>CFBundleIconFile</key><string>simge</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>$SURUM</string>
  <key>CFBundleShortVersionString</key><string>$SURUM</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
</dict>
</plist>
PLIST

# ad-hoc imza (Apple geliştirici kimliği olmadan; Gatekeeper için README'ye bakın)
codesign --force --deep -s - "$PAKET"

# açık olanı kapat, eskisini değiştir ve aç
osascript -e "quit app \"$AD\"" >/dev/null 2>&1 || true
sleep 1
pkill -x "$IKILI" >/dev/null 2>&1 || true
mkdir -p "$HOME/Applications"
rm -rf "$HEDEF"
cp -R "$PAKET" "$HEDEF"
open "$HEDEF"
echo "Kuruldu: $HEDEF"
