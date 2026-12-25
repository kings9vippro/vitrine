# Spotify alternate icons

The picker contains twelve distinct Spotify-branded designs. Four repetitive abstract treatments and the fox design were removed; the remaining mascot styles are joined by character portraits with signature accessories.

| Icon name | Design |
| --- | --- |
| `Spotify_Solar_Flare` | Amber solar flare |
| `Spotify_Deep_Ocean` | Blue sonar rings |
| `Spotify_Rose_Chrome` | Rose-metal finish |
| `Spotify_Pixel_Studio` | Pixel-art treatment |
| `Spotify_Lunar_Bear` | Lunar bear mascot |
| `Spotify_Arctic_Bunny` | Arctic bunny with ice/aurora styling |
| `Spotify_Cosmic_Cat` | Cosmic cat with nebula styling |
| `Spotify_Pikachu_Thunder` | Electric mouse character with lightning details |
| `Spotify_Hello_Kitty_Bow` | White bow cat with heart accent |
| `Spotify_Stitch_Surf` | Blue alien character with surfboard accent |
| `Spotify_Kirby_Star` | Pink star friend with floating star |
| `Spotify_SpiderMan_Web` | Red web-slinging hero mask |

Every icon is drawn by `scripts/render-spotify-icons.swift` as a full-bleed 1024 × 1024 PNG. Each retains the Spotify-green roundel and three-arc sound mark as its main recognition element; character artwork is supporting decoration. These are original stylized fan-art interpretations, not official character or Spotify artwork.

The existing Appearance > App icon picker (`SGAppIconRow`) reads alternate icon entries from the app's `Info.plist`, displays the actual icon images, and changes the home-screen icon using iOS `setAlternateIconName`. `scripts/add-icons.sh` explicitly whitelists the twelve names and registers their iPhone/iPad renditions. Unrelated PNGs cannot accidentally enter the picker or IPA.

The `icon-artwork` job in `.github/workflows/checks.yml` compiles and executes the renderer on macOS, then validates all twelve PNGs as 1024 × 1024 images. The normal IPA workflow is still required to package and install the resulting application.
