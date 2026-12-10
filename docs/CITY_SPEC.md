# City spec — coordinates and layout

> **Built (2026-12-09):** `scenes/world/city.tscn` implements this layout in code
> (`scripts/world/city_map.gd`). The table below is the contract; the "Built"
> section at the end lists what is actually placed and where.

Fictional Delhi. Shapes are recognisable, names and businesses are invented.

## World convention

- **Units:** 1 Godot unit = 1 metre. Y up. **North = −Z**, east = **+X**.
- **Bounds:** X ∈ [−850, 850], Z ∈ [−750, 750] → 1700 × 1500 m = **2.55 km²**
  (districts 1.96 km² + connectors 0.59 km²). Origin `(0, 0)` is the centre of
  Connaught Place's colonnade circle.
- **Yamuna** occupies X ∈ [780, 850] for all Z: water, impassable, hard map edge.
  Anything east of X = 780 is scenery only.
- **Playable altitude:** ground at Y = 0 with ±3 m grade per district; flyovers at
  Y = 9 m, metro viaduct at Y = 12 m, underpass floors at Y = −5 m.
- **Chunk grid:** 200 m cells, keyed `"cx,cz"` from floor(x/200), floor(z/200)
  → 9 × 8 = 72 potential chunks, of which ~55 are built. Streaming unit = chunk.

## Districts

| # | District | Bounds (x, z) | m² | Character | Cars |
| --- | --- | --- | --- | --- | --- |
| 1 | Connaught Place | x [−300, 300], z [−260, 260] | 0.31 km² | white colonnaded circle (r = 150 m inner, 210 m outer), showrooms, banks, police HQ, nice cars | yes, wide |
| 2 | Chandni Chowk | x [300, 850], z [−750, −260] | 0.27 km² | 6–8 m pedestrian lanes, no cars, cycles, rooftops, densest crowd. **Map edge at X 780/river** — CC stops at 780. | no |
| 3 | Karol Bagh / Paharganj | x [−850, −300], z [−750, −100] | 0.36 km² | mid-rise hotels, 3 m back alleys, safehouses, fences, side jobs | yes, tight |
| 4 | ITO / Ring Road | x [300, 780], z [−260, 200] | 0.22 km² | flyovers (Y 9), underpasses, government blocks, high-speed showcase | yes, fast |
| 5 | Dhaula Kuan / airport | x [−850, −300], z [−100, 750] | 0.47 km² | open freeway, palms, airport apron, chase set piece | yes, fastest |
| 6 | Yamuna / Okhla | x [300, 780], z [200, 750] | 0.26 km² | industrial sheds, half-built floors, warehouses, smuggling docks | yes, trucks |
| — | **Ridge corridor** (non-district, DD-004) | x [−300, 300], z [260, 750] | 0.29 km² | scrubland, Ring Road spur, metro viaduct, India Gate. No peds, no missions, no shops. | through-traffic only |

## Connectors

- **Ring Road loop:** a closed 4-lane ring at roughly r = 320–380 m around CP,
  linking districts 1 → 4 → 6 → 5 → 3 → 1. This is the traffic backbone; the
  road graph must let an AI car lap it without a scripted route.
- **Central Spine:** north–south 6-lane road at x ≈ 0 from CP's north edge
  (z = −260) through the Ridge corridor (z = 750) to the map's south edge.
- **Metro line (1 line):** elevated at Y = 12, runs CP ring station → Chandni
  Chowk → ITO → Okhla, 4 stations, fare-gated fast travel. Police patrol
  platforms; a wanted player can be spotted on them. No train derailing, no
  train driving — trains are scheduled set dressing + the travel trigger.
- **Yamuna:** hard edge at X = 780. Two bridges (z ≈ 250 and z ≈ 620) with the
  only cross-river geometry; both chokepoints for chase set pieces.

## Landmarks (orientation)

