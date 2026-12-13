#!/bin/bash
# Makes a Mac app that starts the game: double-click it and the game opens with no Terminal window
# (tools/macos/play-app.sh, the settings are there).
#
#   tools/macos/make-app.sh <game folder> [<icon.png>] [<app>] [<save backups folder>]
#
# <game folder> holds game_scarlett_master.exe; the app points at it and at this checkout, it holds no game files, so
# moving either means running this again. <icon.png> is a 1024x1024 picture with a transparent background (Apple's
# icon grid); none: the app has the system's icon. <app> defaults to GTA VI.app next to this checkout. The app is
# filed as a game, which lets macOS turn Game Mode on while it plays full screen.
set -eu
game="${1:?usage: $0 <game folder> [<icon.png>] [<app>] [<save backups folder>]}"
icon="${2:-}"
repo="$(cd "$(dirname "$0")/../.." && pwd)"
app="${3:-$(dirname "$repo")/GTA VI.app}"
backups="${4:-}"
game="$(cd "$game" && pwd)"
[ -f "$game/game_scarlett_master.exe" ] || { echo "no game_scarlett_master.exe in $game" >&2; exit 1; }
case "$app" in *.app) ;; *) echo "the app's name must end in .app: $app" >&2; exit 1 ;; esac

# Made anew each time: only what this script writes is in it.
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
q() { printf '%q' "$1"; }
cat > "$app/Contents/MacOS/start" <<EOF
#!/bin/bash
exec /bin/bash $(q "$repo/tools/macos/play-app.sh") $(q "$game")${backups:+ $(q "$backups")}
EOF
chmod +x "$app/Contents/MacOS/start"

icon_key=""
if [ -n "$icon" ]; then
  set_dir="$(mktemp -d)/AppIcon.iconset"
  mkdir -p "$set_dir"
  for size in 16 32 128 256 512; do
    sips -z $size $size "$icon" --out "$set_dir/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) "$icon" --out "$set_dir/icon_${size}x${size}@2x.png" >/dev/null
  done
  iconutil -c icns "$set_dir" -o "$app/Contents/Resources/AppIcon.icns"
  rm -rf "$(dirname "$set_dir")"
  icon_key="<key>CFBundleIconFile</key><string>AppIcon</string>"
fi

cat > "$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>$(basename "$app" .app)</string>
  <key>CFBundleDisplayName</key><string>$(basename "$app" .app)</string>
  <key>CFBundleIdentifier</key><string>local.winmac.game</string>
  <key>CFBundleExecutable</key><string>start</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.action-games</string>
  <key>LSSupportsGameMode</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  $icon_key
</dict>
</plist>
EOF
# The Finder reads the icon again.
touch "$app"
echo "made $app: double-click it to play ($game)"
