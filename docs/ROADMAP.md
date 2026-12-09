# Roadmap and gates

Stop gates. Do not start the next milestone until the previous gate passes on a
real phone, recorded in `PERF_LOG.md`.

## M0 — Foundations (week 1) ← we are here
Deliverables: engine chosen and pinned, project structure, phone build pipeline,
style guide, one test street.

| # | Item | State |
| --- | --- | --- |
| 1 | Engine decided and locked (DD-001) | done |
| 2 | Project skeleton, autoload, folder layout, `.gitignore` | done |
| 3 | Style guide + performance budget + city coordinate spec | done |
| 4 | Mission schema + validator + CI check script | done |
| 5 | Test street scene (code-generated, placeholder art) | **built, not run** |
| 6 | On-device perf HUD (fps / draw calls / prims / mem) | **built, not run** |
| 7 | Android export preset + keystore procedure | preset authored, needs local SDK + key |
| 8 | Install-and-run on a phone | **TODO — team machine** |

**Gate:** installs and runs on a phone at a stable frame rate with the perf HUD
showing a sane budget. Next action if it fails: fix the export pipeline, not the
content.

## M1 — Vertical slice (weeks 2–8)
One 150 m Chandni Chowk lane (Blender kit, replacing the test street), one
drivable car, one auto-rickshaw, 30 pedestrians, one wanted level, one courier
mission, phone UI, save.
**Gate:** 60 fps on the 8 GB gate phone (DD-012) *and* the lane is genuinely
fun to drive.
If it is not fun, stop and fix it before anything else.

## M2 — Systems (weeks 9–24)
All 8 systems, mission runtime + 20 template missions, 2 playable districts,
radio, economy.
**Gate:** 20 missions completable, no crashes in a 30-minute session.

## M3 — Content (weeks 25–44)
6 districts, 15 story missions, all 65 template missions configured,
soundtrack, phone content.
**Gate:** the game is completable start to finish.

## M4 — Polish (weeks 45–60)
Performance pass on 3 real devices, onboarding, last missions, save robustness,
Play Store listing.
**Gate:** 60 fps mid-tier, 30 fps low-tier, no blockers.

## M5 — Soft launch, then patch.

## Cut order when a date is at risk
Interiors → voice acting → cutscenes → sixth district. Never cut the vertical
slice, saving, or performance.
