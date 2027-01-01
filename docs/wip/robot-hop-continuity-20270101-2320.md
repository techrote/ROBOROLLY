# Robot: continuous held hop over authored contact seams — 2027-01-01 23:20

Base: 768e046979c9e04e345edb8acfc214d322a2672d, exact retained source and Godot 4.8 / Rapier3D 0.36.2. A very small ledge can briefly remove native wheel support while the player is still holding a charged hop. Stock immediately clears the charge, so the next release after reacquiring support unexpectedly becomes a tiny hop. Preserve only prior earned charge for up to 0.15 s of continuous unsupported hold. Never accrue charge or apply a hop in air; brake, release without support, focus-clear, or a longer loss cancel the old hold. Real supported landing can begin charging anew. No wheel/chassis pose writes, route/score or level geometry modifications.

Focused real native fixture: ordinary drive and held jump across two level slabs with no forced pose after spawn. Two slabs differ by 0.08 m (eight unsupported ticks) or 0.80 m (25 unsupported ticks). Stock 5/6, candidate 6/6: eight-tick seam earned charge 1.0 becomes 0 then 0.02564 stock, versus 1.0 retained candidate; no unsupported gain or hop, single release on regained support applies actual existing launch (0,3.2,-1.5), versus stock (0,0.910256,-0.038462). Long loss still expires, both regain only fresh one-tick charge 0.02564. Midair release and brake while held both cancel, zero hops. Existing direct robot locomotion regression passed 9/9 including actual flat acceleration, curve, brake, supported hop/apex/landing and grade. No previous scored route replay, GPU, graphical or human claim; no owner evaluator modified.

Raw native stdout SHA-256:
- stock: ed05f813324c6380faec2c6d3736489417a91440d12a8c725bc9909c25a05ad4
- candidate: 4644de0f67b4e474c7d1e4d655311d90008fffd2bb99cbfbf93af22a9d885fc6
- locomotion: e84ecd58fc5c73d597314c0e44256e29a2fc991f33acab5eb32c9ecf3d3b85d3
