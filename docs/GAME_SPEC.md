# GAME SPEC — Gully (working title)

Source of truth. Deviations are logged in `DESIGN_DECISIONS.md`, never by
silently editing this file.

## Goal
A stylized 3D open-world game for Android at 60 fps on an 8 GB upper mid-range
phone (DD-012), with:

- 6 districts of a Delhi-inspired city, ~2.5 km² total
- 8 core systems: driving, on foot, combat, traffic, crowd, wanted level, economy, phone
- 80 missions: 15 authored story missions + 65 template-configured
- A 10–12 song radio soundtrack
- Save and checkpoint system

## Non-negotiable guardrails
1. NEVER chase photoreal graphics. Art is stylized low-poly with strong lighting.
   Reject any task that adds photoreal textures, heavy PBR or high-poly hero assets.
2. No multiplayer, no online backend, no accounts. Single-player offline only.
3. A playable build at all times. Every milestone ends with something installable
   and playable on a phone.
4. Vertical slice first. Do not build the full city before one street is fun.
5. Don't invent scope. No new districts, systems or mission types unless a milestone
   asks for them. If one is needed, propose it — never add it silently.
6. Ask before: switching engine, changing art direction, adding any dependency over
   ~50 MB, or adding a system not listed in this document.

## Stack (locked)
- Unity 6 LTS + URP, or Godot 4 + Forward+ — whichever the team already knows.
  Pick in M0 and do not switch. → **Godot 4.4 chosen, see DD-001/DD-002.**
- C# (Unity) or GDScript (Godot). Missions are data, not code.
- Blender for all 3D, against one shared style guide.
- Android first (API 26+), **8 GB RAM target, 6 GB floor**; iOS only after it ships.

## Art rules
- One material per object; 4k texture atlas per district; max 25k tris per
  vehicle (LOD0), max 6k tris per pedestrian.
- **Install budget ≤ 10 GB**, delivered as a base APK plus per-district asset
  packs loaded on demand (DD-012).
- Baked sun + realtime sky + distance fog + per-district colour grade. Lighting is
  where the "good graphics" budget goes.
- Palette: dust ochre, sunset orange, monsoon grey, marigold neon, Yamuna green.
- Silhouette test: every vehicle, rickshaw and cop must read as a black shape.
- Reuse: one base auto-rickshaw becomes 12 variants via paint, stickers, damage and cargo.

## City spec — 6 districts
- **Connaught Place:** white colonnaded circle, showrooms, banks, police, nice cars.
  Hub and opening act.
- **Chandni Chowk:** dense pedestrian market lanes, no cars, bikes, rooftops, loud crowds.
- **Karol Bagh / Paharganj:** mid-rise hotels, back alleys, safehouses, fences, side jobs.
- **ITO / Ring Road:** flyovers, underpasses, government blocks. High-speed showcase road.
- **Dhaula Kuan / airport:** open freeway, palms, airport. Chase set piece and endgame escape.
- **Yamuna / Okhla:** industrial, half-built, warehouses, smuggling, final act.

Connectors: one metro line (fast travel with a fare, police watch the platforms),
Ring Road loop, Yamuna as hard map edge. Orientation landmarks: India Gate, Red Fort
wall, Humayun's Tomb dome, one big flyover interchange.

## Systems
- **Driving:** arcade handling, 4 classes (compact, SUV, auto-rickshaw, tempo), visual
  damage, handbrake drift, engine/tyre audio.
- **On foot:** walk/run/climb, soft lock-on aim with mobile assist, cover, melee shove,
  weapon wheel of 5.
- **Traffic:** road-graph spawning, lane following, 3 LODs at 120/400/900 m, despawn off-screen.
- **Crowd:** 3 states (idle, flee, react), ~120 peds per district, pooled.
- **Wanted:** 1–5 stars, heat value, decays out of line of sight, hideout to clear.
- **Economy:** cash, one vehicle mod shop, one shop, safehouses, mission rewards.
- **Phone:** mission launcher, map, contacts, music, settings — one in-world screen.
- **Radio:** 2–3 stations, original or licensed tracks, DJ stingers.
- **Save:** mission checkpoints, autosave on safehouse entry, 3 save slots.

