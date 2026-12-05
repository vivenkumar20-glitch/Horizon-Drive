# Greenvale: countryside visual slice

## Checkpoint and measured baseline

The first art slice is the first roughly 270 m of the existing 500 m Greenvale B01. The release checkpoint is v26, game commit `7e8e122b57fc8c643e92c8ad11f63f932a767278`. Existing controls, steering, collision, progression, guardrail gate, 3D draw distances and minimap are not redesign targets. The route does not expand in this pass.

The actual entry scene is `game/scenes/driving/greenvale.tscn`, Godot 4.4.1 Compatibility. Both the Web export and signed Android debug APK use it. The private website transfers game assets, not rendered frames; WebGL 2 on the device renders the scene. CI uses Chromium with software SwiftShader; the user reported smooth driving in standalone Android Chrome on v26. No device FPS or thermal trace is available. Separate the optional Smooth preset's 3D scale from the authored 800 × 450 logical design size. Pillar bars are visible in the 844 × 390 CI game canvas because it preserves the 800:450 view; black space outside the supplied reference picture is not a game setting.

V26 CI run 47470660431, artifact 15911512170: at scale 1.0 the post-optimization medians were 700 ms parked and 766.7 ms driving in software Chromium. These are comparison figures, not device FPS. At approximately 151 m, the existing playable screenshot shows a crisp HUD beside blurred cloud forms, low canopy coverage, olive field areas and near-flat distant ridges. The asphalt already uses mipmaps and an anisotropic sample. The current build uses a 2048 web directional shadow atlas independently of screen resolution; keep that performance gain.

## First implementation pass

- Keep the right-side field and farm gate legible; frame the road with three replacement, repositioned CC0 tevy Grey Alders (1,980 triangles each) instead of increasing tree count. The original tree and road collision data are preserved.
- Use the licensed 1K Meadow Ground color at a 2 m repeat, with the existing mipmapped sample and independent gravel detail. The greener field palette, taller existing near-verge grass and color sections painted into existing far ridges replace uniform coverage without adding another terrain texture lookup or extra LOD objects.
- Push the sky toward blue, reduce the heavy cloud cover and slightly reduce near haze while retaining distance fog. This uses the existing licensed cloud texture; it is not a new sky capture.
- Do not adjust camera, paint or controls in the first A/B so scenery is compared at the exact same chase camera. The first candidate was withheld: the large close Quaternius crowns had an obvious stylized silhouette and bright turf overshot the palette; software timing worsened despite equal output pixel dimensions. The revised candidate uses lower-cost natural alder silhouettes, setbacks and more reserved grass color and coverage. Next inspect the car's white-paint highlight range, contact shadow, sky detail, and chase frame. Avoid changing several performance-sensitive systems before measuring the first pass.

## Compare before publishing

Run the standard GitHub verification. The browser harness compares the legacy art profile against the candidate at 62, 150 and 245 m, same chase camera, same default Full resolution and same performance settings. The 62 m probe samples 24 parked and 24 driving frames per variant, repeats in reverse order, and drops the first sample. It records CSS and backing dimensions, device pixel ratio, Godot window and viewport dimensions, selected preset, scale, draw counters, reported texture memory and browser startup time. Zero/unavailable engine counters are not claims of zero work or memory. Use real gameplay captures and review road edges, sky, shadows and asset grounding before accepting the branch. Full 500 m touch drive, restart, gate and car checks must still pass. Any handheld frame rate or thermal claim requires a measured phone run.
