# Greenvale B01 verification

The main scene starts the 500 m countryside route in landscape. Its baked curve supplies distance in meters. Two simultaneous touches drive and steer. Braking reduces speed to zero, and the arrival screen offers another drive. Steering is assisted relative to the road centerline.

The clean asset-import test ran with the pinned Godot 4.4.1 editor, Mesa and a virtual display. The Web and Android presets use the Compatibility renderer. The asset catalog covers four licensed assets and seven original source files. The sedan palette remains embedded in the distributed GLB.

The Linux cloud test exercised the exported Web build in Chromium 156.0.8078.79, using software WebGL 2 and an 844 × 390 touch viewport. It accelerated, added a second steering contact, braked to a complete stop, drove to the 500 m boundary and restarted by touch. The test saved greenvale-drive.png and greenvale-arrival.png. The headless simulation independently reached 500 m and reset. tools/check.sh also verified the signed ARM64 Android debug package and emitted its SHA-256. Artifact files can be opened on the successful run for the current PR.

Physical Android installation, native frame pacing, memory and thermal behavior remain unmeasured. The car, tree and ground textures are licensed prototype art. Final visual acceptance and expanded vehicle dynamics remain open.
