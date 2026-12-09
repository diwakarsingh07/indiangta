# Asset source audit

Every asset link that was sent for the project is listed here with the result of
the check: what it is, what licence it has, what format it ships, and whether it
can go into the game build. A source is only **accepted** when it passes all
three gates:

1. **Licence** — CC0, CC-BY, MIT or similar, and the *model files themselves*
   are covered (not only the code around them).
2. **Format** — glTF/GLB, or a format Godot 4.4 imports without a lossy
   conversion.
3. **Budget** — fits `docs/ART_STYLE_GUIDE.md` and `docs/PERFORMANCE_BUDGET.md`
   (raised 2026-12-09, DD-012): vehicle ≤ 25k tris, pedestrian ≤ 6k tris, prop
   ≤ 2k tris, one material per object, total on-screen < 2.5M tris / < 1000 draw
   calls, total install < 10 GB. Style: flat-shaded low poly.

## Verdicts

| # | Source | What it is | Licence | Format | Verdict |
|---|--------|-----------|---------|--------|---------|
| 1 | `cartesiancs/map3d` (sent as "cartesians/map3d"; that URL is 404) | Browser tool: OpenStreetMap → 3D city, exports GLB | MIT | GLB (web export) | **Tool, not art.** Accepted as a future map pipeline, no asset taken. |
| 2 | `domlysz/BlenderGIS` | Blender addon: GIS/shapefile/OSM import | GPL-3.0 | Python addon | **Rejected for the build.** No models, and GPL-3.0 code cannot be linked into our game code. Tool only. |
| 3 | `olatunde85/3d-gen` ("Ara 3D Gen") | Browser/npm character generator, realistic rigged characters | MIT (code) | Web app + npm `ara3d`, no GLB in the repo | **Not usable now.** No model files to download, output needs their web studio, and "realistic" breaks the art style (pedestrian ≤ 800 tris). |
| 4 | `moizahmad418/aventador-3d-configurator` | Three.js Lamborghini Aventador configurator | MIT (code) | `model.glb` 13 MB | **Rejected.** Size and tris now pass the raised budget, but the model licence still fails. See below. |
| 5 | `five-m/Vehicles` | FiveM (GTA V) vehicle resources | MIT (wrapper only) | 783 × `.yft`, 131 × `.ytd`, 682 `.meta` | **Rejected.** GTA V assets are Rockstar IP; `.yft/.ytd` are not glTF and Godot cannot import them. |
| 6 | `nanos-world/default-vehicles` | Nanos world vehicle package | none | 1 × `.lua`, 1 × `.toml`, 1 × `.md` | **Rejected.** No models, no licence. The assets live in the Nanos Steam workshop. |
| 7 | `sketchfab.com/categories/cars_vehicles` | Marketplace category | per model | glTF/GLB/OBJ (per model) | **Manual only.** Download needs a Sketchfab login; licence differs per model. Pick CC0/CC-BY models only. |
| 8 | `sketchfab.com/tags/npc` | Marketplace tag page | per model | glTF/GLB (per model) | **Manual only**, same as #7. |

## Measurement: the Aventador GLB (why it is rejected)

The repo code is MIT, but its README states the model came from `tf3dm.com` and
was optimised in Blender. That site does not grant redistribution rights, so the
car cannot ship in an APK even though the JavaScript around it is MIT. The file
itself also fails our budget by a wide margin:

| Measure | File | Our budget (DD-012) |
|---------|------|-----------|
| File size | 13 MB | vehicle ≤ 8 MB |
| Triangles | 216,526 | vehicle ≤ 25,000 |
| Vertices | 303,949 | — |
| Materials | 21 | 1 per object |
| Textures | 7 PNG (~1.4 MB) incl. normal maps | normal maps on hero vehicles only |
| Meshes / nodes | 86 / 87 | — |

With the old 250k frame budget one parked car took ~87 % of it. The raised
budget still does not save it: 216k tris is ~9× the per-vehicle limit, 21
materials break the one-material rule, and a Lamborghini is a licensed shape we
cannot ship as "a Delhi street car". The blocking reason is the licence: the
README says the model came from `tf3dm.com`, which grants no redistribution
right.

## What is accepted instead

The 75-model street kit in `assets/models/` (DD-009, Polyfork, CC BY 4.0) stays
the art base: it is already vertex-coloured, multi-mesh batched to 207 draw
calls, and fits the tri budgets. New vehicles, pedestrians and buildings can now
come from **high-detail CC0/CC-BY packs** (Polyfork, KayKit, Quaternius,
Kenney): the size and tris limits are much wider since DD-012. The licence gate
did not move.

## Checklist for a new link

Before an asset goes in the repo, record: source URL, author, licence text,
file format, triangle count, material count, texture size. Then run
`tools/inspect_models.gd` and `./tools/check.sh --strict`.
