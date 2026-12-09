# Performance budget and gates

Target device class (DD-012): 2024-class upper mid-range Android, **8 GB RAM**,
~Snapdragon 7 Gen 3 / Adreno 720 class GPU (or better), 1080×2400 120 Hz
screen. 60 fps target, 30 fps floor on a 6 GB Snapdragon 695-class phone. The
old 2 GB floor is dropped.

Emulator numbers do not count. Vulkan is the default driver on Android; if a
device falls back to OpenGL 3, that device is below the floor and we log it
rather than chase it.

## Hard budget per frame (worst case on screen)

| Metric | Budget | Monitor / tool |
| --- | --- | --- |
| Draw calls | **< 1000** | `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME` (perf HUD) |
| On-screen triangles | **< 2.5M** | `Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME` (perf HUD) |
| Process RAM | **< 5 GB** | device profiler, `adb shell dumpsys meminfo <pkg>` |
| Engine/static memory | < 3 GB | perf HUD "engine mem" |
| Load into a district | **< 12 s** | timed scene swap, logged in `PERF_LOG.md` |
| Frame time (GPU) | 16.6 ms @ 60 / 33 ms @ 30 | device GPU profiler |
| Shadow casters on screen | ≤ 120 | editor debug draw / count in scene |
| Emissive surfaces on screen | ≤ 40 | review |
| Physics bodies awake | ≤ 80 | `Performance.PHYSICS_3D_ACTIVE_OBJECTS` |
| Concurrent audio streams | ≤ 24 | audio bus check |

## Install and asset size budget (10 GB)

| Bucket | Budget |
| --- | --- |
| Base APK (code, first district, fonts, UI) | ≤ 800 MB |
| Asset pack per district (6 districts × 1 GB) | ≤ 6 GB |
| Vehicle pack | ≤ 1 GB |
| Character and crowd pack | ≤ 600 MB |
| Audio (music, voice, SFX) | ≤ 700 MB |
| **Total installed** | **≤ 10 GB** |

Size is not frame cost. A big file is cheap while it sits on flash; it becomes
expensive the moment it is loaded. So: packs load per district on demand and
unload on exit, and no single loaded scene may go over the frame table above.

Google Play caps a bundle at 200 MB base + 4 GB of asset packs, so a 10 GB build
ships as a direct APK plus OBB-style packs (our own download page), not through
Play, until the size drops.

## Allocation of the triangle budget (2.5M)

| Bucket | Budget |
| --- | --- |
| Vehicles on screen (≤ 18 × 25k at LOD0) | 450k |
| Pedestrians on screen (≤ 60 × 6k at LOD0/1) | 360k |
| Buildings and street kit | 700k |
| Landmarks / hero props | 300k |
| Player, props, weapons, junk | 100k |
| Effects, sky, water, UI-3D | 200k |
| Headroom (do not spend) | 390k |

## Allocation of the draw-call budget (1000)

| Bucket | Budget |
| --- | --- |
| Static merged city chunks | 250 |
| Vehicles (batched where identical) | 120 |
| Pedestrians (MultiMesh per district atlas) | 60 |
| Props / destructibles | 120 |
| Shadows (one sun pass) | 150 |
| Effects, decals, sky, water | 80 |
| UI, phone screen | 30 |
| Headroom | 190 |

## LOD rules
Traffic: LOD0 ≤ 120 m, LOD1 ≤ 400 m, LOD2 ≤ 900 m, culled beyond 900 m and
despawned when off-screen for 3 s. Pedestrians: LOD0 ≤ 60 m, LOD1 ≤ 200 m,
billboard beyond. Vehicles below 30% of LOD0 tris at LOD2.

## Profiling procedure (every milestone gate)
1. Build a release APK with the `mobile` renderer, `--export-release`.
2. Install on the gate device, run the exact scenario listed in `PERF_LOG.md`.
3. Enable the perf HUD (auto-on in debug, tap-hold top-left in release).
4. Record: min/avg fps, p95 frame ms, peak draw calls, peak prims, engine mem,
   process RSS, district load time.
5. If any hard budget is exceeded, the milestone fails and the next session is
   an optimisation session. No exceptions, no "we'll fix it in M4".

## Suspected hotspots to watch early
- Per-object materials on street props (fix: district atlas + merged chunks).
- Realtime shadows from vehicle headlights (never; use decals).
- Crowd LOD popping in Chandni Chowk's 8 m lanes (fix: density-based LOD, not distance).
- `_process` on every ped (fix: one crowd manager tick).
