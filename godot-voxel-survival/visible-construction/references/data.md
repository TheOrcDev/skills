# Building data shapes

Fresh examples; rename freely.

## Building

```jsonc
{
  "id": "two_storey_house", "version": 1,
  "footprint": {"w": 6, "d": 8, "pad": 1, "max_height_diff": 1.5, "max_slope_deg": 20},
  "level": "plinth",                       // plinth: median flatten | cut: into a slope, retaining wall | stilts: no terrain edit
  "stages": [
    {"id": "foundation", "part": "stone_base_6x8", "on": "ground",           "cost": {"stone": 30, "wood": 10}, "perk_eligible": false},
    {"id": "ground_floor",     "part": "timber_walls_6x8_door", "on": "foundation.top",  "cost": {"wood": 40},              "perk_eligible": true},
    {"id": "upper_floor",     "options": ["upper_open", "upper_gallery"], "on": "ground_floor.top", "cost": {"wood": 36},         "perk_eligible": true},
    {"id": "roof",       "part": "pitched_roof_6x8", "on": "upper_floor.top",            "cost": {"wood": 12, "thatch": 24}, "perk_eligible": false}
  ]
}
```

## Part

```jsonc
{
  "id": "upper_floor_6x8_stair", "plug": "top_6x8", "mesh": "parts/upper_floor_6x8_stair.glb",
  "sockets": [{"name": "top", "type": "roof_6x8", "pos": [0, 3, 0], "rot_y": 0}],
  "doors":   [{"id": "front", "w": 1.4, "h": 2.6, "pos": [0, 0, 4], "rot_y": 0}],
  "stairs":  [{"id": "main", "straight": true, "width_m": 1.5, "rise_m": 0.25, "going_m": 0.35,
               "risers": 12, "landing_depth_m": 2.0, "headroom_m": 2.85}],
  "keep":    [{"id": "front_door", "x": 0, "z": 4.75, "w": 1.6, "d": 1.5, "y": 0},
              {"id": "landing", "x": 1.25, "z": -3.75, "w": 1.5, "d": 2.0, "y": 3}],
  "slots":   [{"id": "bench_a", "w": 1.8, "d": 0.6, "y": 0, "pos": [-2, 0, 0], "alts": [[-2, 0, 2]]}],
  "use_points": [{"id": "hearth", "h": 0.8}],
  "colliders": [{"kind": "box", "min": [-3, 0, -4], "max": [3, 0.3, 4]},
                {"kind": "convex", "points": [[0, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1]]}]
}
```

## Site record (a save record, not part of the voxel data)

```jsonc
{
  "building_id": "two_storey_house", "center": [120.0, 34.5, -88.0], "rot_y_rad": 0.5236,
  "completed_stages": 2,
  "stage_credit": {"wood": 2400},                       // x100
  "actual_deposited": {"<player id>": {"upper_floor": {"wood": 18}}},
  "awaiting_labour": false, "labour_done_s": 0.0, "labour_needed_s": 8.0,
  "flatten_op_seq": 4411
}
```

A deterministic hash over all site records is compared between host and
clients and across reloads.

## Socket chain (one function for sim, colliders and visuals)

```gdscript
# chosen_part: stage id -> part id (the stage's part, or the option the site chose)
static func stage_transforms(building: Dictionary, chosen_part: Dictionary, parts: Dictionary) -> Dictionary:
    var xf_by_stage := {}
    for st in building.stages:
        var xf := Transform3D.IDENTITY
        if st.on != "ground":
            var parent_id: String = st.on.get_slice(".", 0)
            var socket_name: String = st.on.get_slice(".", 1)
            var socket: Dictionary = {}
            for s in parts[chosen_part[parent_id]].sockets:
                if s.name == socket_name:
                    socket = s
            var local := Transform3D(Basis(Vector3.UP, deg_to_rad(socket.rot_y)),
                Vector3(socket.pos[0], socket.pos[1], socket.pos[2]))
            xf = xf_by_stage[parent_id] * local
        xf_by_stage[st.id] = xf
    return xf_by_stage
```

The site's centre and yaw are applied once on top. Joint positions agree
within 1 mm and yaw within 0.1 degrees at every heading, on slopes and across
a chunk seam.

## Credit to visible pieces

```gdscript
# Later tracks wait for earlier ones: planks need stone, thatch needs rafters.
static func track_progress(stage: Dictionary, site: Dictionary, tracks: Array) -> PackedFloat32Array:
    var out := PackedFloat32Array()
    out.resize(tracks.size())
    for i in tracks.size():
        var need := float(stage.cost[tracks[i]]) * 100.0
        out[i] = clampf(float(site.stage_credit.get(tracks[i], 0)) / need, 0.0, 1.0)
        if out[i] < 1.0:
            break
    return out

# A piece shows only when it is wholly funded.
static func piece_visible(index: int, count: int, earned: float) -> bool:
    return index + 1 <= int(floor(earned * count + 1e-6))
```

## Fixed-point take

```gdscript
# Units needed to cover a deficit, by exact integer ceiling.
static func units_needed(deficit_x100: int, credit_per_unit_x100: int) -> int:
    return (deficit_x100 + credit_per_unit_x100 - 1) / credit_per_unit_x100
```