| Landmark | Anchor position | District | Notes |
| --- | --- | --- | --- |
| India Gate | (0, 420), arch 42 m tall, 9 m wide opening | Ridge corridor | visible from CP down the Spine; the "where am I" compass |
| Red Fort wall | (600, −700), 700 m of red sandstone wall, 22 m high | Chandni Chowk | north skyline of the market; one gate is a story mission set piece |
| Humayun's Tomb dome | (620, 40), 38 m dome on a 12 m plinth | ITO / Ring Road | visible over the flyover clutter from 400 m |
| Flyover interchange | (340, 180) and (340, 210) crossed, Y = 9 and 18 | ITO / Ring Road | the only two-level road junction; race + chase set piece |
| Airport terminal | (−700, 600) | Dhaula Kuan | act-3 finale location |
| CP colonnade | (0, 0), r = 210 m | Connaught Place | the circle is the game's "hub" landmark |

## Road graph (M2 input, authored early so art can follow)

Author the road graph as JSON in `data/city/roads.json` (M2): nodes with
position/width/flags (`oneway`, `pedestrian`, `flyover`, `bridge`), edges with
lane counts and speed limits. Traffic spawns from edges, not from free space.
District art is placed against the graph, not the other way around.

## Density targets per district (M3)

## Built (2026-12-09)

| Item | Position / count |
| --- | --- |
| Ground | 1,700 × 1,500 m, 10 m grid, 51k tris, `HeightMapShape3D` collision |
| Yamuna | channel x > 772, water plane at y = −2.4 |
| Central Ridge | z > 250, \|x\| < 300, hills up to 8 m, flat under the vista and the spine |
| Aravalli valley | x ∈ [−850, −630], z ∈ [380, 750], down to −7 m |
| Roads | spine (x = 0), CP ring r = 180, Ring Road r = 340, highway x = −560, streets at z = −500 / −60 / 500, links at z = ±420, 4 radial connectors |
| Connaught Place | colonnade r = 196, 20 buildings at r = 214 with four radial gaps |
| Chandni Chowk | 44 buildings on the z = −500 street |
| ITO | 40 buildings on the z = −60 street |
| Okhla | 40 buildings on the z = 500 street |
| Karol Bagh | 36 buildings along the highway, z ∈ [−740, −120] |
| Dhaula Kuan | 28 buildings along the highway, z ∈ [120, 740] |
| India Gate | (0, 420), 40 m piers, 6 m arch beam |
| Parliament | (−170, 330), 36 columns on r = 44, dome at y = 27 |
| Red Fort | (600, −700), 240 m wall, 22 m high, gate towers |
| Humayun's Tomb | (620, 40), 44 m plinth, dome at y = 26 |
| Police stations | (250, −40) and (−250, 40), THANA sign, barricades, cruisers |
| Military base | (−450, 600), 160 × 120 m wall, 4 towers, 3 barracks, helipad, jeeps |
| Offices | (520, −160), three towers up to 62 m |
| Flyover | highway x = −560, z ∈ [−40, 240], deck at y = 9, ramps both ends |
| Bridges | z = 250 and z = 620, deck at y = 1.4 |
| Forest | 240 trees in the Ridge, 26 in the CP park, 46 street trees |
| Crowd | 62 pedestrians on six street corridors, nearest 24 drawn |
| Traffic | 13 AI cars: spine, Ring Road, highway, three district streets |
| Gangs | Purani Dilli Boys (Chandni), Karol Bagh Crew, Okhla Syndicate — 22 members, 3 cars |
| Drivable cars | 10 at kerbs and in the CP circle |

## Density targets per district (M3)

| District | Peds visible | Vehicles visible | Notes |
| --- | --- | --- | --- |
| Connaught Place | 90 | 22 | wide lanes, high speed |
| Chandni Chowk | 120 | 0 (cycles only) | density is the fantasy; LOD by occluder not distance |
| Karol Bagh / Paharganj | 80 | 16 | alleys cull aggressively |
| ITO / Ring Road | 40 | 26 | speed > density |
| Dhaula Kuan | 25 | 20 | open sightlines, biggest cull distance |
| Yamuna / Okhla | 35 | 14 | trucks, night shifts |
