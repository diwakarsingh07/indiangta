# Device performance log

One row per gate run, on a real phone. Fill this in before claiming a milestone
gate passed. Numbers from an emulator or a desktop build are not gate evidence —
record them in the "notes" column if useful, labelled as such.

## Devices

| ID | Model | SoC / GPU | RAM | Android | Notes |
| --- | --- | --- | --- | --- | --- |
| D1 | _target gate phone_ | _e.g. SD 7 Gen 3 / Adreno 720_ | 8 GB | 14 | primary gate device, 60 fps target (DD-012) |
| D2 | _floor gate phone_ | _e.g. SD 695 / Adreno 619_ | 6 GB | 13 | 30 fps floor, `--quality=low` |
| D3 | _second phone_ | | | | catches vendor-specific bugs |

## Runs

| Date | Milestone | Device | Scenario | Avg fps | Min fps | p95 frame ms | Peak draw calls | Peak prims | Engine mem | Process RSS | District load | Result |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| _pending_ | M0 | D1 | test street, camera at street level, 1 min idle | — | — | — | — | — | — | — | — | **not run** |

## Honest status

**M0 has not been run on a device.** The scene and HUD exist in source, but this
workspace has no Godot binary and no Android SDK, so nothing was compiled. The
gate is open until a team machine produces an APK and a row above is filled in
with real numbers.
