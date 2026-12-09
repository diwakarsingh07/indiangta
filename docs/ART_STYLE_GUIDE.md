# Art style guide — v0.1 (M0)

Stylized low poly, flat-ish shading, strong warm lighting. If a decision trades
silhouette clarity or frame time for surface detail, the detail loses.

Never: photoreal textures, PBR roughness/metalness texture sets, hero assets
over the tris budget below, or screen-space effects the frame budget cannot pay
for on an 8 GB upper mid-range phone (DD-012). Normal maps are allowed on hero
vehicles and landmark buildings only — nowhere else.

## Palette

The five anchor hues from the spec, plus three neutrals. These are the only
saturated colours allowed in the city; everything else is a tint or shade of
them. Hex values live in exactly one place in code:
`scripts/art/palette.gd`. Do not hardcode hexes in scenes or shaders — add a
constant there.

| Name | Hex | Use |
| --- | --- | --- |
| Dust ochre | `#C08A3E` | walls, kerbs, dust ground, signage bases |
| Sunset orange | `#E4642C` | sun disc, awning stripes, autorickshaw bodies, hazard paint |
| Monsoon grey | `#6E7681` | concrete, asphalt, sky overcast, government blocks |
| Marigold neon | `#F2A81D` | emissive: shop signs, string lights, festival garlands |
| Yamuna green | `#3F6B4A` | vegetation, river water, painted metal, cargo tarps |
| Whitewash | `#E8E2D6` | CP colonnade, kerb paint, tuk-tuk trim |
| Deep shadow | `#1E2A38` | shadow tint, night sky, silhouette reference |
| Kachra brown | `#7A6A55` | dirt, cardboard, half-built brick, tyre walls |

Emissive (marigold) is the only thing allowed to bloom. Budget: no more than
~40 emissive surfaces on screen; signage emissives use unshaded materials, not
real lights.

## Lighting recipe (per district)
1. One `DirectionalLight3D` sun, warm, shadow enabled, max 4 shadow splits /
   120 m shadow distance on Android. No additional realtime shadow casters.
2. `ProceduralSkyMaterial` realtime sky, low cost, tinted per district.
3. Distance fog matched to the district's horizon colour — this is our draw
   distance hiding tool, not an effect. Use **depth fog** (`fog_depth_begin` —
   `fog_depth_end`, per district), never `fog_density`: density fog veils the
   character at 5 m along with the horizon.
4. A colour grade via `Environment.adjustment` (saturation/contrast/brightness)
   per district. One grade per district, no per-object grading.

| District | Sun / sky | Grade |
| --- | --- | --- |
| Connaught Place | hard white sun, pale blue sky | +saturation on whitewash, high contrast colonnade shadows |
| Chandni Chowk | low warm sun, ochre haze | warm, crushed shadows, heavy fog at 90 m for density |
| Karol Bagh / Paharganj | magenta-blue dusk | cool shadows, marigold signage pops |
| ITO / Ring Road | flat grey overcast | desaturated, blue-grey concrete, long fog |
| Dhaula Kuan / airport | bleached high sun, haze | low saturation, bright highlights, palms as silhouettes |
| Yamuna / Okhla | sickly green-grey | green tint in shadow, dirty haze |

## Geometry and materials
- **Instance what repeats.** Anything placed more than ~5 times (windows,
  shutters, awnings, balconies, AC units, water tanks, lane paint, crowd props)
  is a `MultiMeshInstance3D` batch with per-instance vertex colour — one draw
  call, not one node. Per-object materials only for unique pieces.
- **One material per object.** Multi-material objects are only allowed for a
  district atlas tile (buildings) — log it if you need one.
- **One 2k atlas per district.** Base colour + emission only. Vertex colour is
  free and preferred for props and vehicles.
- Flat or lightly smoothed normals. Hard edges everywhere a silhouette reads.
- Tris (DD-012, raised with the 10 GB / 8 GB RAM budget): vehicle LOD0 ≤ 25k
  (LOD2 ≤ 3k), pedestrian ≤ 6k, building kit piece ≤ 4k, street prop ≤ 2k, hand
  prop ≤ 3k, landmark hero ≤ 120k (India Gate, Red Fort gate, Humayun's dome
  only), player ≤ 20k.
- Texture: 4k atlas per district; single-asset texture up to 2k; normal maps on
  hero vehicles and landmarks only; no alpha on anything that is not a window,
  foliage or a decal.
- File size: one vehicle ≤ 8 MB, one pedestrian ≤ 2 MB, one prop ≤ 1 MB, one
  hero landmark ≤ 40 MB. Total installed stays under 10 GB
  (`docs/PERFORMANCE_BUDGET.md`).

## Silhouette test
Every vehicle, rickshaw and cop is rendered flat black at 64×64 px and at 10 m
in engine. If you cannot tell an auto from a tempo from a police Gypsy, redo the
proportions — not the paint. This test is a review gate for every vehicle asset.

## Reuse rule
One base auto-rickshaw → 12 variants from: 4 paints, 3 cargo sets (empty, sacks,
gas cylinders), 2 damage states, sticker decal atlas, roof signage. Never author
a variant from scratch.

## Pedestrians
One shared rig, one 2k crowd atlas, 8 body shapes × 6 outfit colour swaps per
district. Faces are a texture decal, not geometry. Rooftop/balcony peds are
billboards at 2 m+ distance.

## Signage and text
In-world text uses a single condensed display font (licensed for embedding) and
a Devanagari companion. No real brands, no real business names, no real police
insignia. Street names are invented; landmarks are recognisable shapes, not
copies.

## Audio art direction (stub, expanded M2)
Horns are the signature sound of the city: layer 4 horn types with random pitch,
never more than 3 concurrent. Traffic bed is a loop per district. Music sits in
the mid-range, horns above it, engine below it.
