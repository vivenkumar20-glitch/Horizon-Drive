# HORIZON DRIVE
## Game design, world map, technical architecture & production master plan

**Document ID:** HD-MASTER-001  
**Revision:** 1.0 — proposed production baseline  
**Date:** 2026-12-03  
**Audience:** Project owner, Dot (where available), Codex, future contributors  
**Project type:** Asset-first, relaxing, continuous-road 3D driving simulator for Android  
**Budget:** ₹0 additional spending; existing account allowances only  
**Status:** Planning specification; no game implementation, asset acquisition, build or performance result is claimed.

> **North star:** A peaceful, believable drive through a changing landscape. The road continues into new territory instead of forcing the player around a small circular map. The player stays in the car. Invest the graphical budget in the world visible from the road, not in features the player cannot use.

---

## 0. How to use this document

This single file is the master specification. Put it at `docs/MASTER_PLAN.md` in the project repository. The first Codex task should read it, create a concise root `AGENTS.md` that points to it, and implement only the first approved milestone. The plan is not an instruction to generate the entire game in one task. Changes to this plan must be documented, reviewed and versioned.

**Notation:** MUST = mandatory; SHOULD = recommended unless evidence justifies an exception; MAY = optional. All numeric budgets are starting engineering targets, not measurements. All proposed names, distances, control layouts and world geography are design choices awaiting owner approval. Asset sources are discovery candidates, not an acquired library.

### Contents

