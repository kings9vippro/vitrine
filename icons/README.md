# Alternate icons

Each `NAME.png` here becomes an app icon that Appearance > App icon offers. `scripts/add-icons.sh`
scales it for iPhone and iPad and adds it to Spotify's `Info.plist`; the IPA build (`pipeline.sh`) and the
simulator build (`sim-build.sh`) both run it. `--eevee-icons` adds EeveeSpotify's
([docs/eevee-icons.md](../docs/eevee-icons.md)), which are not kept here.

- Square, 1024 × 1024, no transparency.
- `NAME` is letters, digits, `_` and `-`. An `_` shows as a space in the list.

`Vitrine.png` is colored light seen through ribbed glass, drawn by `source/reeded-light.html` (the idea is
in `source/reeded-light.md`) with seed 7. Open the page to try other seeds and settings, or render one
headless at 1024 × 1024 from the repository's root:

    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --hide-scrollbars \
      --window-size=1024,1024 --virtual-time-budget=60000 --screenshot=icons/Vitrine.png \
      "file://$PWD/icons/source/reeded-light.html?render=1&seed=7"

`Vitrine_Aqua.png`, `Vitrine_Lime.png` and `Vitrine_Gold.png` are `Vitrine.png` with its hues turned by
220, 120 and 40 degrees. `source/hue.py` makes them:

    uv run --with pillow python icons/source/hue.py icons/Vitrine.png icons \
      Vitrine_Aqua=220 Vitrine_Lime=120 Vitrine_Gold=40

`Vitrine_Disco.png` comes from the same page with seed 3. The light is mixed from three colors, and the
page's `palette` address setting replaces them, as hex without `#`. Here they are magenta, cyan and gold:

    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --hide-scrollbars \
      --window-size=1024,1024 --virtual-time-budget=60000 --screenshot=icons/Vitrine_Disco.png \
      "file://$PWD/icons/source/reeded-light.html?render=1&seed=3&palette=ff2bd6,22d3ee,ffd23f"

`source/vitrine-mark.svg` is the mark in one color: the icon's ball sliced by reeded glass, in four
reeds so it reads at 24pt. The tweak
draws the same shape in code (`vitrineMark` in `App/ModSettings.x`).

## First-party Spotify-style variants

The macOS build runs `scripts/render-spotify-icons.swift` before collecting alternate icons.
The renderer creates eight original, full-bleed 1024 × 1024 PNG artworks using Core Graphics:

| Alternate icon name | Artwork direction |
| --- | --- |
| `Spotify_Obsidian_Gold` | Obsidian glass, gold orbit, emerald sound mark |
| `Spotify_Prism` | Refracted spectral facets and porcelain medallion |
| `Spotify_Vinyl_Nocturne` | Dark vinyl grooves and emerald center label |
| `Spotify_Cyber_Jade` | Jade energy portal and luminous rings |
| `Spotify_Solar_Flare` | Amber solar flare over deep plum |
| `Spotify_Deep_Ocean` | Blue sonar rings and aqua sound mark |
| `Spotify_Rose_Chrome` | Rose-metal gradient and porcelain medallion |
| `Spotify_Pixel_Studio` | Pixel field and high-contrast green sound mark |

Every design keeps a large, unmistakable Spotify-green circular logo with the dark three-arc Spotify sound mark in the foreground; only the surrounding material, lighting and color treatment change. These are original artwork variants for the Spotify-based Vitrine app, not Spotify-issued anniversary artwork. Each image is square and full bleed; iOS applies the system icon mask. The existing
`scripts/add-icons.sh` creates the required iPhone and iPad renditions and registers each name
under `CFBundleAlternateIcons` in both icon dictionaries present in the app's Info.plist.
The existing Appearance > App icon picker reads those packaged entries, so there is no second
picker or parallel preference system.

The `icon-artwork` job in `.github/workflows/checks.yml` compiles and runs the Swift renderer
on macOS and checks that all eight files are valid 1024 × 1024 PNGs before the change is treated
as verified. The actual IPA still needs the normal `build-ipa.yml` workflow with a valid input IPA.
