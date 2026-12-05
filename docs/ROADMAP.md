# Horizon Drive roadmap

**Source hierarchy:** [HD-MASTER-001 rev. 1.0](MASTER_PLAN.md) defines product scope, architecture, gameplay, release gates and milestones. The owner-supplied *Relaxing Drive — Professional Visual Overhaul* refines the art and rendering evidence for M3–M4; it is not a replacement design. This roadmap reconciles the two without rewriting the Master Plan. When a new brief overlaps an existing milestone, use the existing HD task ID and its acceptance gate.

Start here for sequencing. Use the [implementation checklist](IMPLEMENTATION_CHECKLIST.md) for current tasks, [decision log](DECISION_LOG.md) for interpretations and standing decisions, and [development progress](DEVELOPMENT_PROGRESS.md) for dated evidence. Use the [asset manifest](../assets/manifests/approved.json) and [notices](../THIRD_PARTY_NOTICES.md) as the only license records. [ART_DIRECTION.md](ART_DIRECTION.md) is subordinate to this roadmap and can contain implementation-specific detail.

## Scope and order

| Master milestone | State / next dependency | Outcome |
|---|---|---|
| M0 repository, M1 bootstrap | Working baseline; retain current engine/export lock | Public source and standard CI, signed ARM64 debug APK, private owner WebGL 2 preview. Open operational details in the checklist. |
| M2 AssetHub | Existing approved catalog and per-asset provenance in use; adapters/automation still partial | Reuse working approved assets. Log or acquire only specific gaps using verified reusable licenses. Do not duplicate asset catalog or onboarding. |
| M3 art lab + M4 B01 gameplay | **Now.** Controlled roughly 270 m art iteration inside the existing 500 m. The **500 m** B01 remains the sign-off gate for later regions. | Fix measured clarity and composition first; then tune road/car materials, lighting, shadows, sky, camera and HUD only where evidence warrants it. Finish missing M4 gameplay/audio tests alongside polish. Preserve working driving, inputs, gate, minimap and native/Web pipeline. |
| M5 streaming core | After B01 review; road extension on hold | Stable road IDs, connected deterministic tiles and collision, bounded scheduling, backtracking/origin shifts and versioned save/resume. Prove the 10 km test before world-scale claims. |
| M6 production world | After M5 streaming proof and explicit lift of current extension hold | Authored ~36 km backbone and then deterministic, geographically varied continuation. Use Master Plan region definitions and test rural, forest/ridge, urban and coast transitions. No loop, teleport or imposed restart in continuous play. |
| M7 atmosphere/traffic | After connected route foundation | Basic daytime/night/golden hour, accessible settings, ambient/vehicle audio and forgiving basic traffic using the road graph. Rich weather remains optional P1. |
| M8 optimization | Profiling starts now; native qualification remains a downstream gate | Sustained real-device measurements, clarity/pacing and memory budgets, thermal/soak and accessibility checks. |
| M9 release, M10 maintenance | After product and device gates | Offline native release readiness, owner-controlled signing, reproducible packages and notices, verified release notes, maintenance and save migrations. No store signup, paid infrastructure or new access implied. |

## Cross-reference and overlap resolution

| Topic | Master reference | Visual supplement | One consolidated interpretation |
|---|---|---|---|
| Slice length and sequence | §§2.5, 4, 12 | §§2, 9, 15 | ~200–300 m work area, not a shorter milestone or a new road. Run full B01 tests and Master rubric before expansion. |
| Art and render foundations | §§4–6, HD-030…035 | §§3–8, 10–11 | One materials, lighting, foliage, horizon and capture workstream. Accept later art refinements when supported by like-for-like gameplay views and stable mobile cost; do not recreate the already working grass, road, sky, car, minimap or texture tooling. |
| Vehicle, camera, guardrails and HUD | §§2.4, 3, 4, 8; HD-040…043 | §§7–8, 10, 12 | Keep the owner-selected Carrera, current controls and actual system behavior. Subtle appearance tweaks are permitted; do not switch traffic side or remove full B01 guardrails, collisions or farm gate because a reference emphasizes different barriers. Selective rail placement applies to future road classes or an explicitly reviewed redesign. |
| Procedural work and continuous drive | §§1, 2, 7; M5–M6 | §§9, 15 | The 500 m prototype arrival/restart is a test behavior, not a P0 product loop. No new regions or architectural overhaul in the art branch. Keep stable metadata, seed and reproducibility requirements for when expansion resumes. |
| Sharpness and device performance | §§6.1, 11 | §§1, 11, 14, 16 | Same review gate for both: verify actual backing/viewport dimensions and profile; keep full resolution the current default, Smooth opt-in. Native target sustained 30 FPS; 60 optional after measurement. Neither desktop nor web software timing proves native FPS. |
| Licensing and distribution | §§5, 9, 10, 14 | §§13, 17 | Reuse premade assets first, one checksum-and-license register, no ripped models. Existing free private preview remains separate from public source and native artifact. No extra paid tools, secrets, personal captures or wider sharing. |
| Evidence | §§4.2–4.3, 11.3–11.4 | §§1, 16–17 | One fixed-camera evidence set and one gameplay/build regression set, not two parallel checklists. Iterate on the shorter section; expand capture coverage to 0/150/300/450 m plus roadside detail at full B01 sign-off. |

Milestone acceptance is not a substitute for concrete engineering status: “coded”, “CI passed”, “published”, “owner reviewed” and “native measured” are separate. A passing branch is not permission to expand the map. Impactful scope, audience, budget and architecture decisions remain governed by the Master Plan and the owner.
