# Lock Screen glyph research: iPhone16,1 / iOS 27.0.1 (24A446)

Read-only firmware workflow run: https://github.com/Robertloggiar34yyeeez/Samae-with-extra-/actions/runs/50467046986

Extraction succeeded and returned 12 compiled asset catalogs. The inventory includes SpringBoard, CoverSheet, UIKitCore and SFSymbols catalogs.

## Findings

The shared CoreGlyphs asset catalog contains camera, camera.fill, flashlight.off.fill and flashlight.on.fill. Each returned 12 metadata records, including cached image variants with deepmap2 compression and SVG rendition names. At 3x, regular-weight medium cached variants had these dimensions:

| Logical name | Pixel sizes |
|---|---|
| camera | 54x42, 62x48, 72x56 |
| camera.fill | 54x42, 62x48, 72x56 |
| flashlight.off.fill | 22x52, 25x59, 29x70 |
| flashlight.on.fill | 22x52, 25x59, 29x70 |

The examined CoverSheet catalog contains charging artwork but no matched shortcut glyph name. Standalone torch PNG files were also found in SpringBoard animation artwork, but no evidence establishes that those files control the bottom Lock Screen shortcut. Shared symbol presence alone does not establish a specific Lock Screen control's runtime binding. The parser reported skipped renditions, so absence of a match is not proof of absence.

## Implication

There is no verified standalone PNG replacement target for either stock shortcut. A compiled shared symbol catalog is not interchangeable with a PNG and replacing a shared symbol could affect unrelated UI. No system files were modified, no native binding was proven, and no new IPA was built. A supported custom control with original artwork is a separate alternative, not a reskin of the stock controls. Before any native implementation, establish the exact rendering path and a supported, scoped customization mechanism.

Artifact: ls-glyphs-24A446-metadata (run above).
