# Spotify alternate icons

Only the twelve renderer-owned Spotify designs below are packaged as first-party alternate icons.
Legacy Vitrine-only PNG artwork has been removed from this directory and is not included in the IPA.

| Icon name | Design |
| --- | --- |
| `Spotify_Obsidian_Gold` | Obsidian glass, gold orbit and emerald Spotify mark |
| `Spotify_Prism` | Refracted spectral facets |
| `Spotify_Vinyl_Nocturne` | Vinyl grooves and green Spotify medallion |
| `Spotify_Cyber_Jade` | Jade energy portal |
| `Spotify_Solar_Flare` | Amber solar flare |
| `Spotify_Deep_Ocean` | Blue sonar rings |
| `Spotify_Rose_Chrome` | Rose-metal finish |
| `Spotify_Pixel_Studio` | Pixel-art treatment |
| `Spotify_Lunar_Bear` | Lunar bear mascot and indigo orbit |
| `Spotify_Tangerine_Fox` | Tangerine fox mascot |
| `Spotify_Arctic_Bunny` | Arctic bunny mascot |
| `Spotify_Cosmic_Cat` | Cosmic cat mascot |

Every icon is drawn by `scripts/render-spotify-icons.swift` as a full-bleed 1024 × 1024 PNG.
Every design retains the Spotify-green roundel and the three-arc Spotify sound mark as its main
recognition element. Mascots and theme colors are supporting artwork; none replaces the Spotify mark.
The artwork is original Vitrine styling, not official Spotify-issued artwork.

The existing Appearance > App icon picker (`SGAppIconRow`) reads alternate icon entries from
the app's `Info.plist`, displays the actual icon images, and changes the home-screen icon using
iOS `setAlternateIconName`. `scripts/add-icons.sh` explicitly whitelists these twelve names,
creates iPhone/iPad renditions, and registers them in both icon dictionaries. Unrelated PNGs
cannot accidentally enter the picker or IPA.

The `icon-artwork` job in `.github/workflows/checks.yml` compiles and executes the renderer
on macOS, then validates all twelve PNGs as 1024 × 1024 images. The normal IPA workflow is still
required to package and install the resulting application.
