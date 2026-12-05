# Horizon Drive implementation checklist

Start with the [roadmap](ROADMAP.md). Checked items indicate the named evidence is available, not that the entire master milestone is complete. Use [progress](DEVELOPMENT_PROGRESS.md) for proof and the [decision log](DECISION_LOG.md) for exceptions. Keep HD IDs from the [Master Plan](MASTER_PLAN.md); this file is the active queue, not a duplicate backlog.

## Baseline already delivered

- [x] HD-001, HD-002, HD-010–012, HD-014: Master Plan in repo; pinned Godot 4.4.1 Compatibility toolchain, standard CI, Web and signed ARM64 debug export.
- [x] HD-013 outcome: private playable preview deployed; Pages is not the active hosting path. Never widen its audience as part of an art change.
- [x] HD-022, HD-025, HD-026 baseline: approved grass, trees, road, clouds, guardrails and current car provenance/credits in use. The provider and processing automation in HD-020/021/023/024 is not certified complete.
- [x] HD-040/042/043 baseline: 500 m assisted route, 0–500 m progress, restart, chase camera, two-finger touch, pause/settings, live minimap, full-length rails with gate, working contact. Core handling stays stable; HD-041 production physics qualification and HD-044 audio remain open.
- [x] HD-045 software/Web baseline: v26 exact CI and touch drive, owner later reported smooth in Android Chrome. That is not an FPS trace.

## Next: one quality pass, then B01 review

- [x] HD-035/045: retain v26 commit and artifacts as a stable comparison point; audit actual terrain, lighting, assets, quality selector, export and existing 500 m evidence.
- [ ] HD-035/045: run PR #31 before/after at 62, 150 and 245 m using equivalent chase camera and lighting for comparable shots; report backing and CSS pixel sizes, DPR, game buffer/resolution, preset, frame time, draws, primitives, engine memory when available. Disclose what couldn't be measured.
- [ ] HD-031/032/033: visually accept or revise the candidate turf, shoulder transition, foreground vegetation, open fields, distant woodland and sky; keep existing draw distances and avoid hard pop. Validate vegetation anchoring at normal driving speed.
- [ ] HD-030/033/034: evaluate road microdetail and oblique clarity, daylight/cloud definition, car highlight range and contact shadow. Use compatible inexpensive materials and documented fallbacks, one variable per comparison where practical. No new vehicle or handling rewrite.
- [ ] HD-042/043: check chase clipping/jitter and touch/HUD in landscape and with two fingers; change only things that solve an observed defect. Keep controls and navigation behavior intact.
- [ ] HD-035/040/045: full B01 500 m before/after and repeatable tests for gate, rail contact, acceleration, steering, brake, focus/pause and reset. Captures at 0/150/300/450 m plus close-up evidence where supported; 30–60 s real drive recording if supported. Review Master rubric (28/35 proposed, none below 3, no blocking defect).
- [ ] HD-041/044: close missing M4 vehicle/camera/forgiving collision and initial audio acceptance checks without rewriting current behavior.
- [ ] HD-045/080–085: report browser metrics separately from native; measure native 30 FPS target, p95, memory, soak/thermal where possible. Optional 60 only on proven devices. Full resolution remains the default; do not force Smooth.
- [ ] Publish reviewed Web increment from exact passing artifacts to existing owner-only preview; optionally produce signed APK through existing CI. User-requested deliverables: actual before/after evidence, concise audit, performance table, license and regression records. No replacement of currently published build with an unverified visual candidate.
- [ ] Lift road extension hold only after owner review of B01. Then follow M5 prerequisites in the roadmap; do not start M6 landscape expansion as part of an art PR.

For each completed item add a dated evidence row in [development progress](DEVELOPMENT_PROGRESS.md). Record PASS, FAIL, BLOCKED, NOT RUN, or ESTIMATED; note runtime and commit. Note problems and mitigations instead of converting placeholders into pass claims.
