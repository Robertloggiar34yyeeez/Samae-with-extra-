# Samae Glyph Lab · 0.1 LS experimental

Intended test device: iPhone 15 Pro / iOS 27.0.1.

This branch is the Lock Screen-only artwork prototype. The build workflow packages an unsigned IPA for signing; native glyph replacement is not implemented.
The upstream passcode theming code operates on TelephonyUI PNG artwork;
it does not establish that Lock Screen quick-action or Control Center assets are
PNG cache files, nor that an alternative rendering format can be written safely.
The CCBitmapWriter class is a CPBitmap adapter, not a Control Center glyph engine.

## Test this branch

1. Build the Samae scheme in Xcode on macOS and use your existing signing process.
2. In Tools → System → Glyph Lab, select Flashlight or Camera, a reference PNG from an authorized export or a sample, and your own replacement PNG.
3. Render, inspect and export a test PNG. The output preserves pixel dimensions and transparency, but may not preserve source-specific encoding metadata.

The test does not write, delete, restart or otherwise modify any system asset.
Originals remain intact. The UI target names are labels, not detected system paths.
No new privileges or dependencies have been added.

## Acceptance checks

- Import a non-square transparent reference and a square replacement: output
  retains reference dimensions, is centered, aspect-fitted and transparent.
- Reject non-PNGs, animated/multi-image input, files over 4 MB and dimensions
  above 2048 × 2048.
- Switch targets and verify prior artwork is cleared to prevent mixups.
- Export, open the PNG in Files, inspect pixel dimensions and original files.
- Native compatibility remains unverified until we have definitive evidence
  of how each actual glyph is loaded on the target firmware.

The first live candidate should be a single lock-screen cosmetic glyph, not a
passcode key or connectivity state indicator. Do not write unverified paths or
modify authentication, system bundles, permissions or code-signing settings.
Only consider a live implementation once the exact asset and supported install
mechanism are established and recovery is validated.

Source licensed GPL-3.0-only for integration into Samae.
Upstream: https://github.com/Mikasa-san/Samae
