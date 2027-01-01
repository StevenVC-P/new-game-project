# The engravings

Made 2026-12-28 with the PC's own picture model (FLUX.2 klein, through the `make-asset` skill: `make_asset.py image`), three takes each, the best one kept by eye. `scripts/dev/make_engravings.py` then turned black ink on white into white with an alpha, so `UiKit` can draw them in any colour. To add one: draw it with one of the endings below, then run that script on it.

| Kind | Size | Seed | Ending of every prompt |
|---|---|---|---|
| `icon_` | 512x512 | 21 (wheat, logs, hammer, bell: 33; compass, iron: 52) | , 19th century wood engraving, black ink line art with fine hatching on a pure white background, single object centred with wide white margins, no frame, no text, no shadow on ground, no colour |
| `face_` | 512x640 | 21 | , 19th century wood engraving portrait bust, medieval northern peasant, plain wool clothes, black ink line art with fine hatching on a pure white background, head and shoulders, three-quarter view, calm dignified expression, fully clothed, no frame, no text, no colour |
| `vign_` | 1024x384 | 21 | , 19th century wood engraving, wide panoramic vignette fading out at the edges, black ink line art with fine hatching on a pure white background, no frame, no text, no colour |
| `map_` | 512x512 | 33 (ship: 52) | , antique atlas map symbol, black ink line art, sparse bold strokes, shading on the right side only, on a pure white background, centred with wide white margins, no ground, no frame, no text, no colour |

What each shows is its name, said plainly: "a stone well with a small shingled roof and a bucket", "a woman of forty with a linen wimple", "three mountain peaks in a row", "an eight pointed compass rose star seen flat from above". The people are invented; none is drawn from a real person.

## The atlas's stamps

`atlas_stamps.png` (peaks, hills, trees, dunes, grass) is drawn by code, not by a model: `py -3.14 scripts/dev/make_atlas_stamps.py` makes it again. Its rows are `AtlasPlan.Row`.

Faces still to draw, with the `face_` recipe above (then add them to the pools in `scripts/ui/family_faces.gd`): women `braid` and `hood` (mature), `cap` (young), `shawl` and `wise` (old), `wide` (mature); men `beard`, `bald` and `grey` (mature), `curly` (young), `whitebeard` and `thin` (old).
