# Control Center module resource research — iOS 27.0.1 (24A446)

Device: iPhone16,1. [Successful workflow](https://github.com/Robertloggiar34yyeeez/Samae-with-extra-/actions/runs/50467836842).
Extraction succeeded. Across the selected module/framework scope: 35 catalogs, 67 CAML files, 114 files under ControlCenter. No device or system files were modified; only metadata was uploaded.

## Findings

- CalculatorModule.bundle: Assets.car contains AppIcon (calculator-48.pdf; image and vector records) and SettingsIcon (calculator-29.pdf). These are candidate assets; runtime control binding not verified.
- CameraModule.bundle: Assets.car present. The name filter didn't include camera; its specific rendition names are not determined in this report.
- ConnectivityModule.bundle and FlashlightModule.bundle: only Info.plist matched the extraction patterns; no local PNG, CAML or catalog was returned. This is not proof no alternative resource exists.
- Shared CoreGlyphs contains wifi, wifi.slash, airplane, cellularbars, personalhotspot and flashlight on/off symbols. No standalone module cache was established.
- Display (brightness/style), LowPower, Mute, OrientationLock, Timer, ReplayKit and Shazam retain separate CAML animations. These are compiled/system resources; their existence does not establish a writable installation mechanism or live use.
- Standalone ReplayKit checkmark and audio-conference visualizer PNGs are not proven to be the requested main toggle glyphs.

## Decision

Calculator is the strongest candidate for a *module-local* artwork investigation, followed by the CAML-bearing modules. The firmware does not show a direct equivalent to Samae's writable TelephonyUI PNG cache for the desired stock toggles. Future work must establish the actual rendering path and a supported, scoped customization mechanism before modifying device assets. Keep connectivity states distinguishable and authentication unchanged.

Report artifact: cc-glyphs-24A446-metadata (workflow linked above).
