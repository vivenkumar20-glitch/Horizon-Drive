# Greenvale sedan comparison

Both views use the driving scene's chase camera with zero speed and steering, 1.7 m lateral offset, the same route seed, and eight settled frames at each station. The Godot 4.4.1 Compatibility viewport was captured on Linux with Mesa llvmpipe. The start of the existing road mesh is visible behind both cars at 0 m.

| Station | Kenney baseline | Innerscene replacement |
|---|---|---|
| 0 m | ![Baseline at start](before-0.png) | ![Electric sedan at start](after-0.png) |
| 150 m | ![Baseline on route](before-150.png) | ![Electric sedan on route](after-150.png) |

The two candidate GLBs were imported and viewed from these same poses. The smaller blue sedan had a nearly planar rear window and rectangular lamp blocks. The electric model shows a curved roof and rear glass, a visible cabin, mirrors and narrower tail lamps. Its original white highlights obscured the rear panel. Steel-blue paint retains the panel shape in Greenvale's existing sun and sky reflections. The source paint uses metallic 0.4 and roughness 0.25. Its tinted glass and silver wheel materials are retained. No reflection probes were added.

| Vehicle | GLB bytes | Triangles | Mesh surfaces |
|---|---:|---:|---:|
| Kenney prototype | 184,504 | 2,032 | 5 |
| Innerscene standard candidate | 641,908 | 16,300 | 73 |
| Innerscene electric source | 1,145,140 | 18,088 | 20 |
| In-game electric, with individually rotating wheels | 528,000 | 18,088 | 26 |

The shipped visual measures 4.999 m long, 2.331 m across the mirrors and 1.482 m high. The wheelbase is 2.960 m; each wheel spins around its measured tire center at a radius of 0.355 m. The brake calipers stay fixed. The Godot-imported scene has four wheel pivots and all 26 surfaces have materials. All four tire bottoms were within 0.00002 m of the local road plane at rest.

The original thirteen 2048 × 2048 color maps each vary by at most one 8-bit value per channel. The offline conversion replaces them with linear material colors, retains the original triangles and groups static geometry by material. The Python conversion requires NumPy and Pillow only when rebuilding the model. The committed GLB has no runtime texture downloads. Source and output SHA-256 are in the approved manifest. Both candidates were published as original CC0 work by Innerscene. [Selected model and license](https://www.innerscene.com/tools/library/3d-parts/electric-performance-sedan-four-doors-generic-white-v2-812a4012) · [Standard candidate and license](https://www.innerscene.com/tools/library/3d-parts/sedan-car-42109739)

Revert the sedan PR to restore the preceding model and wheel setup. The baseline is commit 7884b8664d7c1cb16c192b89cdc3fccea2e02f04.