## Mission system — this is how 80 is real
Missions are data files loaded by one runtime. Schema:

```
id, title, giver_contact, district,
trigger (radius/object/time),
steps[] { type, target_ref, params, on_complete, on_fail, dialogue },
spawn_table, fail_conditions[], reward_cash, reward_unlock, is_story
```

Step types: goto, deliver, follow, protect, destroy, steal_vehicle, reach_vehicle,
survive_timer, kill_target, escape_wanted, dialogue, cutscene.

Templates — build each once, configure many: courier (12), chase (10), escape (8),
protect (8), steal (8), race (8), hit (6), rescue (5).

Author 15 story missions with unique locations, set pieces and cutscenes. Story: a
courier kid in Chandni Chowk climbs to control the city's delivery economy; three
acts; betrayal in act 2; the airport flight in act 3.

Story cutscenes: in-engine camera moves plus phone dialogue. No mocapped animation.

## Performance gates (fail = stop and optimise)
- 60 fps target, 30 fps floor on a 6 GB Snapdragon 695-class Android.
- Draw calls < 1000, on-screen tris < 2.5M, RAM < 5 GB, load into a district < 12 s.
- Install size ≤ 10 GB, but size never buys frame time: the frame gates above
  do not move when the size budget does.
- Profile on a real low-end device at the end of every milestone. Emulator numbers don't count.

## Milestones
See `ROADMAP.md` for current state.

- **M0 (week 1) — foundations.** Engine chosen, project structure, phone build
  pipeline, style guide, one test street. Gate: installs and runs on a phone.
- **M1 (weeks 2–8) — VERTICAL SLICE.** One 150 m Chandni Chowk lane, one drivable car,
  one auto, 30 pedestrians, one wanted level, one courier mission, phone UI, save.
  Gate: 60 fps on the 8 GB gate phone (DD-012) and the lane is genuinely fun to drive. If it isn't
  fun, stop and fix it before anything else.
- **M2 (weeks 9–24) — SYSTEMS.** All 8 systems, mission runtime + 20 template missions,
  2 districts playable, radio, economy. Gate: 20 missions completable, no crashes in a
  30-minute session.
- **M3 (weeks 25–44) — CONTENT.** 6 districts, 15 story missions, all 65 template
  missions configured, soundtrack, phone content. Gate: the game is completable start
  to finish.
- **M4 (weeks 45–60) — POLISH.** Performance pass on 3 real devices, onboarding/tutorial,
  last missions, save robustness, Play Store listing. Gate: 60 fps on mid-tier, 30 fps
  on low-tier, no blockers.
- **M5 — soft launch,** then patch.

## Working rules
- Work in small, reviewable commits. Never leave the project unbuildable.
- Keep `CHANGELOG.md` and `DESIGN_DECISIONS.md`. Log every deviation with a reason.
- Before coding a system, write its data/API surface in a short design note (`docs/notes/`).
- Prefer data-driven and reusable over bespoke. If you write the same code twice,
  make it a system.
- Use placeholder art early (primitive shapes, coloured boxes). Never block code on art.
- When a task exceeds one session, split it and leave a TODO with the next step.
- At each milestone gate, run the build on a real phone, record fps and report honestly.
  Compiling is not running.
- If asked to cut to hit a date, cut in this order: interiors, voice acting, cutscenes,
  sixth district. Never cut the vertical slice, saving, or performance.

## Definition of done — first playable release
Install on a phone, drive a car through Chandni Chowk at 60 fps, get a wanted level,
lose the cops, complete a mission, save, quit, relaunch, continue. That's the bar.
