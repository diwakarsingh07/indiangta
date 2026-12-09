# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/). Versions are
`MAJOR.MILESTONE.BUILD`; every milestone gate is tagged.

## [Unreleased]

### Added
- `docs/ASSET_SOURCES.md` — audit of every asset link sent for the project (licence, format, triangle/material budget, verdict).
- `DESIGN_DECISIONS.md` DD-011 — rule that a new art source is accepted only when the model licence, the import format and the budgets all pass.
- `DESIGN_DECISIONS.md` DD-012 — target phone raised to 8 GB RAM / 6 GB floor, install budget raised to 10 GB, frame budgets re-allocated (draw calls < 1000, tris < 2.5M, RAM < 5 GB).

### Changed
- `docs/GAME_SPEC.md`, `docs/PERFORMANCE_BUDGET.md`, `docs/ART_STYLE_GUIDE.md` — the 2 GB / 150 MB / 250k-tri limits are replaced by the DD-012 numbers. Per-asset limits: vehicle ≤ 25k tris, pedestrian ≤ 6k, hero landmark ≤ 120k, 4k district atlas.
- `docs/PERF_LOG.md` — gate devices re-labelled for the 8 GB target and the 6 GB floor.

## [0.1.0] — 2026-12-07 — First playable release

### Added
- Engine lock to Godot 4.4, GDScript, Forward+/Mobile renderer (`DESIGN_DECISIONS.md` DD-001, DD-002).
- Project manifest, autoload, folder layout, `.gitignore` for Godot + Android.
- `docs/GAME_SPEC.md` — the master spec, committed so it can be diffed.
- `docs/ART_STYLE_GUIDE.md` — palette, silhouette test, per-district grade, tri/material budgets.
- `docs/PERFORMANCE_BUDGET.md` + `docs/PERF_LOG.md` — gates and the device log we report from.
- `docs/CITY_SPEC.md` — world coordinates, six district bounds, landmarks, chunk grid.
- `docs/MISSION_SCHEMA.md`, `data/missions/schema.json`, `tools/validate_data.py`, `tools/check.sh`.
- `docs/notes/mission-runtime.md`, `docs/notes/00-architecture.md` — API surface before code.
- M0 gate scene: generated 150 m test street, stylized sun/sky/fog/grade, free-look camera, on-device perf HUD.
- **Ranveer and Kritika** as data-driven placeholder characters (`data/characters/`), with a parametric body rig so silhouette comes from hip/waist/chest/thigh widths. Debug switcher swaps the active character (keys 1/2/Tab, or tap a name on a phone). Cast and relationship notes: `docs/notes/characters.md`.
- **Kritika modelled from the reference photos**: red ribbed crop top, cuffed light-denim shorts, messy high bun with loose strands, gold hoops, black strappy heels, athletic hourglass build (1.66 m, 0.42 shoulders / 0.26 waist / 0.46 hips / 0.235 thighs). Clothing cut is data now — `look.top` (`full`/`crop`), `look.bottom` (`long`/`shorts`), `look.footwear` (`shoes`/`sandals`), `look.headgear` (`bun` added) — so any character can wear the same cuts; the rig gained crop hem, bare midriff/arms, denim cuff, short-sleeve and strap/heel boxes (still primitives, ~34 boxes).
- **Visual pass on the test street** (feedback: "graphics bekar"). Lighting rebuilt: depth fog (26 m → 150 m) instead of density fog that veiled the whole frame, ACES tonemap at exposure 1.0 with no brightness boost, ambient cut from 0.9 to 0.44 so sun shadows actually read, glow threshold raised so only marigold signage blooms, SSAO removed (unsupported by the Mobile renderer, DD-002). Buildings gained readable architecture at street level — rolled-down shop shutters, lintels, lit sign bands, parapet caps, window lintels and deeper wall colours — and the road is much darker than the dust so the lane reads as a shape. Character silhouette tightened: narrower hip block, legs closer together, slightly shorter denim shorts (no more barrel around the waist). Camera moved in from 5.2 m to 4.4 m at 62° FOV so the character is legible on a phone.
- **Draw calls cut ~4.5×** on the test street: repeated boxes (windows, awnings, shutters, balcony/AC/water tanks, lane paint) now go through 6 `MultiMeshInstance3D` batches instead of ~650 individual `MeshInstance3D` nodes. Measured headless: 829 mesh nodes → 186 (180 single + 6 instanced covering 649 boxes). This is the fix for the 13–19 fps in the device screenshot.
- **Real body movement**: the rig is now a jointed skeleton (hips → spine → chest → head/hair, hip → knee → ankle, shoulder → elbow). `set_locomotion(speed)` runs a distance-locked procedural cycle — hip swing, knee fold, ankle counter-rotation, opposite arm swing with folding elbows, pelvis bob/roll/twist, shoulder counter-rotation and forward lean at a sprint — plus damped-spring secondary motion on the chest, seat and hair. Measured at 60 fps: walk knee 4–34°, chest bounce 14 mm, hip sway 20 mm; sprint knee 4–86°, chest bounce 41 mm, hip sway 80 mm, hair 15–24°; idle breathes 10 mm. Table in `docs/notes/characters.md`.
- **Art kit: 75 low-poly GLB models** (`assets/models/`, 13.4 MB, 97k tris, Polyfork CC BY 4.0) replace the placeholder boxes in the test lane (`DESIGN_DECISIONS.md` DD-009). `ModelKit` loads and caches each GLB, `ModelBatch` draws every copy through a `MultiMesh` (one draw call per model surface), and `StreetKit` seeds 31 buildings, 12 parked vehicles, 56 props, 9 trees, lamps and three animals onto the existing 6 m road / 2.6 m footpath / 8.6 m building line, with a placement check that refuses anything reaching into the carriageway. Headless: 75/75 models used, 207 draw calls, 469 nodes.
- **Weapon system: dual pistols + one SMG** (`scripts/gameplay/weapon_system.gd`, `data/weapons.json`, DD-010). Models from fc-weapons (MIT/CC0), behaviour adapted from Jeh3no's Godot FPS weapon system (MIT). Hitscan from the crosshair, spread/recoil/reload per weapon, alternating muzzles for the dual pistols, auto-reload, slot swap. Five breakable crates (`scripts/gameplay/breakable.gd`) pay cash when shot apart. HUD gained a crosshair, ammo readout, FIRE (hold for full-auto), RELOAD and SWAP buttons.
- **Controls pass**: jump buffer (150 ms) and coyote time (100 ms), smoothed camera chase instead of a snapping view, sensitivity split for pitch, and the same combat animations for both characters. Verified headless by `tools/verify_weapons.gd` (12/12).
- Android export preset + `tools/build_android.sh` (one command, needs the team's SDK/JDK).
- `.github/workflows/build-apk.yml` — GitHub Actions builds a signed **debug APK**
- **Quality tiers + a Windows exe** (`scripts/art/quality.gd`, DD-008). One scene, three looks: **LOW** is the phone build unchanged (mobile renderer, 2048 shadow, no SSAO), **HIGH** is the desktop default (SSAO, 4096 shadow atlas, 4 splits, 130 m, MSAA 2x) and **ULTRA** adds SSIL, thin volumetric smog and MSAA 4x. `godot -- --quality=low|high|ultra` overrides the tier without a rebuild. New `Windows Desktop` export preset (x86_64, PCK embedded, single `gully-pc.exe`) and `.github/workflows/build-pc.yml`, which builds it on `main` and on the `pc-look` branch and attaches the artifact `gully-pc-windows`.

### Fixed
- **Controls that did nothing, and a jump that flew.** Four separate bugs:
  - The virtual joystick was **completely dead on a phone**: its `_base` and `_knob` Panels are Controls, and a Control child defaults to `MOUSE_FILTER_STOP`, so every touch was eaten before `_gui_input` on the joystick ran. Both children are `MOUSE_FILTER_IGNORE` now, and a 0.12 dead zone stops a resting thumb creeping forward.
  - The HUD **E button was a no-op** (`_on_interact(): pass`). It now calls `world.interact()` — the same path as the E key — and lights up only when there is a car in reach, saying EXIT while driving.
  - **The car could not be driven on touch at all** — `car.gd` only read WASD/Space. The virtual stick now drives it: up = throttle, down = reverse, left/right = steer.
  - **Jump was `position.y += 0.6`** with no gravity, so every tap stacked height and she floated away. Now a real arc: 5.2 m/s launch under 18 m/s² gravity, one jump per ground contact, landing back on the street. Verified headless by mashing jump for a full second — apex stays 0.808 m and she returns to 0.100 with `grounded = true`.
  - Movement also gained acceleration (16 m/s²), braking (22), air control (0.35×) and smooth direction turning, instead of snapping to top speed. The rig gets an airborne pose (knees tucked, arms out, hair lifting) so a jump no longer looks like standing still in the air.
- Headless Android export failed with a blank "configuration errors" message: `textures/vram_compression/import_etc2_astc` was unset, so Godot's Android exporter rejected the preset on x86_64 (texture format mismatch). Enabled ETC2/ASTC import in `project.godot`.
  on every push to `main` and on manual dispatch, and uploads it as the
  `gully-debug-apk` artifact. It installs Godot 4.4 + export templates, JDK 17,
  Android build-tools 34, and generates a throwaway debug keystore, so no repo
  secrets are required.

### Verified
- Godot 4.4 installed in the cloud workspace and the project **imports and runs**
  headless: 300 frames, 190 nodes, zero script errors. Data validator passes.

### Known gaps
- No APK from this workspace: the cloud container has no JDK, no Android SDK and
  no root to install them, and no display/driver, so nothing can be rendered or
  installed here. The APK is produced by the GitHub Actions workflow instead; the
  phone gate (install + fps) still has to happen on a real device.
- No vehicles, pedestrians, missions runtime, phone UI or save yet — those are M1.
