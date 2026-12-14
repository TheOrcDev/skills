# The parity fixture

One JSON file, read by a Rust integration test and by a GDScript check that
also ships in the exported server. Both rebuild the same world from the seed
and the ops and compare hashes with the pins.

## Fixture

```json
{
  "generator_version": 3,
  "edit_op_version": 4,
  "seed": 42,
  "ops_hex_arrival_order": ["...seq 7...", "...seq 2...", "...seq 7 again (duplicate)...", "..."],
  "chunks": [[0,0,0], [1,0,0], [0,0,1], [1,0,1], [0,1,0], [-1,0,-1]],
  "pins": {
    "chunks": {"0,0,0": "<hex>", "1,0,0": "<hex>"},
    "digest": "<hex>",
    "meshes": {"lod0:0,0,0": "...", "lod2:0,0,0:sides=0b0101": "..."},
    "lod_selection": {"focus": [16, 40, 16], "digest": "..."},
    "scatter": {"columns": [[0,0],[1,0],[0,1]], "digest": "..."}
  }
}
```

Rules for the fixture:

- Ops arrive **out of order with a duplicate**, so canonicalisation is under
  test, not just the maths.
- At least one op sits on a chunk corner and one on a LOD seam.
- The test asserts the ops really change at least 5 of the listed chunks.
  A fixture that edits nothing passes forever.
- Versions are in the fixture; the test fails when they differ from the
  constants, so a version bump forces a re-pin.

## Rust side (sketch)

```rust
#[test]
fn parity_fixture_hashes_match_pins() {
    let fx: Fixture = serde_json::from_str(include_str!("../../../../game/src/world/parity_fixture.json")).unwrap();
    assert_eq!(fx.generator_version, GENERATOR_VERSION, "re-pin: generator changed");
    assert_eq!(fx.edit_op_version, EDIT_OP_VERSION, "re-pin: edit maths changed");
    let mut world = World::new(fx.seed);
    let ops = canonicalize(fx.ops()).unwrap();          // sorts by seq, drops exact duplicates
    world.apply(&ops).unwrap();
    let edited = fx.chunks.iter().filter(|c| world.is_edited(**c)).count();
    assert!(edited >= 5, "fixture edits only {edited} chunks: it cannot fail");
    let got = fx.chunks.iter().map(|c| (key(c), hex(world.chunk_hash(*c)))).collect::<BTreeMap<_, _>>();
    if fx.pins.chunks.is_empty() {
        println!("paste into pins.chunks:\n{}", serde_json::to_string_pretty(&got).unwrap());
        panic!("pins empty: paste the table above");
    }
    assert_eq!(got, fx.pins.chunks);
}
```

## Godot side (sketch)

```gdscript
static func run(world: Node) -> bool:
    var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/world/parity_fixture.json"))
    if world.generator_version() != fx.generator_version:
        print("PARITY FAIL generator version"); return false
    world.setup(fx.seed)
    world.apply_ops(_ops_bytes(fx.ops_hex_arrival_order))
    var ok := true
    for c in fx.chunks:
        var want: String = fx.pins.chunks["%d,%d,%d" % c]
        var got: String = world.chunk_hash_hex(Vector3i(c[0], c[1], c[2]))
        if got != want:
            print("PARITY FAIL ", c, " ", got, " != ", want); ok = false
    print("PARITY ", "PASS" if ok else "FAIL", " digest ", world.parity_digest_hex(fx.chunks))
    return ok
```

The server routes a `--world-parity` user arg through its boot scene to this
check and quits with 0 or 1. Release export templates ignore `--script`, so
the route must be in the game.

## Golden digest per version

```rust
const GOLDEN: [(u32, u64); 4] = [(1, 0x...), (2, 0x...), (3, 0x...), (4, 0x...)];

#[test]
fn brush_output_is_pinned_per_edit_op_version() {
    assert_eq!(GOLDEN.last().unwrap().0, EDIT_OP_VERSION, "add the new version's digest");
    for (v, want) in GOLDEN {
        assert_eq!(brush_digest(v), want, "v{v} output changed: bump EDIT_OP_VERSION and keep v{v}'s maths");
    }
}
```

## What breaks parity (bisect in this order)

1. Build flags: `target-cpu`, fast-math, FMA contraction.
2. A `std` float transcendental slipped past clippy (a dependency, a macro).
3. A signed zero reaching a digest.
4. `HashMap` iteration order reaching a hash or an op order.
5. A dependency bump (pins should prevent it).
6. Truncation instead of rounding in quantisation.
