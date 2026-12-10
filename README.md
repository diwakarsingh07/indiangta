# Gully (working title)

A stylized, low-poly open-world game for Android, set in a fictional Delhi.
Drive, walk, fight, run from the cops and climb from courier kid to owner of the
city's delivery economy.

**Current state: M0 — foundations.** One 150 m test street dressed with a
75-model low-poly art kit, a free-look inspection camera and an on-device
performance HUD.

---

## Stack (locked, see `DESIGN_DECISIONS.md`)

| Area | Choice |
| --- | --- |
| Engine | **Godot 4.4** (pinned; do not upgrade mid-project) |
| Renderer | Forward+ on desktop, **Mobile** renderer in the Android export preset |
| Language | GDScript |
| Missions | JSON data interpreted by one runtime (`data/missions/`) |
| 3D | Blender + a 75-model Polyfork GLB kit (`assets/models/`, CC BY 4.0) |
| Target | Android API 26+, 8 GB RAM target / 6 GB floor, 60 fps, install ≤ 10 GB (DD-012) |

## Opening the project

1. Install **Godot 4.4** (standard build, not mono) and, for phone builds, the
   matching 4.4 export templates plus the Android SDK/build-tools that Godot's
   editor setup points at.
2. Import this folder as a Godot project.
3. `F5` runs `scenes/world/test_street.tscn`.

Nothing in this repo depends on a Godot binary to *validate*: mission data and
the project manifest are checked by `tools/check.sh` (python3 only), so CI and
this workspace can catch broken data without an engine install.

## Running the checks

```bash
./tools/check.sh
```

Validates the mission schema, every mission file, contact/district references
and project.godot sanity. Add `--strict` in CI to fail on warnings.

## Controls

| Action | Keyboard | Touch |
| --- | --- | --- |
| Move | WASD / arrows | left stick (push to the rim to sprint) |
| Look | drag with the left mouse button | drag anywhere off the stick |
| Jump | Space (via HUD JUMP) | JUMP button |
| Fire | F | FIRE (hold for the SMG's full-auto) |
| Reload | R | RELOAD |
| Swap weapon | Q | SWAP |
| Enter / exit car | E | E button (door opens on its hinge) |
| Drive | W/S throttle and brake, A/D steer, Space brake, Shift handbrake | left stick (up/down throttle, left/right steer) |
| Character swap | 1 / 2 / Tab | name buttons |

Weapons are two slots: **dual pistols** and **one SMG**. Art is fc-weapons
(MIT code, CC0 models — `assets/weapons/`), behaviour follows Jeh3no's
Godot-simple-FPS-weapon-system (MIT); see `DESIGN_DECISIONS.md` DD-010.

## Art kit

`assets/models/` holds 75 low-poly GLB models (12 buildings, 12 vehicles, 48
street props, 3 rigged animals) from the [Polyfork](https://polyfork.dev)
catalogue under CC BY 4.0 — see `assets/models/ATTRIBUTION.md`, which the
licence requires you keep. `assets/models/manifest.json` is the list the game
reads.

The scene never instances a GLB directly. `ModelKit` loads each one once,
`ModelBatch` draws repeated copies as MultiMeshes, and `StreetKit` places them.
To add a model: drop the `.glb` into the matching folder, add its entry to
`manifest.json`, and put its id in one of the lists in
`scripts/world/street_kit.gd`. The lane is seeded, so every device shows the
same street.

## Building and installing on a phone

```bash
GODOT=/path/to/godot-4.4 tools/build_android.sh debug
adb install -r build/gully-debug.apk
```

The script validates data first, then exports the `Android` preset (arm64,
targetSdk 34, minSdk 24 from the prebuilt template). It needs JDK 17, the
Android SDK with platform 34 + build-tools, `ANDROID_HOME`, and Godot 4.4
export templates on that machine. (minSdk is raised to 26 in M4 with a Gradle
build; debug builds use the template default.)
M0 builds are debug APKs signed with a throwaway debug key; release signing is
an M4 task.

### Building the APK on GitHub (no local toolchain)

`.github/workflows/build-apk.yml` does the whole build in CI. Push to `main` (or
run **Actions → Build Android APK → Run workflow**), wait for the green check,
then download **`gully-debug-apk`** from the run's *Artifacts* section and
install it with `adb install -r gully-debug.apk`. No secrets or keystores need
to be configured.

### Building the Windows exe (PC look)

The game is Android-first, but the same project exports a Windows build for
review and for comparing the higher quality tiers (`DESIGN_DECISIONS.md` DD-008).

`.github/workflows/build-pc.yml` builds it in CI on every push to `main` and to
the **`pc-look`** branch, plus on demand. Download **`gully-pc-windows`** from the
run's *Artifacts* section — it is a single unsigned `gully-pc.exe` (PCK
embedded), so no installer and no extra files.

Quality is a runtime tier, not a separate project:

```bash
gully-pc.exe --quality=high     # desktop default: SSAO, 4k shadows, MSAA 2x
gully-pc.exe --quality=ultra    # + SSIL, volumetric smog, MSAA 4x
gully-pc.exe --quality=low      # exactly what the phone build renders
```

The `pc-look` branch ships with `FORCE_TIER = "ultra"`, so the exe from that
branch is ULTRA by default. Phone builds are unaffected either way.

## Characters

Ranveer and Kritika are data (`data/characters/*.json`) drawn by a parametric
placeholder rig. Body proportions are numbers, not art: change `thigh_m` or
`hip_m` and the silhouette changes. Design and relationship notes live in
`docs/notes/characters.md`.

## Repo layout

```
project.godot            engine manifest (main scene, autoloads, renderer)
scenes/world/            playable spaces (test_street.tscn = M0 gate scene)
scenes/ui/               in-world phone, HUD (M1+)
scripts/core/            autoload singletons (game.gd) and shared runtime
scripts/world/           world/metropolis generation and streaming
scripts/vehicles/        driving (M1)
scripts/ai/              traffic + crowd (M2)
scripts/missions/        mission runtime (M1+)
scripts/art/             palette and shared art constants
data/missions/           mission JSON + schema.json
data/contacts.json       mission givers
docs/                    spec, style guide, budgets, decisions, schema notes
tools/                   data validators and build helpers
```

## Ground rules for contributors

- Every milestone ends installable and playable on a real phone. Compiling is
  not running.
- Placeholder art never blocks code. Boxes today, Blender later.
- Missions are data. If a mission needs code, the mission system is missing a
  step type — add it there, once.
- Log deviations from `docs/GAME_SPEC.md` in `DESIGN_DECISIONS.md` before
  merging them.
- Never leave `main` unbuildable. Small commits.

## Licences and IP

All music must be original or explicitly licensed, and every track's licence is
recorded in `data/radio/tracks.json` (M2). Do not ship real Delhi business names,
real police insignia, or real brands on vehicles, signage or radio.
