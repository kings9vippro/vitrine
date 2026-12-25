#!/usr/bin/env bash
# add-icons.sh <Spotify.app dir> [folder]: every NAME.png of icons/, and of the folder, becomes an alternate icon of the app
# (icons/README.md): its PNGs beside Info.plist, and its name in the plist's CFBundleAlternateIcons.
# pipeline.sh runs it on the IPA's app, sim-build.sh on the simulator's.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$1"
PLIST="$APP/Info.plist"
# Generate the first-party Spotify-marked variants from source before collecting PNGs.
# The renderer uses only Apple frameworks available on the macOS build runner.
if command -v swift >/dev/null 2>&1 && [ -f "$ROOT/scripts/render-spotify-icons.swift" ]; then
  swift "$ROOT/scripts/render-spotify-icons.swift" "$ROOT/icons"
fi
shopt -s nullglob
# Whitelist only renderer-owned variants. Legacy Vitrine artwork and arbitrary PNGs are never packaged.
NAMES=(
  Spotify_Solar_Flare Spotify_Deep_Ocean Spotify_Rose_Chrome Spotify_Pixel_Studio
  Spotify_Lunar_Bear Spotify_Arctic_Bunny Spotify_Cosmic_Cat Spotify_Pikachu_Thunder
  Spotify_Hello_Kitty_Bow Spotify_Stitch_Surf Spotify_Kirby_Star Spotify_SpiderMan_Web
)
ICONS=()
for name in "${NAMES[@]}"; do
  png="$ROOT/icons/$name.png"
  if [ -f "$png" ]; then ICONS+=("$png"); fi
done
shopt -u nullglob
[ ${#ICONS[@]} -gt 0 ] || exit 0
echo "==> adding ${#ICONS[@]} alternate icons"
for png in "${ICONS[@]}"; do
  name="$(basename "$png" .png)"
  [[ "$name" =~ ^[A-Za-z0-9_-]+$ ]] || { echo "icon names are letters, digits, _ and - only: $png" >&2; exit 1; }
  sips -s format png -z 120 120 "$png" --out "$APP/$name@2x.png" >/dev/null
  sips -s format png -z 180 180 "$png" --out "$APP/$name@3x.png" >/dev/null
  sips -s format png -z 152 152 "$png" --out "$APP/$name@2x~ipad.png" >/dev/null
  for key in CFBundleIcons 'CFBundleIcons~ipad'; do
    /usr/libexec/PlistBuddy -c "Print :$key" "$PLIST" >/dev/null 2>&1 || continue
    /usr/libexec/PlistBuddy -c "Add :$key:CFBundleAlternateIcons dict" "$PLIST" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Delete :$key:CFBundleAlternateIcons:$name" "$PLIST" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :$key:CFBundleAlternateIcons:$name:CFBundleIconFiles array" \
      -c "Add :$key:CFBundleAlternateIcons:$name:CFBundleIconFiles:0 string $name" "$PLIST"
  done
done
