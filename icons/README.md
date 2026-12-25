# Spotify character alternate icons

The app-icon picker now contains only character-led designs that visibly pair a character portrait with the Spotify-green roundel and three-arc sound mark. Abstract-only treatments (Solar Flare, Deep Ocean, Rose Chrome and Pixel Studio) are excluded from the generated installable set.

| Icon name | Character |
| --- | --- |
| `Spotify_Lunar_Bear` | Lunar bear mascot |
| `Spotify_Arctic_Bunny` | Arctic bunny |
| `Spotify_Cosmic_Cat` | Cosmic cat |
| `Spotify_Pikachu_Thunder` | Electric mouse with lightning details |
| `Spotify_Hello_Kitty_Bow` | White bow cat |
| `Spotify_Stitch_Surf` | Blue alien with surfboard accent |
| `Spotify_Kirby_Star` | Pink star friend |
| `Spotify_SpiderMan_Web` | Red web-slinging hero |
| `Spotify_Doraemon` | Blue robotic cat with bell and pocket-inspired styling |

Every icon is rendered from `scripts/render-spotify-icons.swift` as a 1024 × 1024 PNG. The Spotify mark stays prominent and unobstructed; the character is a supporting portrait. The illustrations are stylized fan-art interpretations, not official character or Spotify artwork.

The existing Appearance > App icon picker reads alternate icon entries from the app's `Info.plist`, displays the actual icon images, and changes the home-screen icon using iOS `setAlternateIconName`. `scripts/add-icons.sh` explicitly whitelists only the nine character designs above and registers their iPhone/iPad renditions.

The `icon-artwork` job in `.github/workflows/checks.yml` compiles and executes the renderer on macOS, then validates that exactly these nine PNGs are 1024 × 1024. The normal IPA workflow is still required to package the resulting application.
