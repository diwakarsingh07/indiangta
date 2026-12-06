# Cast note — Ranveer and Kritika (M0 placeholder)

Two playable characters, both defined as data in `data/characters/`. The
placeholder rig (`scripts/characters/character_rig.gd`) builds them from primitives
so code and content are not blocked on Blender.

## Ranveer
- Role: courier. From Chandni Chowk. Act 1 lead.
- Body: 1.82 m, athletic/muscular — wide shoulders (0.62), thick arms, narrow
  waist (0.33). Reads in silhouette as a heavy triangle.
- Signature: marigold cap, ochre tee, oversized courier bag. He is always
  carrying something for someone else — that is the character.
- Player fantasy: the fastest route through a street you know better than anyone.

## Kritika
- Role: driver. From Karol Bagh. Unlocked as a contact after the first courier run.
- Body: 1.66 m, athletic hourglass taken from the reference photos — trained
  shoulders (0.42) and thick muscular thighs (0.235) against a narrow waist
  (0.26) and wide hips (0.46), moderate chest (0.34). Reads in silhouette as an
  hourglass with leg mass, distinct from Ranveer at 40 m.
- Signature: red ribbed crop top with short sleeves, cuffed light-denim shorts,
  messy high bun with loose strands, small gold hoops, black strappy heels. No bag
  — hands in her pockets. She keeps the car running, which in this story is the
  same as keeping him alive.
- Clothing is data, not a special case: `look.top` = `crop` (bare midriff +
  short sleeves), `look.bottom` = `shorts`, `look.footwear` = `sandals`,
  `look.headgear` = `bun`. Any character can use the same cuts.
- Player fantasy: the fastest car in the city with someone who can actually drive it.

Both are adults (22 and 21). Keep the design stylized and non-explicit: this is
a stylized city game, not adult content, and the store rating we are aiming for
is mature themes (crime, violence, drinking, language), not sexual content.
Nudity is explicitly out of scope. If a scene needs intimacy, it cuts away —
the camera and the phone screen are the storytelling tools we budget for anyway.

## Movement (M0 placeholder rig)

The rig is a jointed skeleton, not a sliding block:

```
Body ─ Hips ─┬─ Seat (hips mesh)
             ├─ Spine ─ Chest ─┬─ Head ─ Hair (pivot for bun/ponytail/cap)
             │                 └─ Arm L/R ─ Elbow L/R
             └─ Leg L/R ─ Knee L/R ─ Ankle L/R
```

`CharacterRig.set_locomotion(speed_mps)` drives a procedural cycle: hip swing,
knee fold, ankle counter-rotation, opposite arm swing with folding elbows, pelvis
bob/roll/twist, shoulder counter-rotation, forward lean at a run. Amplitudes scale
with ground speed; the phase advances with distance, so footfalls match travel.

Secondary motion is damped springs (`Spring` inner class) that lag, overshoot and
settle: chest, seat and hair. Measured at 60 fps over a settled cycle:

| Speed | Knee range | Elbows | Chest bounce | Seat bounce | Hair swing | Hip sway |
| --- | --- | --- | --- | --- | --- | --- |
| 0 (idle) | 0° | 12° fixed | 10 mm breathing | 0 | 0 | 0 |
| 2.4 walk | 4–34° | 12–38° | 14 mm | 11 mm | 8° | 20 mm |
| 4.8 sprint | 4–86° | 62–88° | 41 mm | 19 mm | 15–24° | 80 mm |

Keep the design stylized and non-explicit: bounce is movement physics scaled by
speed, with no separate anatomy — the same springs run on every character.

## Relationship thread (provisional until M3 locks the script)
The relationship is a **story spine, not a new system** — it uses `dialogue` and
`cutscene` steps only, so it does not add scope.

| Act | Beat | Where it lives |
| --- | --- | --- |
| 1 | Ranveer and Kritika are already together and already arguing about money. She drives him on the first real job. | `slice_courier_01` → first shared job |
| 1 end | She tells him the delivery economy idea is his, and that she will drive. | story mission 5 |
| 2 | The climb: he gets bigger, she gets quieter. The betrayal lands because she is the one who sees it first. | story missions 6–10 |
| 2 end | One of them chooses the business over the other. It should cost. | story mission 11 |
| 3 | The airport run: he has to decide what he is willing to lose, and she has to decide whether to be there. | story missions 12–15 |

Rules for whoever writes these:
1. No romance mission types. Dialogue and cutscene steps only.
2. The relationship must be readable from dialogue alone — no mocap, no bespoke
   animation (spec: in-engine camera moves plus phone dialogue).
3. She is not a reward, a hostage or a fridging prop. She drives, she decides,
   she can say no.

## Bar venue — proposal, not built
An adult-toned social venue (drinking, deals, police attention) is a good fit for
Paharganj's hotel strip and would give the phone's Contacts app a second trigger
surface. It is **not in the spec**, so it is proposed here and only gets built if
M2 has budget:

- One interior + one frontage in Karol Bagh, 120 m² total.
- Function: mission trigger surface for `hit` and `steal` template missions,
  plus a dialogue cutscene stage.
- No new system, no drinking minigame, no nudity. Cut order puts interiors first
  anyway, so this is the first thing to go if the schedule slips.

**Status: awaiting sign-off. Not in code, not in data.**
