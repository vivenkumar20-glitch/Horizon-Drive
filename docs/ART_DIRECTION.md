# Greenvale: countryside visual slice

## Checkpoint and measured baseline

The first art slice is the first roughly 270 m of the existing 500 m Greenvale B01. The release checkpoint is v26, game commit `7e8e122b57fc8c643e92c8ad11f63f932a767278`. Existing controls, steering, collision, progression, guardrail gate, 3D draw distances and minimap are not redesign targets. The route does not expand in this pass.

The actual entry scene is `game/scenes/driving/greenvale.tscn`, Godot 4.4.1 Compatibility. Both the Web export and signed Android debug APK use it. The private website transfers game assets, not rendered frames; WebGL 2 on the device renders the scene. CI uses Chromium with software SwiftShader; the user reported smooth driving in standalone Android Chrome on v26. No device FPS or thermal trace is available. Separate the optional Smooth preset's 3D scale from the authored 800 × 450 logical design size. Pillar bars are visible in the 844 × 390 CI game canvas because it preserves the 800:450 view; black space outside the supplied reference picture is not a game setting.

V26 CI run 47470660431, artifact 15911512170: at scale 1.0 the post-optimization medians were 700 ms parked and 766.7 ms driving in software Chromium. These are comparison figures, not device FPS. At approximately 151 m, the existing playable screenshot shows a crisp HUD beside blurred cloud forms, low canopy coverage, olive field areas and near-flat distant ridges. The asphalt already uses mipmaps and an anisotropic sample. The current build uses a 2048 web directional shadow atlas independently of screen resolution; keep that performance gain.

## First implementation pass

- Keep the right-side field and farm gate legible; keep released foreground placement in the lean candidate. Test three CC0 tevy Grey Alder replacements (1,980 triangles each) only in the foliage-cost probe. The original tree and road collision data are preserved.
- Use the licensed 1K Meadow Ground color at a 2 m repeat, with one trilinear terrain sample and independent anisotropic gravel detail (road shading unchanged). The greener field palette, taller existing near-verge grass and color sections painted into existing far ridges replace uniform coverage without adding another terrain texture lookup or extra LOD objects.
- Push the sky toward blue, reduce the heavy cloud cover and slightly reduce near haze while retaining distance fog. This uses the existing licensed cloud texture; it is not a new sky capture.
- Do not adjust camera, paint or controls in the first A/B so scenery is compared at the exact same chase camera. The first candidate was withheld: the large close Quaternius crowns had an obvious stylized silhouette and bright turf overshot the palette; software timing worsened despite equal output pixel dimensions. The second candidate confirmed repeatable cost even with a lower triangle count. The lean candidate retains existing foliage and keeps new alders and larger grass patches behind a test flag to isolate their cost. Next inspect the car's white-paint highlight range, contact shadow, sky detail, and chase frame. Avoid changing several performance-sensitive systems before measuring the first pass.

## Compare before publishing

Run the standard GitHub verification. The browser harness compares the legacy art profile against the candidate at 62, 150 and 245 m, same chase camera, same default Full resolution and same performance settings. The 62 m probe samples 24 parked and 24 driving frames per variant, repeats in reverse order, drops the first sample and then compares the same art with the foliage trial enabled. It records CSS and backing dimensions, device pixel ratio, Godot window and viewport dimensions, selected preset, scale, draw counters, reported texture memory and browser startup time. Zero/unavailable engine counters are not claims of zero work or memory. Use real gameplay captures and review road edges, sky, shadows and asset grounding before accepting the branch. Full 500 m touch drive, restart, gate and car checks must still pass. Any handheld frame rate or thermal claim requires a measured phone run.

## Second pass: grounded Carrera, same route

The v27 scenery and existing car model, driving physics, controls and cameras are unchanged. A small untextured, two-triangle contact plane follows the road normal/yaw under the car, with no new light, physics collider, texture or shadow draw. It fades as the car approaches the road edge, and disappears through the farm opening off the road. The real sun shadow remains. A local paint material override reduces clipped white highlights without changing the model, tail lights, wheel geometry or owner-selected white appearance.

The headless test checks the contact plane's pitch and height at six stations, off-road fade and reset alongside existing wheel/brake/guardrail/route tests. Compare v27 against the grounding candidate at 0/62/150/300/450 m in the same scenery and full render scale; 62 m stays the measured A/B and B/A check. Inspect under the rear wheels and across slopes for clipping or shimmering. This pass does not assert device FPS or complete the overall art review.

## Daylight contrast trial

Owner feedback: color is still washed out. Keep the accepted v28 car and geometry; this is a direct-light versus ambient-fill change, not a saturation filter or render-scale change. Maintain the same sun angle, shadows, textures and UI. Lower/cool ambient fill for tree/roadside shade, balance with modestly stronger warm direct sunlight, reduce the haze slightly and retain cool distance separation. Verify white paint isn't clipped again, asphalt doesn't go gray-white, and shadow detail is still legible.

Capture exact v28 baseline with `--daylight-baseline` and the candidate from the same chase camera at 0/62/150/300/450 m. Both variants must include Carrera grounding plus v27 meadow. Record parked and moving full-resolution tests in both orders, compare stills in sun and shade, and complete the full B01 touch test. This pass reuses the existing cloud image; it is not a higher-resolution sky replacement.

## Coherent first bend — combined review

The owner asked to stop shipping individually subtle tweaks. Keep the verified daylight contrast as an ingredient of this pass, not a separate release. Use real 2K photo cloud detail in the existing one-sample sky cover, intentional warm pasture and darker hedgerow fields, stronger woodland ridges and the premade dry-stone boundary behind the west rail. No gameplay obstacle, extra light, second texture read or expanding road. The landscape extends past the bend visually, not as a new driveable region. Keep the existing 500 m acceptance gate and same camera for matched frames; review on Android browser as available. `--composition-baseline` retains v28 car, layout and lighting, which is the actual comparison. The isolated Codex planting helper (source commit f4b7a25cfba8100ce370658fbb17fe2fda959a41) is integrated: grass, hazel and woodland are relocated within the slice after existing filters, with unchanged counts, authored scales and batch paths. The helper’s isolated 4.4.1 test covered 24,120 deterministic cases. Full chase-camera and benchmark review still gate release.

### Sky and field tuning

The reframed additive cover clipped into a white bank; the candidate now uses a bounded photographic panorama (same CC0 source) and one sky texture lookup in place of additive coverage. The complete broad field/short-verge tint now runs on existing strip vertices, not per ground pixel. Road and gravel texture filtering and the v28 baseline shader path are preserved.
