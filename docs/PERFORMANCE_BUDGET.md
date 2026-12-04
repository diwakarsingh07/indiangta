# Performance budget and gates

Target device class: 4-year-old mid-range Android, 2 GB RAM, ~Snapdragon 6xx /
Mali-G52 class GPU, 1080×2400 screen. 60 fps target, 30 fps floor.

Emulator numbers do not count. Vulkan is the default driver on Android; if a
device falls back to OpenGL 3, that device is below the floor and we log it
rather than chase it.

## Hard budget per frame (worst case on screen)

| Metric | Budget | Monitor / tool |
| --- | --- | --- |
| Draw calls | **< 300** | `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME` (perf HUD) |
| On-screen triangles | **< 250k** | `Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME` (perf HUD) |
| Process RAM | **< 1.8 GB** | device profiler, `adb shell dumpsys meminfo <pkg>` |
| Engine/static memory | < 700 MB | perf HUD "engine mem" |
| Load into a district | **< 8 s** | timed scene swap, logged in `PERF_LOG.md` |
| Frame time (GPU) | 16.6 ms @ 60 / 33 ms @ 30 | device GPU profiler |
| Shadow casters on screen | ≤ 120 | editor debug draw / count in scene |
| Emissive surfaces on screen | ≤ 40 | review |
| Physics bodies awake | ≤ 80 | `Performance.PHYSICS_3D_ACTIVE_OBJECTS` |
| Concurrent audio streams | ≤ 24 | audio bus check |

## Allocation of the triangle budget (250k)

| Bucket | Budget |
| --- | --- |
| Vehicles on screen (≤ 18 × 1500) | 27k |
| Pedestrians on screen (≤ 60 × 800 at LOD0/1) | 48k |
| Buildings and street kit | 90k |
| Landmarks / hero props | 25k |
| Player, props, weapons, junk | 15k |
| Effects, sky, water, UI-3D | 15k |
| Headroom (do not spend) | 30k |

## Allocation of the draw-call budget (300)

| Bucket | Budget |
| --- | --- |
| Static merged city chunks | 90 |
| Vehicles (batched where identical) | 40 |
| Pedestrians (MultiMesh per district atlas) | 30 |
| Props / destructibles | 40 |
| Shadows (one sun pass) | 50 |
| Effects, decals, sky, water | 25 |
| UI, phone screen | 15 |
| Headroom | 10 |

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
