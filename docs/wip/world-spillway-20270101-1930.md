# Worlds lane — Condensate Spillway extension, 2027-01-01 19:30

Base draft #1 862aa7b84a036293c260e3f2402d4b74d2e05ecc. The original greenhouse service exit now opens straight into a 41m optional downhill continuation. The eight prior marker definitions, robot, original world surfaces, challenge scoring, controls, HUD and normal startup are unchanged; this is composed into the existing world, not an inaccessible standalone sample. Players can continue riding after the existing scored finish; the extension is not a second scored challenge yet. New marker IDs are uniquely prefixed spill_ and use the existing bound physical actor signal; the existing challenge ignores them.

- Shared 15m-wide transfer apron, 0.8m initial descent; broad left swept deck with alternating 12°, 7°, −9° banking and a continuous lower run to the basin.
- Right: wide run-up, real 14m × .90m downhill copper grind rail, stable surface ID condensate_spillway_rail. The true top is tagged with the existing grind surface contract. No magnets, force, pose or velocity assignment. A 7.2m-wide parallel tray 0.35m lower catches missed/off-centre line and physically reconnects to the same lower basin; no artificial reset if the rider misses the rail.
- Bright route labels, collector frames and tray stripes are original decorative meshes outside the riding envelope. Collision geometry is separately authored using existing world helpers.
- New supported initial fixture at previous finish (0,.66,-43.1). The tests use ordinary normalized drive/steer and optional held slide only. They test the extension, not a dishonest replay of the old complete course. No human playtest or graphical/Vulkan quality claim.

Native CPU-only headless Godot4.8 stable 6b1d9928d and Rapier3D0.36.2 on XeonRig, isolated profile, exact executable/addon runtime hashes checked against retained runtime receipt; exact world/robot/profile/scene/project source blobs verified before change. Focused final test 8/8:

| Route | Physics ticks | Peak m/s | Actual native branch contacts | Basin contacts |
| --- | ---: | ---: | ---: | ---: |
| Swept bank | 565 | 5.935 | 260 | 92 |
| Grind rail | 573 | 6.499 | 174 | 80 |
| Off-centre catch/tray | 589 | 6.177 | 152 | 80 |

Exact marker sequences entry / matching branch / rejoin / exit on each traversal. Grind line records 169 genuine native grind samples and 70 real supported samples clearing grind on the exit while slide remains held. Off-centre tray is a deliberate missed-line case, zero grind and no hop. All three have zero hops, invalid grind or position discontinuity; max single-tick step below .109m. Physical branch and basin contacts required, not marker-only qualification. First pass 7/7, strengthened final test adds grounded basin contact, exact ordered marker list and real held-slide exit, 8/8. No old route replay, no renderer or owner foreground, no score/character/control changes, no main merge.

Reproduce in a verified native project: Godot console --headless --path <isolated project> --fixed-fps 60 --script res://tests/world/spillway_test.gd. Current ordinary controls have not yet been wired to held-slide by integration; use normal wheel route until that lane binds it. Tests deliberately call the existing optional actor seam directly.