1. [Vision, scope and experience](#1-vision-scope-and-experience)
2. [World map and level design](#2-world-map-and-level-design)
3. [Driving, traffic and gameplay](#3-driving-traffic-and-gameplay)
4. [Art direction and visual benchmark](#4-art-direction-and-visual-benchmark)
5. [AssetHub: sourcing and processing](#5-assethub-sourcing-and-processing)
6. [Rendering and shader specification](#6-rendering-and-shader-specification)
7. [World and streaming architecture](#7-world-and-streaming-architecture)
8. [Audio, interface and persistence](#8-audio-interface-and-persistence)
9. [Engine, cloud tools and free-cost policy](#9-engine-cloud-tools-and-free-cost-policy)
10. [Repository, CI and development operations](#10-repository-ci-and-development-operations)
11. [Android optimization and QA](#11-android-optimization-and-qa)
12. [Milestones and detailed backlog](#12-milestones-and-detailed-backlog)
13. [Dot and Codex operating protocol](#13-dot-and-codex-operating-protocol)
14. [Release, risks and decisions](#14-release-risks-and-decisions)
15. [First actions and bootstrap task](#15-first-actions-and-bootstrap-task)
16. [Official references](#16-official-references)

---

## 1. Vision, scope and experience

### 1.1 Product definition

| Dimension | Specification |
|---|---|
| Working title | Horizon Drive (not trademark-checked) |
| Genre | Relaxing road-trip / free-driving simulator |
| Primary platform | Native Android, landscape orientation |
| Development access | Entirely remote; phone browser / ChatGPT app only; no desktop or local development installations |
| Preview | Playable WebGL 2 web build on phone; remote native Android testing when feasible |
| Camera | Smooth third-person chase camera; optional cockpit camera only after a suitable licensed interior exists |
| Visual style | Grounded, moderately realistic, natural color palette; reference: user-provided countryside driving screenshot |
| Core mode | Start, choose a route or simply drive; no timers, compulsory goals or artificial end-of-level resets |
| World | Continuous seeded road network; authored initial route with procedural expansion |
| Network | Native game should work offline once installed; no backend/account required for gameplay |
| Revenue | None initially; no ads, in-app purchases, paid services or mandatory subscriptions |
| Player role | Driver only; no character walking, building interiors or combat |

### 1.2 Experience pillars

- **Relaxation:** no time pressure, punishments for minor mistakes, intrusive pop-ups or compulsory grinding. Pause and resume a journey naturally.
- **Believable visuals:** real artist-authored/scanned assets, physical proportions, layered terrain, natural light and credible surface response.
- **Continuity:** real movement through space, distinct regions, seamless forward travel, persistent geography on backtracking.
- **Driving feel:** progressive acceleration/braking, forgiving but grounded handling, stable camera and convincing vehicle audio.
- **Accessibility:** responsive touch controls, low-clutter interface, scalable control size and selectable quality levels.
- **Sustainability:** modest asset footprint, capped workload, measurable mobile performance, no unexpected bills.

### 1.3 Player loop

```mermaid
flowchart TD
    A[Open game] --> B{New or continue?}
    B -->|New| C[Select car and starting region]
    B -->|Continue| D[Restore saved route and car state]
    C --> E[Drive]
    D --> E
    E --> F[Discover scenery and junctions]
    F --> G[Choose next road or keep going]
    G --> E
    E --> H[Optional roadside stop or photo view]
    H --> E
    E --> I[Pause and save]
    I --> B
```

No need for a mission system, inventory, economy or unlock tree in the first release. Distance travelled and scenic discoveries can be optional noncompetitive statistics. A roadside stop is simply parking, not leaving the vehicle.

### 1.4 Scope control

| P0 — initial playable release | P1 — only after P0 is stable | Out of scope |
|---|---|---|
| One polished generic car, touch controls, chase camera | More licensed cars, cockpit, optional radio | GTA-style on-foot exploration |
| Continuous countryside, forest, city, coast and highway route | Additional region styles, tunnels and bridges | Multiplayer, online accounts, live services |
| Basic traffic and forgiving collisions | Rich traffic rules, additional weather | Racing campaign, crime, combat, vehicle damage simulation |
| Daylight, golden hour, basic night | Rain/wet roads, clouds and weather transitions | Ray tracing, desktop-only GI, expensive full-world simulation |
| Save/resume, settings, audio, credits | Photo mode, route bookmarks | Enterable buildings, pedestrians with complex AI |
| Native APK and a browser preview | Store publication if separately approved | Paid API keys, paid assets, paid GPUs |

---

## 2. World map and level design

### 2.1 World topology

Use a fictional temperate coastal region, with countryside similar to the reference screenshot. Adopt right-hand traffic with consistent signage as an initial design decision (switching traffic side requires a global configuration and tests). No copyrighted map or copied commercial game's layout. Build an authored scenic backbone with procedural, seeded local variation and an extensible road graph. The world is not an infinite straight road: curves, elevation, junctions, landmarks and optional side roads give it character.

The first substantial route is **approximately 36 km** (illustrative target); at an average moving speed of 60 km/h, it is roughly 36 minutes of driving before stops. Only a 500 m slice is required for the first visual milestone. The route is extended incrementally rather than created all at once. The road must continue past the last authored district into generated territory; no teleport to the beginning. If a prototype ends before expansion exists, show a clearly marked prototype boundary rather than pretending it is endless.

### 2.2 Schematic world map (not geographic scale)

```text
                                    N
                                    ^
         distant hills / ridge      |
   +----------------------------------------------------------------+
   |  [A] WESTHAVEN CITY km 0                                        |
   |  Spawn / suburbs / shops                                       |
   |       | city boulevard                                         |
   |       +---- [B] MEADOW CROSS km 4 ---- country lane --- farm   |
   |                      \                                         |
   |                       \ [C] GREENVALE km 9                    |
   |                        \ open fields / stone walls            |
   |                         \___ [D] PINE RIDGE km 14              |
   |                                | winding forest / overlooks   |
   |                                +--- optional scenic turnout   |
   |                                \                               |
   |                                 [E] RIDGE PASS km 19           |
   |                                       \                        |
   |                                        [F] COASTAL HWY km 23   |~~~~
   |                                              \                 | OCEAN
   |                                               [G] SAND BAY km28|~~~~
   |                                                 \              |~~~~
   |                                                  [H] EASTPORT  |~~~~
   |                                                      km 33    |~~~~
   +-------------------------------------------------------\--------+~~~~
                                                            [I] km 36+
                                                             |
                                                             v
                                                       NEW REGIONS
```

```mermaid
flowchart LR
    A[Westhaven 0 km] --> B[Meadow Cross 4 km]
    B --> C[Greenvale 9 km]
    C --> D[Pine Ridge 14 km]
    D --> E[Ridge Pass 19 km]
    E --> F[Coastal Highway 23 km]
    F --> G[Sand Bay 28 km]
    G --> H[Eastport 33 km]
    H --> I[Expansion gateway 36 km]
    I --> J[Next seeded region]
    J --> K[Further seeded regions]
    B --- X[Farm side road]
    D --- Y[Scenic turnout]
```

Main route distance is measured along the road centerline, not straight-line map distance. Junction connections are bidirectional unless signage states otherwise. Natural optional loops may exist as side routes, but the main travel system MUST NOT force repeated loops. Backtracking is allowed and must reproduce the same landmarks.

### 2.3 Region cards and production content

| ID / distance | Character and road | Visible assets and landmarks | Transition |
|---|---|---|---|
| A / 0–4 km | Westhaven: small urban district; 30–50 km/h streets, 2–4 lanes | Brick/concrete shops, textured façades, streetlights, curbs, traffic signs, parked vehicles | Building density declines into suburbs and fields |
| B / 4–9 km | Meadow Cross: rural settlements; 40–70 km/h | Hedgerows, houses, farm gates, wooden fences, stone walls, fields | Settlements thin; terrain opens |
| C / 9–14 km | Greenvale: open countryside; 50–80 km/h | Rolling grassy hills, real broadleaf trees, pasture, occasional barns, stone walls | Fields turn to mixed woodland |
| D / 14–19 km | Pine Ridge: forest road; 40–65 km/h | Pine and mixed trees, leaf litter, rocks, shaded bends, lookout | Trees thin at rising terrain |
| E / 19–23 km | Ridge Pass: hills and descent; 40–70 km/h | Cut slopes, guardrails, sparse shrubs, distant horizon | Distant sea gradually becomes visible |
| F / 23–28 km | Coastal Highway: open sea views; 60–90 km/h | Cliffs, ocean, barriers, palms or coastal plants where ecologically coherent, road signs | Shore opens into beach district |
| G / 28–33 km | Sand Bay: beach road; 30–60 km/h | Sand, promenades, low-rise buildings, coastal vegetation, gentle water | Increasing street density |
| H / 33–36 km | Eastport: coastal town; 30–50 km/h | Apartments, waterfront shops, streetlights, town gateway | Suburban road feeds next region |
| I / 36+ km | Expansion corridor | Seeded new districts assembled from approved biome recipes | No forced reset; new region has its own identity |

Speeds are game-design targets, not real jurisdictional rules. Region boundaries should blend over roughly 300–800 m as the terrain and density permit. Create region-specific palettes, building setbacks, plant species distributions, elevation ranges and landmark budgets. Don't abruptly change terrain textures, sky or tree species at a chunk boundary.

### 2.4 Road design standards

- Work in meters (1 Godot unit ≈ 1 m); vehicle and road scale must agree. Initial lane width 3.0–3.5 m, shoulders 0.5–1.5 m depending on road class, sidewalk 1.5–2.5 m in towns.
- Road splines define centerline, elevation, banking, lane count, markings, speed profile and connection IDs. Sample adaptively based on curvature; smooth tangents across segment boundaries.
- Surface mesh is procedural engineering geometry, not a substitute for required real visual assets. Use existing asphalt PBR maps, consistent UVs and road markings layered as geometry or compatible shader/decal solution; prevent z-fighting.
- Flatten/blend terrain around the road cross-section, never leave terrain poking through the pavement. Include drainage shoulders, verges, curb transitions, guardrails and intersections.
- Avoid near-90-degree highway turns, sudden elevation steps, unrealistic banks, disconnected lanes and hairpins inappropriate to the speed target. Test maximum gradient and safe curve-speed relations against vehicle behavior.
- Use simplified collision surfaces separate from visible geometry. Road geometry and collider must remain aligned. Off-road terrain has a simple collider only where reachable.
- Add junctions with lane graph connectivity and stop/yield priorities. No invisible walls across legal routes. Side roads may end at clearly designed turnarounds or connect to future regions.

### 2.5 Reference benchmark slice: Greenvale B01

The first art test is a **500 m countryside route**, independent of the 36 km production world. It is the visual acceptance gate for all later environments.

```text
0 m        100 m       200 m       300 m       400 m       500 m
START ---- fence ----- soft bend -- stone wall -- crest ----- VIEW
           grass       mixed tree  pasture      distant hills
           verge       grouping    gate         sky + horizon
```

Required: one proper generic sedan, detailed foreground grass, at least two visually distinct real tree assets, natural ground transitions, textured asphalt and lane markings, wooden fence or wall, rolling hills, credible sunlight/shadows, sky/clouds and distant scenery. No buildings necessary for this first slice. Render shots at 0, 150, 300 and 450 m; include a rear chase view, side-facing roadside detail and a low-angle road/grass close-up. Create a 30–60 s automated drive recording if the remote renderer supports it. If the capture pipeline is unavailable, publish the actual browser build and ask the owner to review it.

---

## 3. Driving, traffic and gameplay

### 3.1 Vehicle architecture

Start with one generic, licensed, realistic sedan or hatchback. Prefer separable wheels, meaningful wheel origins and actual UV/material data. Reject branded/ripped game models unless rights are expressly established; use fictional branding. Use a physics body and wheel contact solution; prototype Godot VehicleBody3D/VehicleWheel3D only if it passes handling tests, otherwise use a documented raycast-wheel suspension with rigid-body forces. No custom physics engine rewrite unless measured evidence justifies it.

| Component | Required behavior |
|---|---|
| Powertrain | Torque/acceleration curve, soft top-speed limit, throttle response, simple automatic gearing |
| Steering | Speed-sensitive steering limits, smooth return, optional assistance |
| Suspension | Wheel contact, spring-damper response, visible wheel travel, controlled body roll |
| Braking | Progressive brake, low-speed stop, reverse after stationary hold or explicit selector |
| Grip | Distinguish road/grass; forgiving lateral slip, no uncontrolled arcade spin |
| Collision | Simplified chassis shape, safe rebound, optional reset to nearest valid road lane |
| Camera | Damped chase target, speed-adaptive FOV, terrain/collision avoidance, no sudden snapping |
| Vehicle visuals | Separate wheel rotation/steering, glass, paint, tire rubber and lights |

Suggested initial tuning: mass 1,200–1,600 kg; speed cap around 120 km/h for base car; 60 Hz fixed physics target, independently interpolated rendering. Values are tuning defaults. Validate on slopes, bends, reversing, braking and off-road recovery. Never claim physically accurate simulation without tests.

### 3.2 Touch controls and assist

Landscape layout: steering buttons or optional virtual wheel on left, accelerate/brake on right, compact gear/reverse and pause controls; scalable touch zones, multi-touch, safe-area margins, optional auto-accelerate. Provide sensitivity and camera distance settings. Don't require accelerometer controls; tilt MAY be added after button controls work. Release inputs when browser/app loses focus, screen rotates or pause opens. Native back action pauses or returns safely.

### 3.3 Traffic and road rules

Implement lightweight traffic after solo driving and streaming are stable. Vehicles follow lane graph paths with desired speed, headway, braking, lane-change checks, intersection priority and simple signal phases. Use near-player physics/collision and distant kinematic or abstract simulation. Reuse object pools; spawn behind sightline or at safe distant nodes; avoid visible pop-in, overlap or spawning inside the player.

Initial targets: 5–12 nearby active vehicles depending on device; raise only after profiling. Traffic density adjustable, including off. No dense pedestrian AI. Detect deadlocks and recover outside view; collisions must not permanently block the route. If player stops, traffic should pass only where safe in the simulation. For P0, simple yielding and single-lane following are acceptable; advanced overtaking is P1.

### 3.4 Relaxation features and fail states

No mandatory fuel, damage costs or fail screen. Optional fuel gauge/cosmetics are P1. Let player reset car if stuck, restart at last safe position, turn off traffic, mute music and pause. Save automatically at safe intervals (e.g., 30–60 seconds) and on pause when possible. Keep the camera steady; avoid exaggerated motion blur, loud alarms and camera shake. No gameplay input requires a network account.

---

## 4. Art direction and visual benchmark

### 4.1 Visual bible

The supplied screenshot is a target for scene composition and credibility, not a requirement to reproduce its specific content or extract copyrighted assets. Match the visual principles: landscape scale, a grounded vehicle, rolling hills, real grass and trees, road edges, stone/wood detail, atmospheric perspective and daylight. Do not copy commercial game's meshes, textures, branding or UI.

- Natural earth/grass/sky palette; avoid oversaturated green, neon lighting, flat unlit color and toy-like plastic materials.
- Use real proportions and believable placement: trees of different sizes, grass growing on verges rather than road, fence following terrain, structures facing access roads, signage readable at driving speed.
- Compose near/middle/far layers; frame the road with foliage or walls without blocking visibility. Landmarks visible ahead should motivate travel.
- The player car and closest road/vegetation get the most attention. Distant hills and skyline use lower-detail silhouettes and textured surfaces. No detailed interiors for inaccessible buildings.
- Avoid repeating identical tree rotations, exact prefab patterns, uniformly random clutter and obvious texture tiling. Variants must be deterministic.
- Use textures and shading to convey fine detail; avoid unnecessary geometry, alpha overdraw and high-frequency visual noise.

### 4.2 Visual approval rubric (0–5 each)

| Criterion | What earns 4 or 5 |
|---|---|
| Assets | Real identifiable geometry/materials; matching style; no crude substitutes |
| Road and terrain | Convincing asphalt, markings, edge transitions, hills; no seams |
| Vegetation | Natural density, scale, foliage, grass fade and gentle movement |
| Light and sky | Consistent sun direction, readable shadows, believable horizon and exposure |
| Vehicle and camera | Grounded tires, convincing paint, stable composition |
| Environment placement | Coherent roadside scene, good variation and sightlines |
| Technical cleanliness | No missing maps, obvious clipping, z-fighting, broken geometry or severe popping |

Proposed approval: at least 28/35 total and no criterion below 3; zero blocking defects. The owner approves the look using actual screenshots/video/browser gameplay; a reviewer may assist but cannot certify aesthetics solely from code. Compare identical camera paths, time/weather and build settings between revisions. Reference images and mockups are not game evidence.

### 4.3 Camera / scene test matrix

| Scene | Conditions | Acceptance focus |
|---|---|---|
| B01 rural | Clear midday, golden hour | Road material, grass, tree silhouette, contact and sun shadows |
| B02 forest (later) | Clear midday, cloudy | Foliage shading, path continuity, shadow stability |
| B03 urban (later) | Day, dusk | Façade scale, sidewalks, intersections, streetlights |
| B04 coastal (later) | Day, golden hour | Shoreline, water, horizon and reflections |
| B05 night (later) | Dark sky, headlights | Visibility, readable road edges, no excessive bloom |
| B06 rain (P1) | Overcast, wet road | Wet roughness, particles, visibility and performance |

---

## 5. AssetHub: sourcing and processing

### 5.1 Policy: existing assets first

**MUST NOT** invent primary visible trees, shrubs, grass, vehicles, buildings, rocks, props, sky images, surface texture artwork or audio from primitive geometry or generated imagery when suitable legally reusable assets exist. This is a firm owner requirement. Procedural road meshes, heightfield terrain, collision shapes, terrain distribution, LODs, shader math and utility geometry are appropriate engineering work. Debug primitives may exist only in isolated test scenes and never pass as approved production art.

No ripped game models, unauthorized asset-store packs, copyrighted logos/music, unknown licenses, paywalled downloads, credential bypass, scraping against terms or unverified third-party archives. Free to download does not mean free to redistribute on a public GitHub repository or as part of a game. Prefer CC0, then CC BY with credits; other licenses require explicit review. Reject NC/ND/editorial and unclear terms for the standard pipeline. Verify the specific asset's license and provider terms at acquisition and retain evidence.

### 5.2 Provider registry

| Provider | Intended acquisition | Access / caveat |
|---|---|---|
| [Poly Haven](https://polyhaven.com/) | Models, vegetation, rocks, PBR materials, HDRI skies | CC0 assets; [public API](https://polyhaven.com/our-api), respect current terms, user-agent, limits and required live-API credit |
| [ambientCG](https://ambientcg.com/) | Asphalt, soil, gravel, grass, brick, sand, concrete, metal, HDRIs | [CC0](https://docs.ambientcg.com/license/); [API v3](https://docs.ambientcg.com/api/v3/), resolve documented download paths |
| [OpenGameArt](https://opengameart.org/) | Supplemental models, textures, sounds, music | Per-item license; approved links only |
| [Sketchfab](https://sketchfab.com/) | Actual realistic vehicles, fences, façades, trees | Per-item download availability, terms, credentials and redistribution rights; do not scrape/bypass |
| [itch.io game assets](https://itch.io/game-assets/free) | Artist-made tree/prop/architecture packs | Per-pack license; direct approved downloads only; verify style |
| [Kenney](https://kenney.nl/assets) | Interface icons, simple utility/audio assets | CC0 asset packs; use only if style matches; avoid stylized environment packs for final art |
| [Freesound](https://freesound.org/) | Engine, wind, birds, waves, rain | Per-sound license and access; only authorized downloads; no NC by default |
| [Google Fonts](https://fonts.google.com/) | Clean readable interface font | Confirm specific font license and bundle notices; system fonts are fallback |

No dependency on a paid asset service or a private API key for baseline. If a vehicle/architecture asset cannot legally be obtained automatically, put the exact candidate listing and reason in the approval queue. The owner may authorize a compliant remote download through a supported cloud browser, or choose another source. No local phone file transfer required for the planned workflow. Some services may not support a zero-interaction path; that is a blocker, not permission to bypass.

### 5.3 Acquisition interface and data flow

```mermaid
flowchart TD
    A[Art brief / asset need] --> B[Provider adapters and search]
    B --> C[Candidate catalog with preview and license]
    C --> D{Approved source and redistributable?}
    D -->|No| X[Reject or manual review]
    D -->|Yes| E[Download to remote cache]
    E --> F[Validate hash, type, archive safety]
    F --> G[Blender / texture processing]
    G --> H[Inspect scale, triangles, UVs, materials, LOD]
    H --> I{Technical and visual QA}
    I -->|Fail| Y[Repair or replace asset]
    I -->|Pass| J[Lock manifest and processed output]
    J --> K[Godot import / scene integration]
    K --> L[Generate credits and provenance report]
```

Proposed command-line contract (implement these commands, not assume they already exist):

```bash
python -m tools.assethub search --provider polyhaven --query tree --limit 12
python -m tools.assethub search --provider ambientcg --query asphalt --limit 12
python -m tools.assethub approve --candidate <candidate-id> --review-file <approval.json>
python -m tools.assethub fetch --manifest assets/manifests/approved.json --offline-cache .cache/assets
python -m tools.assethub process --asset <asset-id> --profile mobile
python -m tools.assethub validate --manifest assets/manifests/approved.json
python -m tools.assethub report --out reports/assets.json
```

Adapters implement `search`, `metadata`, `resolve_download`, `fetch` and `license_evidence`. Download only allowlisted HTTPS hosts with capped sizes, timeouts, exponential backoff, retries, redirects checked against policy and atomic writes. Use a meaningful user-agent and avoid bulk mirroring. Reject executable content, archive traversal, symlinks escaping extraction root, zip bombs and invalid formats; never execute scripts embedded in downloaded assets. Store SHA-256 of source and derived outputs; verify before reuse. Manifest must pin source version/hash; missing hashes block reproducible build until reviewed.

### 5.4 Registry schema example (illustrative; not a real acquired asset)

```json
{
  "id": "hd.tree.broadleaf.001",
  "status": "candidate",
  "provider": "polyhaven",
  "provider_asset_id": null,
  "source_url": null,
  "download_url": null,
  "license": "CC0-1.0",
  "license_evidence_url": null,
  "author": null,
  "source_sha256": null,
  "processed_sha256": null,
  "source_format": null,
  "processed_path": "game/assets/vegetation/broadleaf_001.glb",
  "units": "meters",
  "triangles_by_lod": null,
  "texture_dimensions": null,
  "bounds_m": null,
  "material_profile": "foliage",
  "allowed_public_redistribution": null,
  "attribution_required": null,
  "reviewed_by": null,
  "preview_path": null,
  "processing_recipe_version": "1",
  "notes": "Example only; no approval or download has occurred."
}
```

### 5.5 Asset inventory target

| Category | B01 minimum candidates accepted | P0 target distinct assets/variants | Quality focus |
|---|---:|---:|---|
| Hero vehicle | 1 | 1 | Wheel separation, dimensions, paint/glass, interior optional |
| Traffic vehicles | 0 | 5–8 | Reasonable proportions, simple collision and shared materials |
| Trees | 2 | 10–15 | Broadleaf/conifer/coastal variants, actual foliage and bark |
| Grass/flowers/shrubs | 3 | 12–20 | Alpha-tested geometry/cards, natural colors, LOD |
| Rocks/terrain props | 2 | 10–15 | Silhouette, variation, natural contact |
| Ground/road PBR sets | 4 | 15–25 | Asphalt, grass, dirt, stone, sand, concrete, wear |
| Fences, walls, signs, barriers | 2 | 15–25 | Modular length, scale, UV continuity |
| Buildings/façades | 0 | 15–25 | Residential, commercial, town, compatible style |
| Skies/HDRIs | 1 | 3–5 | Clear, golden hour, overcast, night if available |
| Audio clips/loops | 0–3 | 10–20 | Engine layers, tires, ambient, UI, legal music optional |

Counts are procurement goals, not guarantees of available assets. Choose coherent packs over isolated mismatched models. A region cannot proceed until its critical art is approved. The target is reusability, not thousands of assets.

### 5.6 Blender and texture processing

- In a remote process, import glTF/GLB, FBX, OBJ or supported source format without executing third-party code. Normalize orientation, transforms, origin, scale, material slots and naming. Preserve intended normal direction, UVs and alpha cutout maps.
- Inspect mesh bounds and triangles; identify duplicate/degenerate faces, missing maps, broken textures, excessive material slots and unused embedded data. Flag repairs that alter appearance materially for review.
- Produce LODs with simplification appropriate to silhouette. Never blindly decimate foliage cards or destroy wheel topology. Use per-asset rules and visually inspect lower LODs. Generate simplified collision only where needed; not all foliage requires collision.
- Prefer GLB as game-ready interchange; use external/shared texture files if deduplication benefits storage. Maintain mipmaps; color maps treated as sRGB, normal/roughness/metal/AO as linear. Use engine-supported VRAM compression for each platform; verify imported settings and normal-map conventions.
- Starting budgets: hero car ~15k–35k triangles, traffic car ~3k–10k near, nearby trees ~1k–8k depending on silhouette, distant trees progressively much lower. These are per-asset starting caps, not universal requirements. Start with 512–1024 px textures; 2048 px only for demonstrably important hero/shared atlas assets. Render and profile before raising budgets.
- Render asset contact sheets in remote Blender if supported; offline render is asset evidence, not in-game evidence. Include front/side and close-up views with consistent lighting. Store manifests, approved optimized assets and credits; raw source cache outside git, subject to storage limits.

### 5.7 License and credits workflow

Generate `THIRD_PARTY_NOTICES.md` from the locked manifest and an in-game credits screen. Retain author, title, URL, license text/link and modifications for attribution licenses. For live Poly Haven API integrations, comply with API credit requirements independently of asset CC0 licensing. Review software licenses separately (e.g., Godot MIT, Blender GPL tool usage, add-ons). Do not assume a tool's license automatically determines game artwork rights. Public-repo publication is a separate approval check for each asset. If the public distribution is not allowed, exclude it from the public repo and find an alternative; do not conceal license restrictions.

---

## 6. Rendering and shader specification

### 6.1 Renderer strategy

Use Godot 4 stable, GDScript and native shader language. Pin a tested engine version and matching export templates in a lock file. Start with **Compatibility** for a shared native Android/WebGL 2 baseline. Evaluate native Mobile renderer as a separate quality profile only when the baseline is approved; do not assume identical features or better performance on all devices. Maintain a renderer capability table checked against the pinned version. A web build is a useful art and interaction preview, not a native Android performance proxy.

Use physically based StandardMaterial3D where adequate. Write custom spatial and sky shaders only for real functional needs. Avoid rewriting the engine's BRDF, shadows or rendering pipeline from scratch. Every shader must compile on its declared platforms and have a cheaper fallback.

### 6.2 Material and shader graphs

The graphs below define the intended data flow; implement them as Godot shader code or VisualShader resources where appropriate, not as diagrams alone. Keep adjustable parameters in reusable material resources and benchmark scenes. Provide defaults, ranges and documentation for artists. No shader is complete without compilation and runtime evidence.

```mermaid
flowchart LR
    A[Albedo sRGB] --> M[PBR material]
    N[Normal linear] --> M
    R[Roughness linear] --> M
    O[AO linear] --> M
    E[Metallic linear] --> M
    L[Sun, ambient sky, reflection] --> M
    M --> F[Shading and exposure]
    F --> G[Frame output]
```

| Shader / resource | Functional requirements | Mobile fallback / cost control |
|---|---|---|
| `road_surface` | Asphalt albedo, normal and roughness; macro wear; dry/wet parameter; clean road UV scale; road-edge blend | 1–2 texture sets, no parallax; separate lane markings |
| `terrain_blend` | Grass/soil/stone/sand masks driven by slope, biome and distance; road verge transition; macro variation | 2–3 active layers per region, precomputed weights; no costly triplanar everywhere |
| `grass_wind` | Existing grass cards/clumps; root-anchored sway, per-instance phase/color, distance fade, alpha cutout | Near geometry only; reduce density, disable distant sway; avoid costly transparency |
| `foliage` | Artist textures, alpha cutout, gentle leaf movement, bark/leaf material separation, subtle translucency approximation if supported | Simplified far meshes/billboards; near-only shadow casting |
| `sky` | Panorama or physically inspired gradient, sun disc/horizon haze; optional cheap layered clouds | Static HDRI/panorama or lightweight sky math; low update frequency |
| `car_paint` | PBR base paint, roughness, metallic, environment reflections, Fresnel/clearcoat where supported | Standard PBR without extra layers; static sky-based reflection |
| `glass` | Controlled transparency or opaque tinted reflection for distant cars/buildings | Opaque tinted windows for traffic and façades |
| `water` | Animated normals, Fresnel, shallow/deep color, horizon and shoreline transition | No screen-space reflections/refraction required; simple sky reflection |
| `night_emissive` | Headlights/taillights, windows and signage emission, synchronized with time | Few actual shadowed lights; emissive-only distant lights |
| `wet_surface` (P1) | Lower roughness, rain response, localized puddle mask | Parameterized road material; no real-time mirror reflections |

### 6.3 Grass and vegetation — real assets, scalable density

```mermaid
flowchart LR
    A[Approved grass geometry and maps] --> B[Seeded placement mask]
    B --> C[Chunked MultiMesh instances]
    D[Wind time and direction] --> E[Vertex root weight and phase]
    C --> E
    E --> F[Alpha cutout and PBR lighting]
    G[Camera distance] --> H[Density and visibility ranges]
    H --> C
    H --> F
```

Grass must have recognizable blade silhouettes close to the road. Source real grass mesh/cards and textures; do not create random green rectangles. Placement masks exclude asphalt, walls, water, building footprints and over-steep slopes. Each instance has seeded scale, rotation, color variation and wind phase. Wind motion is subtle, anchored at roots and synchronized broadly across nearby vegetation. Use small spatial MultiMesh groups with valid bounds; one world-sized MultiMesh defeats culling.

Initial detail zones measured from the camera/road corridor (tune by profiling):

| Range | Representation |
|---|---|
| 0–25 m | Richest grass clumps/cards, foreground props, high-detail tree LOD, selected shadows |
| 25–70 m | Reduced grass density and simplified clusters, medium tree LOD |
| 70–180 m | Mostly terrain textures and occasional simplified shrubs; tree LOD/impostors |
| 180–700 m | Coarse forest groups, distant façade proxies, textured terrain |
| 700 m+ | Low-cost hills, skyline and atmospheric silhouettes; renderer distance budget |

Fade/crossfade or dither where supported and affordable; avoid severe transparent overlap, flicker or visible popping. Wind-displaced bounds must include motion. Profile grass as a fill-rate problem as well as geometry. Use grass shadowing only where affordable and visually justified.

### 6.4 Sky, light and weather

```mermaid
flowchart TD
    T[Time of day] --> S[Sun direction and color]
    T --> K[Sky gradient / HDRI state]
    W[Weather state] --> K
    W --> H[Haze / cloud / wetness]
    S --> D[Directional light and shadows]
    K --> A[Ambient and environment reflections]
    D --> R[Roadside scene]
    A --> R
    H --> R
    R --> O[Renderer-appropriate exposure and output]
```

- Baseline: one directional sun, environment sky and ambient lighting, correctly aligned shadow direction, controllable exposure and color. Use a photographic sky/HDRI from a licensed provider if procedural rendering is not convincing; do not use an invented low-quality gradient alone as final sky.
- Day/night transitions must coordinate sky color, sunlight elevation/intensity, shadow orientation, ambient lighting, headlights and distant windows. Avoid abrupt switches. A time-of-day slider in the benchmark is useful for testing; actual game can use a configurable ~30–60 minute day or fixed time modes.
- Prefer a modest sun shadow distance (start ~60–100 m) and efficient cascades where available; tune resolution and bias to reduce acne/peter-panning. Do not add dynamic shadows to every prop. Contact shadows/SSAO/SSR or volumetric effects are optional renderer-specific features only, never baseline requirements.
- Atmospheric perspective: distant hills slightly lower contrast and more sky-tinted; use supported fog or a low-cost compatible distance-fade implementation. Clouds use sky texture or a lightweight shader. No full volumetric cloud simulation for P0.
- Night: avoid pitch-black road and overbright bloom; one or two relevant headlight spotlights, limited nearby streetlights, emissive distant windows. Verify renderer light limits and keep readable lane markings.
- Weather P1: interpolate clear/overcast/fog/rain; adjust material roughness and ambient sound; rain particles near vehicle, not across the entire map. Use capped particle counts and profile on actual devices.

### 6.5 Terrain and ocean detail

Generate heightfield tiles with shared edge samples, seeded hills and road grading. Blend biome terrain textures with slope/height masks, avoid repeated checkerboard tiling, and use macro variation at long distance. Include rock cut slopes and embankments where appropriate. Terrain3D or another open-source add-on MAY be evaluated if Android AND web export, license, build support and maintenance are verified; don't make a native extension a required dependency before that spike succeeds. Baseline can use engine-native heightfield/mesh tiles.

Ocean is a bounded surface around coastal tiles and a distant horizon representation, not a simulated global fluid. Use a stable world-space wave phase and sky color response; shoreline foam is optional and should not look like a solid white border. No expensive underwater scene or swimming.

---

## 7. World and streaming architecture

### 7.1 System decomposition

```mermaid
flowchart TD
    GM[GameSession / save state] --> WG[WorldDirector]
    WG --> RG[RouteGraph and region recipes]
    RG --> CG[Deterministic ChunkPlanner]
    CG --> TG[Terrain and road mesh builders]
    CG --> AP[Asset placement planner]
    TG --> SM[StreamingManager]
    AP --> SM
    AL[Approved AssetRegistry] --> AP
    SM --> RP[Rendered and collision-ready world]
    GM --> VC[VehicleController]
    RG --> TR[TrafficDirector]
    VC --> TR
    VC --> SM
    WD[Weather and lighting] --> RP
    WD --> AU[AudioDirector]
    VC --> AU
    GM --> UI[HUD and settings]
    RP --> QA[Telemetry and benchmarks]
    VC --> QA
```

| Module | Owns | Interface concept |
|---|---|---|
| `GameSession` | Mode, seed, save, lifecycle | start/continue/pause/save |
| `RouteGraph` | Stable region/road/node IDs, lane topology | query_nearest_lane, get_neighbors, extend_region |
| `RegionRecipe` | Biome palette, asset categories, density and rules | validated `.tres` or JSON data |
| `ChunkPlanner` | Deterministic CPU-only tile descriptor | plan(seed, tile_id, generation_version) |
| `StreamingManager` | Lifecycle, prefetch, priorities, pooling | request/release/commit_chunk |
| `RoadBuilder` | Shared spline mesh, lane markings and collision | build(segment_descriptor) |
| `TerrainBuilder` | Height samples, masks and edge continuity | sample_height / build_tile |
| `AssetRegistry` | Approved asset IDs, material/LOD mappings | resolve(id, profile) |
| `VehicleController` | Input, forces, wheel state | set_input, get_state |
| `TrafficDirector` | Lane following, spawn/despawn, behavior | update_nearby, on_origin_shift |
| `AtmosphereDirector` | Clock, sky, lights and weather | set_time, transition_weather |
| `Telemetry` | Metrics and scenario logs | frame_sample, mark_event, export_report |

Systems communicate through typed interfaces and signals; no uncontrolled global singleton accessing everything. Separate deterministic data planning from scene creation. Unit tests can run headless for route graphs, seeds, placement, save migrations and chunk state transitions.

### 7.2 Endless-world policy and deterministic generation

Use stable logical world coordinates and integer tile/region IDs. A seeded hash derives per-region/per-chunk random streams; do not depend on a single global RNG whose results change with load order. Save `world_seed`, `generator_version`, logical road ID, distance along lane, vehicle state and any explicit changes. The generation version is pinned for existing saves; migration policy must be documented if rules change.

The authored 36 km backbone is a set of region templates with unique landmarks. Past the gateway, a regional planner chooses next region based on topology, biome transition constraints and diversity history. The generator must not simply cycle A-B-C-A. Use meaningful variants: different road shapes, elevation, town layouts, tree groupings, shoreline orientation, landmarks and material palettes. Track recent recipe usage and avoid repeating exact landmark layouts. New regions must meet road connectivity and biome-transition constraints. Finite approved asset library means repeated individual assets are unavoidable; the objective is no forced route recycling and varied compositions, not a claim of infinitely unique artwork.

### 7.3 Chunk lifecycle

Initial test tile size 256 m (compare 128 and 512 m with benchmarks). Keep reachable collision ready before the vehicle approaches. Prefetch farther in travel direction and branching junctions. Starting active road corridor ~500–800 m ahead and ~250–400 m behind, adjusted by speed, visibility, terrain and memory. At 120 km/h the player travels about 33 m/s, so 500 m is roughly 15 seconds of travel time; use measured generation latency plus safety margin, not distance alone.

```mermaid
stateDiagram-v2
    [*] --> Unloaded
    Unloaded --> Planned: request
    Planned --> Preparing: CPU descriptor and resources
    Preparing --> Ready: dependencies validated
    Ready --> Active: main-thread scene commit
    Active --> Retiring: outside safe window
    Retiring --> Unloaded: release or pool
    Preparing --> Planned: recoverable retry
```

- On native platforms, use worker threads only for thread-safe CPU data preparation and supported resource loading. Instantiate/modify active scene and physics objects on the correct thread. On single-threaded web, time-slice preparation and commit work over frames.
- Bound queue size, mesh uploads and instance creation per frame. Priority: road collision ahead > visible terrain > nearby assets > far detail. Never sacrifice ready collision to add cosmetic scenery.
- Use stable shared edges, consistent road tangents and deterministic overlap rules to prevent cracks, duplicated props and intersections at tile boundaries. Unloading one tile must not remove shared road geometry still needed by a neighbor.
- Use pooling for traffic and reusable props; release scene resources and maintain measured cache caps. If prefetch falls behind, fail safely (temporary speed limitation or clearly marked pause), log a blocking defect, and fix throughput; no secret teleport or road holes.
- Recenter local scene coordinates at an initial 1–2 km threshold (tune); preserve logical world coordinates in double/integers as appropriate. Shift vehicle, traffic, active tiles, cameras and physics consistently at a safe physics boundary. Update shader world-phase inputs and interpolation so recentering is invisible. Test 100+ km travel and backtracking before claiming long-distance stability.

### 7.4 World validation

For a fixed seed, compare tile hashes produced in forward, reverse and randomized load order. Validate connected road endpoints, shared heights, no road/water intersections except intentional crossings, no props in lanes, and reachable next regions. Run seeded automated journeys and check logical distance increases without forced resets, saves reproduce route position, and memory stabilizes once streaming reaches steady state. Keep sample seeds and regression cases in `tests/fixtures/`.

---

## 8. Audio, interface and persistence

### 8.1 Audio design

Acquire actual licensed audio clips. Create separate buses for engine, tires, wind, ambience, UI and optional music. Blend engine idle/low/high RPM loops with crossfades and modest pitch adjustment; use speed and throttle to control engine/wind/tire intensity. Avoid repetitive short loops, harsh transitions and loud UI. Forest birds, rural wind, coastal waves and urban traffic ambience fade by region and time. No copyrighted radio stations or unlicensed music. Provide independent volume sliders and global mute. Pause/resume audio with app lifecycle; browser audio must start after a user gesture.

### 8.2 Interface map

```mermaid
flowchart TD
    A[Main menu] --> B[Continue / New drive]
    A --> C[Settings]
    A --> D[Credits]
    B --> E[Driving HUD]
    E --> F[Pause]
    F --> E
    F --> C
    F --> G[Save and return to menu]
    G --> A
    C --> H[Controls / Graphics / Audio / Accessibility]
```

HUD: discreet speed display, pause, steering and pedals, optional gear and route distance. No giant scoreboard, promotional banner, intrusive minimap or persistent debug overlay in release. Debug/benchmark builds may show FPS, frame-time graph, chunk queue, active assets and position. Keep landscape touch hit areas at least ~48 dp equivalent, scale by safe areas and aspect ratio, use readable contrast, don't place controls over the car/road center. Support phones with wide screens and cutouts. UI elements must remain tappable under multi-touch and lower rendering resolutions.

### 8.3 Persistence and privacy

Use a versioned save under Godot `user://`; atomic temp write/rename where supported, last-known-good backup, validated values, safe recovery if corrupted. Store seed, region and road IDs, position, heading, time of day, car/settings. Preserve a logical road position and safe restart transform to avoid resuming inside a wall. For browser, persistence depends on browser storage; warn that clearing site data may erase progress. Native game requires no location, contacts, microphone, login or internet permission unless a separately approved feature genuinely needs it. Telemetry is local test output, not personal analytics. Avoid collecting device identifiers; use device class/build ID for benchmarks.

---

## 9. Engine, cloud tools and free-cost policy

### 9.1 Toolchain and reproducibility

| Tool | Responsibility | Remote execution plan |
|---|---|---|
| Godot 4 stable | Runtime, scene import, shaders, physics and export | Linux binary + matching export templates, version/hash pinned |
| GDScript | Game code | Checked through editor import and script/unit tests |
| Blender stable/LTS | Model processing and asset previews | Background CLI, version pinned; no local GUI required |
| Python 3 | AssetHub, build orchestration, validation | Isolated dependency environment, lock file |
| ImageMagick/Pillow | Texture processing and contact sheets | CLI; preserve color spaces and normals |
| FFmpeg | Audio loops and benchmark video assembly | CLI; actual captured frames/audio only |
| JDK + Android SDK | Native APK/AAB export | Match Godot's pinned Android export instructions; use JDK 17 if recommended for that version |
| Git/GitHub | History, PRs, issues and source | User-authorized repo connection, least privilege |
| GitHub Actions | Reproducible cloud build/test jobs | Standard Linux runners, no paid/larger runners |
| GitHub Pages | Browser preview | Free public project site; single-threaded WebGL 2 export |
| Mesa/Xvfb or browser capture | Optional visual smoke tests | Try software rendering; prove it works, don't assume GPU availability |
| Firebase Test Lab | Optional remote Android smoke tests | Spark/no-cost quota only; confirm setup and supported test execution |
| Codex | Engineering tasks | Account-supported cloud environment; verify access and commands |
| Dot | Optional ongoing coordination | Account-supported permissions and task delegation; manual fallback |

No additional paid API, asset subscription, cloud GPU, billed runner or paid marketplace plugin. Codex/Dot included usage is finite and can change. Existing subscription is not the same as universally free access; if allowance is exhausted, stop rather than purchase. Do not add credit card or enable paid billing without explicit approval.

### 9.2 Tool access from Codex

The repository owns setup scripts rather than relying on a transient agent environment. The first spike must verify `godot --version`, `blender --version`, `python --version`, Java/SDK commands, Git, FFmpeg and minimal renderer availability. Pin downloads and verify published checksums/signatures where available. Store tool versions in `tools/toolchain.lock.json`, with source, version, platform and digest. Use a cached setup only if cache keys include this lock file. Avoid executing untrusted install scripts copied from random websites.

Where Codex exposes setup/environment settings, configure network only for approved dependency and asset hosts; setup networking and agent networking may differ. For blocked internet or unavailable tool binaries, delegate the same reproducible script to GitHub Actions with user-authorized permissions. Codex then reads resulting logs/artifacts where accessible. If neither environment can run a required command, report the precise blocker. Do not claim unrestricted shell/GPU/browser access. The project does not require a permanently running server or Codespaces subscription.

### 9.3 Cost and hosting controls

- Standard GitHub-hosted runners are currently free for public repositories. Private repositories use included quotas; choose visibility only with owner consent. Public source, assets, PRs and preview may be visible to everyone. No private or restricted data in public repository. Keep paid spend disabled or set hard-stop budgets where supported.
- GitHub Pages has a 1 GB published-site limit; keep preview far smaller. Publish only approved optimized game export and reports, not raw assets or secrets. A free public preview is not a commercial hosting backend.
- Cap CI job time, use concurrency cancellation, path-based triggers, cache dependency/tool downloads and set short artifact retention. Storage and other products have separate limits even when standard compute is free. Do not assume unlimited Git LFS, Actions artifact storage or bandwidth.
- Remote Android device tests may have no-cost quotas; check current Spark limits and whether browser-only workflow can submit tests. A game-driven instrumentation or benchmark harness is preferable to random Robo taps. Never upgrade to Blaze to unblock without approval.
- Browser gameplay necessarily transfers data to the phone (and may cache it), but no manual files, APK installs or local dev tools are required for development. Native APK is the deliverable; installation by the user is optional and outside the phone-only no-install development requirement.

---

## 10. Repository, CI and development operations

### 10.1 Proposed repository structure

```text
HorizonDrive/
  README.md
  AGENTS.md
  CHANGELOG.md
  THIRD_PARTY_NOTICES.md
  docs/
    MASTER_PLAN.md                 # this file
    ART_DIRECTION.md
    ARCHITECTURE.md
    DECISIONS/                     # architecture decision records
    MILESTONES.md
    RUNBOOK.md
  references/                      # owner-approved reference links/images only with rights
  game/
    project.godot
    export_presets.cfg             # no credentials
    scenes/{menu,driving,benchmarks}/
    scripts/{core,vehicle,world,traffic,ui,audio,telemetry}/
    shaders/{road,terrain,grass,foliage,sky,water,vehicle}/
    materials/
    assets/{vehicles,vegetation,buildings,props,textures,skies,audio,ui}/
    data/{regions,roads,quality,vehicles}/
  assets/
    manifests/{candidates.json,approved.json,licenses.json}
    approvals/
  tools/
    toolchain.lock.json
    bootstrap.sh
    assethub/
    blender/
    build/
    qa/
  tests/{unit,integration,fixtures}/
  benchmarks/{scenarios,baselines}/
  reports/                         # concise reports; large output in artifacts
  .github/
    workflows/{validate,assets,web-preview,android,benchmark,release}.yml
    ISSUE_TEMPLATE/
    pull_request_template.md
  .gitignore                       # imports, caches, raw downloads, secrets, build output
```

Asset source manifests and selected optimized assets are committed only when redistribution is permitted. Keep raw downloads out of Git, use reproducible pinned fetches and short-lived caches. GitHub file/storage limits must be checked before adding large binaries. No Git LFS dependency unless free quota and downstream availability are verified. Include approved assets needed to make a release reproducible if size/license allow; otherwise fail clearly when pinned upstream files are no longer retrievable.

### 10.2 CI workflow map

```mermaid
flowchart TD
    A[Codex branch / PR] --> B[Validate docs, scripts, manifests]
    B --> C[Fetch approved dependencies and assets]
    C --> D[Import Godot project headless]
    D --> E[Unit and deterministic world tests]
    E --> F[Web export and browser smoke test if available]
    E --> G[Android export and package checks]
    F --> H[Report and actual screenshots if available]
    G --> H
    H --> I{Required checks and owner approval}
    I -->|Reject| A
    I -->|Approve| J[Merge into main]
    J --> K[Deploy approved preview]
    J --> L[Retain versioned APK artifact]
    L --> M[Remote device tests / release approval]
```

| Workflow | Trigger | Must produce |
|---|---|---|
| `validate` | PR, relevant paths | Manifest/schema checks, lint, headless import, unit tests; fail on errors |
| `assets` | Explicit dispatch or manifest change | License validation, source hashes, processed asset report, previews if possible |
| `web-preview` | Approved main merge or dispatch | Web export; deploy only trusted main to Pages; browser smoke test |
| `android` | Relevant PR/main, dispatch | Debug APK, package/ABI/size verification, logs, SHA-256 |
| `benchmark` | Dispatch/major visual or world changes | Fixed-seed scenario logs, metrics, screenshot evidence if renderer available |
| `release` | Owner-approved version tag | Signed artifact if signing configured, checksums, release notes, notices |

Headless Godot is suitable for imports/logic/exports, but not proof of rendered imagery. For actual captures, attempt a supported graphical session with Mesa/Xvfb or browser WebGL; check that rendered pixels are genuine, log renderer name and driver. If software rendering fails or is too slow, use phone browser screenshots and/or authorized remote device testing. Never fabricate gameplay images, FPS or benchmark data.

### 10.3 Security and supply chain

Use read-only GitHub token by default; separate narrowly scoped deploy permissions for Pages/release workflows. Pin third-party Actions to verified commit SHAs, avoid secrets in untrusted PR workflows, disable arbitrary script evaluation from asset metadata, never use `pull_request_target` to execute untrusted PR code with secrets. Store signing keys only in owner-approved repository secrets, not in commits, artifacts, prompts or logs. Review licenses and dependencies, run a lightweight secret scan, and restrict network providers. No automated public publishing or paid resource enabling without explicit approval. Protect `main` with review/check requirements where plan permits; otherwise use documented manual merge review.

### 10.4 Git and change management

Use small PRs named by task ID (e.g., `HD-021-grass-material`), one bounded objective per task. Each PR has design rationale, touched files, tests, screenshots/recordings or reason missing, performance impact, asset/license changes and known defects. Keep working build tags and rollback instructions. Never overwrite an approved visual baseline without owner approval. Avoid broad refactors during art changes. Decisions affecting engine, renderer, license, budget, world topology or saved game compatibility require an architecture decision record.

---

## 11. Android optimization and QA

### 11.1 Performance budgets (proposed starting limits)

| Metric | Target or initial guardrail | How to verify |
|---|---|---|
| Baseline | 30 FPS, sustained; ~33.3 ms frame budget | Actual native-device benchmark; report median, p95, 1% low/frame pacing |
| Optional mode | 60 FPS, ~16.7 ms budget only on capable devices | Actual native-device results |
| Frame pacing | p95 frame time <= ~40 ms for baseline; investigate spikes >100 ms | Frame-time histogram across route |
| Render resolution | Start 0.7–1.0 scale, adapt only after profiling | Compare visual quality and GPU/frame cost |
| Visible triangles | Initial ~150k–350k, revise by device/profile | Engine counters, scene breakdown |
| Draw calls | Initial ~150–300 where practical, not a universal GPU limit | Renderer/engine counters |
| Texture memory | Initial ~128–256 MiB estimated resident textures | Imported texture inventory / GPU metrics where available |
| Total app memory | Initial <500 MiB target on baseline device; measure PSS/RSS appropriately | Android tools; distinguish metrics |
| APK size | Target <=200 MB initially, prefer smaller | Actual packaged byte size |
| Web first load | Target <=50 MB compressed transfer if feasible; show loading status | Network trace; optimize initial benchmark separately |
| Streaming | No visible road holes, collision gaps or severe streaming stalls | Fixed 100+ km seeded drive; time-series metrics |
| Stability | 60-minute sustained native test target; shorter cloud tests plus repeated sessions if limited | Crash/ANR logs, memory and thermal evidence |

Budgets are provisional and must not be used to claim device compatibility until measured. Software-rendered cloud FPS and web FPS are not Android-native performance. Do not claim thermal stability or battery results from an emulator. Choose at least one representative mid-range ARM64 device and one lower-capability compatibility device for native testing when available. The owner's exact phone remains unverified unless they eventually choose to install/test the APK.

### 11.2 Quality presets

| Feature | Low | Balanced (default target) | High (optional) |
|---|---|---|---|
| Render scale | ~0.65–0.8 | ~0.8–1.0 | 1.0 |
| Grass | Reduced density/short range | Medium density, near wind | Higher density/range if measured |
| Trees | Earlier LOD/impostor | Balanced LOD | Farther high-detail LOD |
| Shadows | Short distance, low resolution | Moderate sun shadows | Longer distance if stable |
| Reflections | Basic environment | PBR environment, supported probes | Additional supported effects |
| Traffic | Few | Moderate | More only if CPU permits |
| Frame cap | 30 | 30 | 30 or optional 60 |

Expose these as data-driven presets. Don't lower resolution silently forever or repeatedly oscillate settings; if dynamic resolution is introduced, use hysteresis and a minimum quality floor. Profile bottlenecks first: CPU (physics/streaming), GPU (fill-rate/shadow/texture sampling), memory (assets/cache), I/O (decompression). Change one factor at a time and compare evidence.

### 11.3 Automated tests and scenario catalog

| Test ID | Scenario | Pass condition |
|---|---|---|
| QA-01 | Clean clone + setup | Pinned tools resolve; repeatable import/build from documented steps |
| QA-02 | Asset manifest | Every production asset has approved status, hash and license; no missing texture |
| QA-03 | Shader matrix | Each declared renderer compiles/renders supported materials; no shader errors |
| QA-04 | Camera shots B01 | Actual screenshots at fixed points; owner visual rubric approval |
| QA-05 | Input | Accelerate, steer and brake simultaneously; release on focus loss; no stuck inputs |
| QA-06 | Vehicle | Stop, reverse, climb, turn, off-road reset; no unstable physics or clipping |
| QA-07 | Road seam | Cross every tile/junction at varied speeds; no mesh/collision gaps |
| QA-08 | Seed determinism | Same descriptors/hashes independent of generation order |
| QA-09 | Backtracking | Return to prior landmarks and compare saved identifiers/placement |
| QA-10 | Long drive | No forced loop/reset; no missing region; bounded queues/cache and memory |
| QA-11 | Traffic | No spawn overlap, deadlock lasting beyond recovery threshold or road blockage |
| QA-12 | Lifecycle | Pause/resume, screen changes, browser focus, native back, save/restore |
| QA-13 | Offline native | Launch and drive without network; no remote asset fetch in runtime |
| QA-14 | Device performance | Record native device model/class, renderer, resolution, scene, frame times and memory |
| QA-15 | Release package | Valid package ID/ABI/signature as applicable; notices, version, checksum |
| QA-16 | Security/cost | No secrets, unauthorized network, paid service or unclear license |

Use deterministic autopilot only as a benchmark/test tool, not compulsory player gameplay. Record scenario ID, commit SHA, seed, route, time/weather, quality preset, renderer, platform, device type, duration and test outcome. Distinguish `PASS`, `FAIL`, `BLOCKED`, `NOT RUN` and `ESTIMATED`. Never treat blocked visual tests as passed.

### 11.4 Definition of done

A feature is done only when the code and assets are reproducible, tests pass, performance impact is measured where possible, license obligations are met, documented limitations are visible and appropriate owner review is complete. Release blockers: crash, broken road, missing primary assets, incorrect touch behavior, non-reproducible build, unauthorized license, forced map loop or severe performance defect. Cosmetic P1 items may be deferred explicitly. Record every known issue with severity and workaround.

---

## 12. Milestones and detailed backlog

No fixed delivery date: tasks are constrained by cloud/AI allowances and review. Gates are sequential; parallelize only independent work that does not compromise the accepted baseline.

| Milestone | Work packages (in dependency order) | Required evidence / exit gate |
|---|---|---|
| M0 — Project baseline | HD-001 approve requirements/map; HD-002 repo + AGENTS; HD-003 license/visibility decisions | Master plan committed, issue backlog, explicit approvals |
| M1 — Cloud bootstrap | HD-010 lock tools; HD-011 minimal Godot project; HD-012 Web export; HD-013 Pages preview; HD-014 Android debug export; HD-015 capture spike | Working preview link, APK artifact, actual command/test logs; unresolved capture limitations documented |
| M2 — AssetHub | HD-020 Poly Haven adapter; HD-021 ambientCG adapter; HD-022 manifest/license validation; HD-023 safe download/cache; HD-024 Blender processing; HD-025 candidate car/tree/grass/road/HDRI acquisition; HD-026 credits | Real approved B01 assets, hash/size/LOD report, previews where possible, no placeholder substitution |
| M3 — Render lab | HD-030 road PBR; HD-031 layered terrain; HD-032 grass/foliage shader; HD-033 sky/light; HD-034 vehicle material; HD-035 scene B01 and capture | Actual visual evidence, shader tests, art score and owner approval before expansion |
| M4 — Vertical slice | HD-040 500 m route/collision; HD-041 vehicle physics; HD-042 chase camera; HD-043 touch controls; HD-044 audio basics; HD-045 profiling | Driveable B01 via browser + native debug build, controls and camera approved |
| M5 — Streaming core | HD-050 route graph; HD-051 deterministic tiles; HD-052 shared edges; HD-053 resource scheduling/pooling; HD-054 origin shift; HD-055 save/restore; HD-056 10 km test | Reproducible backtracking, no seam/collision failure, measured streaming behavior |
| M6 — World production | HD-060 rural expansion; HD-061 forest; HD-062 ridge; HD-063 urban modular façades; HD-064 coast/ocean; HD-065 transitions; HD-066 36 km backbone | Each region visual gate, route connectivity, no forced loop and generated continuation |
| M7 — Atmosphere & traffic | HD-070 traffic pool/lane following; HD-071 signals; HD-072 day/night; HD-073 ambient audio; HD-074 settings; HD-075 optional weather if budget | Traffic/lighting/lifecycle tests, relaxed driving experience, no regressions |
| M8 — Optimization | HD-080 device matrix; HD-081 LOD/overdraw; HD-082 streaming spikes; HD-083 memory/size; HD-084 endurance; HD-085 accessibility | Measured native performance where available, known device limitations, release-blocker triage |
| M9 — Release candidate | HD-090 versioning/signing; HD-091 credits/offline/save; HD-092 regression suite; HD-093 release notes/artifacts; HD-094 owner approval | Tested APK, reproducible build, verified notices, published preview, explicit release limitations |
| M10 — Maintenance | HD-100 feedback backlog; HD-101 bugfixes; HD-102 region/vehicle additions after approval | Small reviewed patches, stable save migration and regression checks |

### 12.1 First three sprints (task-oriented, not time estimates)

**Sprint A — Infrastructure proof:** minimal scene deliberately marked as a technical smoke test; no art quality claims. Set up tool lock, CI, browser preview and Android debug artifact. Verify that the owner can open a URL from their phone. Resolve network/Pages/permissions blockers before art work.

**Sprint B — Asset and rendering proof:** fetch a small set of genuinely reusable assets, validate licenses, process the model/texture pipeline, build B01 with real grass/trees/car, implement functional shaders and camera captures. Review visual evidence; reject toy-like or placeholder artwork. Do not optimize away quality until a baseline exists; profile concurrently.

**Sprint C — Playable vertical slice:** implement touch input, suspension, collision, camera, 500 m road and basic sound. Compare frames and performance, approve the quality preset, build native APK. Only then proceed to procedural world expansion and additional biomes.

### 12.2 Task template

```markdown
# HD-XXX — Task name
- Milestone / priority / dependencies:
- User-visible outcome:
- Technical scope and files:
- Approved assets and source/license IDs:
- Renderer/platform requirements:
- Acceptance tests and exact commands:
- Visual evidence required:
- Performance and storage budgets:
- Explicitly out of scope:
- Approval needed / blockers:
- Result: PASS / FAIL / BLOCKED / NOT RUN
```

---

## 13. Dot and Codex operating protocol

### 13.1 Responsibilities

| Role | Responsibilities | Limits |
|---|---|---|
| Owner (phone only) | Approve public visibility, visual quality, new spending (default no), milestones and release | No coding or local downloads required for planned workflow |
| Dot, if supported | Maintain roadmap, research assets, coordinate bounded tasks, monitor PR/build results, report blockers | Availability, integrations, permissions and quota must be checked; no assumption of autonomous native tool access |
| Codex | Implement engineering tasks, run available tools, create PRs, write tests and reports | Isolated environment; may lack internet, GPU or other tools; do not fake completion |
| GitHub Actions | Execute reproducible trusted scripts, process assets, export and test | Standard free runners and storage/quota policy |
| Reviewer | Compare actual evidence to rubric, check licenses and regression | Owner remains final artistic authority |

Dot is optional, not an engine or a dependency. If Dot cannot create or monitor Codex cloud tasks in the available account/environment, the owner can submit the same task instructions manually in Codex. Do not grant unnecessary local-computer permissions, broad app access or credentials to overcome that limitation. Confirm current product capabilities in OpenAI help documentation.

### 13.2 Root `AGENTS.md` starter policy

```markdown
# Horizon Drive — Agent operating instructions
Read docs/MASTER_PLAN.md before starting a task. The current approved milestone is the only authorized scope.
Use real licensed existing assets; never replace missing visual assets with crude primitives in production scenes.
Keep the game moderately realistic, relaxing, Android-first and continuous-road. No forced loops, on-foot systems or feature creep.
Use pinned tools, approved network hosts, free infrastructure and the repository's reproducible scripts.
Do not enable billing, buy assets, expose secrets, change repo visibility, bypass provider rules or publish a release without owner approval.
Use small branches/PRs; preserve approved visual baselines. Run required tests and report actual results and exact commands.
Headless success is not visual evidence. Never fabricate screenshots, benchmark numbers, asset availability or native-device test results.
Report BLOCKED or NOT RUN when tools, network, assets or devices are unavailable. Do not silently reduce requirements.
Update milestone/task status and known issues after each PR. Do not begin the next milestone before approval.
```

### 13.3 Coordination loop

```mermaid
flowchart TD
    A[Owner approves milestone] --> B[Dot or owner selects bounded task]
    B --> C[Codex implements in branch]
    C --> D[CI runs and records evidence]
    D --> E{Technical checks pass?}
    E -->|No| C
    E -->|Yes| F[Review actual visual and license evidence]
    F --> G{Approved?}
    G -->|No| B
    G -->|Yes| H[Merge / publish approved preview]
    H --> I[Update roadmap and next task]
```

Report format per task: objective, commit/PR link, actual completed work, commands/test status, asset IDs/license changes, preview link or capture blocker, measured metrics with platform, risks, remaining work, owner decision required. The coordinator should not create multiple conflicting tasks against the same files or trigger unlimited rebuild loops. Use bounded retries and stop when a dependency or quota is exhausted. Never invent progress percentages.

### 13.4 Visual-review workflow from phone

Owner opens the latest approved preview URL, checks the reference composition, steering and graphics, and returns three kinds of feedback: (1) unacceptable visual defect with screenshot/location if possible; (2) desired art change; (3) performance or control issue. Reviewer assigns task ID and severity, records build SHA, reproduces with fixed scenario, and compares before/after images. Keep screenshots linked to the actual build. Only owner approves material changes to art direction. Browser visual review is valid for that renderer, not a promise about native renderer parity.

---

## 14. Release, risks and decisions

### 14.1 Packaging and release

Choose an owner-approved package ID, app name, icon and versioning (`0.1.x` during development, `1.0.0` only after P0 gates). Build ARM64 as the initial native target, expand ABIs only if needed. Use debug APK during iteration. For release, configure owner-controlled signing key and secure backups; do not generate a throwaway signing identity without explaining upgrade consequences. AAB only if later distribution requires it. Publish approved APK and checksum as a GitHub release or artifact if permitted; the browser preview remains separate. No Play Store registration assumed: distribution through a store may require fees, verification and policies, so it is outside the strict zero-extra-cost baseline.

Release notes must list platform compatibility tested, known issues, graphics presets, offline behavior, save compatibility, third-party notices, checksums and exact build commit. A clean build must not fetch runtime assets from external providers; package approved assets into native release. Verify game can run offline. No claim of universal Android compatibility.

### 14.2 Risk register

| Risk | Impact | Prevention / fallback |
|---|---|---|
| Free cloud GPU unavailable | Cannot capture or profile native visual output | Browser preview on owner phone; software capture spike; remote device test if allowed; report missing evidence |
| Browser and native renderers differ | Visual/performance mismatch | Compatibility baseline, renderer-specific tests, separate optional native profile |
| Critical free car/building assets unavailable | Blocks polished scene | Search licensed alternatives, remote acquisition with approved access, no crude substitutions |
| Asset license forbids redistribution | Public repo/release risk | CC0/CC BY first, individual evidence, reject incompatible assets |
| Large meshes/textures exhaust mobile GPU | Stutter, heat, crashes | Per-asset budgets, LOD, texture compression, reduce overdraw, profile first |
| Procedural regions become repetitive | Fails core experience | Authored road backbone, deterministic recipes, landmark variety, diversity tests |
| World chunk seams/origin shift | Visual gaps or physics instability | Shared edge samples, stable IDs, automated long-drive/backtrack tests |
| AI creates large unreviewable changes | Regression and visual inconsistency | Bounded tasks, small PRs, documented gates, rollback tags |
| Free quota or network access exhausted | Tasks stop | Stop and report; cache, batch jobs, narrow scope; never buy capacity automatically |
| Public repo visibility surprises owner | Source/asset disclosure | Explicit consent; private quota-limited alternative with different hosting plan |
| User never installs APK | Exact device performance unknown | Remote physical-device evidence if available; label owner-device verification untested |
| Upstream asset/tool removed | Build reproducibility breaks | Pinned hashes, permitted optimized assets, cached copies, replacement review |
| Product features/terms change | Dot/Codex/CI access differs | Check official docs and account UI at setup; manual coordination fallback |

### 14.3 Decisions requiring owner confirmation

| Decision | Proposed default | When needed |
|---|---|---|
| Repository visibility | Public for free standard builds and Pages, only if owner consents | M0 |
| Working name / fictional region | Horizon Drive; Westhaven → Eastport | M0 |
| Traffic side | Right-hand, consistent throughout | Before road markings/traffic |
| Baseline renderer | Godot Compatibility; evaluate Mobile later | M1 |
| Art benchmark | User screenshot's countryside realism; 500 m Greenvale B01 | M2–M3 |
| Starter route length | ~36 km then procedural continuation | M5–M6 |
| Native device testing | Remote only unless owner changes no-install preference | M1/M8 |
| Distribution | Free GitHub artifact/preview; no store launch by default | M9 |

All other low-risk implementation decisions can be made by Codex within approved specs and documented. Any change to budget, source visibility, major scope, licensing or visual identity requires explicit owner approval.

---

## 15. First actions and bootstrap task

### 15.1 Owner checklist (phone browser / ChatGPT only)

- [ ] Review this plan; approve or revise proposed repository visibility and working name.
- [ ] Create an initialized repository at https://github.com/new (README is enough). Do not expose private material. Public is a proposed choice, not automatic consent.
- [ ] Open https://chatgpt.com/codex; authorize the specific repository and create/select the supported cloud environment.
- [ ] Put this file in `docs/MASTER_PLAN.md`. The owner can copy its text using the browser's GitHub editor, or provide it to Codex and ask it to commit the exact file if the interface supports attachments. No local software installation is necessary. Verify the committed contents and path.
- [ ] Submit the bootstrap prompt below. Review network/permission requests carefully; do not enable billing.
- [ ] Review the first PR and CI logs; configure GitHub Pages to use GitHub Actions if needed after the workflow is present. Open the resulting preview URL on the phone.
- [ ] Optionally instruct Dot to coordinate the roadmap using the project and authorized connectors; verify its ability to see the environment/tasks before depending on it.
- [ ] Approve M1 only after actual builds exist; then request M2 AssetHub, not the full game.

### 15.2 First Codex prompt (copy into the selected repository task)

```text
Act as Horizon Drive's technical director and build engineer. Read docs/MASTER_PLAN.md in full. Treat it as the approved project specification, but flag any decisions still marked proposed. Implement ONLY M0/M1 infrastructure and the smallest technical smoke-test scene necessary to verify the pipeline. Do not build the full game or claim that a primitive smoke-test scene meets the art direction.

Create AGENTS.md, the proposed repository skeleton, task backlog, toolchain lock and reproducible setup scripts. Select a stable Godot 4 release, matching export templates, compatible Blender CLI, Python, Java/Android SDK and supporting utilities; pin versions and validate downloads. Run actual version checks and record their outputs. Create a minimal Godot Compatibility project, single-threaded WebGL 2 export, GitHub Actions validation and Pages deployment workflow, and a native Android debug APK export workflow. Use standard free runners and no paid service. Test a clean import, minimal logic test, export and package metadata. Attempt a real browser or software-renderer capture only if supported; report limitations rather than generating fake screenshots. Add secure dependency/action pinning, least-privilege workflow permissions, timeouts and short artifact retention.

Document exact phone-only setup steps, prerequisites, network allowlist needs, and how to access preview/build results. If Codex cannot install a dependency or access a provider, use an approved CI workflow or report the blocker. Do not buy anything, change repo visibility, push secrets or publish a release. Use a reviewable branch/PR. Provide actual commands, outputs, links to available artifacts, tests passed/failed/not run, cost risks and next actions. STOP at the M1 gate; wait for owner approval before implementing M2 AssetHub or any production artwork.
```

### 15.3 Optional Dot instruction

```text
Coordinate Horizon Drive according to docs/MASTER_PLAN.md. Maintain the milestone backlog, review actual evidence, delegate only bounded approved tasks to Codex when your account and permissions support it, and track blockers. Use GitHub as the durable source of truth. Never authorize paid resources, publish a release, accept unknown asset licenses, or mark visual quality approved without real gameplay evidence and my approval. Keep the project phone-only, cloud-based and within included allowances. If your tools cannot perform an action, tell me the exact manual step or blocker. Begin by checking M0/M1 infrastructure and do not advance until I approve the gate.
```

---

## 16. Official references

Reference documentation consulted 2026-12-03 for the proposed toolchain and constraints. Recheck exact pinned version, account permissions, terms and free quotas at implementation time.

- Godot: [stable documentation](https://docs.godotengine.org/en/stable/), [renderer comparison](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html), [feature list](https://docs.godotengine.org/en/stable/about/list_of_features.html), [command line](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html), [web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), [Android export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html), [3D optimization](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html), [MultiMesh](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html), [visibility ranges](https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html).
- Blender: [command-line documentation](https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html).
- Poly Haven: [API](https://polyhaven.com/our-api), [asset license](https://polyhaven.com/license), [API terms and credit requirements](https://github.com/Poly-Haven/Public-API/blob/master/ToS.md).
- ambientCG: [license](https://docs.ambientcg.com/license/), [API v3](https://docs.ambientcg.com/api/v3/).
- Kenney: [support and licensing](https://kenney.nl/support).
- GitHub: [Actions billing and usage](https://docs.github.com/en/actions/concepts/billing-and-usage), [included product usage](https://docs.github.com/en/billing/reference/product-usage-included), [Pages limits](https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits).
- Firebase: [Test Lab usage levels and pricing](https://firebase.google.com/docs/test-lab/usage-quotas-pricing).
- OpenAI: [Using Codex Cloud](https://help.openai.com/en/articles/20001545-using-codex-cloud), [Codex plan access](https://help.openai.com/en/articles/11369540-using-codex-with-your-chatgpt-plan), [cloud environment setup](https://learn.chatgpt.com/docs/environments/cloud-environment) (legacy interface; verify current equivalent), [agent internet access](https://learn.chatgpt.com/docs/cloud/internet-access) (legacy interface; verify current equivalent), [getting started with your dot](https://help.openai.com/en/articles/20001530-getting-started-with-your-dot).

---

**End of specification — HD-MASTER-001, revision 1.0.**  
**Next authorized step:** M0/M1 infrastructure proof after owner review. No game, repository, assets or builds have been created by this planning document itself.
