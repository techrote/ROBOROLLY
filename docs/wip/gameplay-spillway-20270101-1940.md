# Optional earned Condensate Spillway challenge — 2027-01-01 19:40

Draft #1 base `9d1b493bde0c86fc8eacc648ce0fba1178aab0ec`. The authored
world extension already has genuine bank, narrow grinding rail and lower
tray. It now has a separate earned objective rather than unscored debris
space after the greenhouse outcome. Complete the original greenhouse
branch normally, then roll onward through spill_entry, select a branch,
rejoin at the basin and exit. Original greenhouse finish, phase, elapsed,
distance, receipt, signal and best times remain exactly independent.

The optional challenge requires ordered native markers, continuous measured
actor position, a 30m minimum route distance, at least 8 actual supporting
native contact ticks on the chosen branch and at the basin, and forward
grounded entry/exit. Rail classification additionally requires the actual
native grind sample and matching rail contact, never just marker overlap.
Distance discontinuity or invalid sample invalidates only the optional
challenge after original banking. Optional result is emitted once through
spillway_finished; status_snapshot().spillway provides its separate phase,
clock, distance, marker list, result and per-route session best. Existing
HUD hint displays continuation guidance and final time; independent live
optional timer presentation is left for UX. Existing R retry requires fresh
actor at normal original spawn and retains both best-record dictionaries.
No persistence, robot/world/input/pose or score overrides.

## Actual headless native XeonRig qualification

Pinned Godot4.8 / Rapier3D0.36.2, ordinary normalized actor input, real
physics and native marker callbacks, no player position or velocity writes.
Original spawn through original earned branch and then continuously through
each new extension (distinct routes, no replay of a completed old route).
12/12 combined bank/rail and 4/4 separate tray fixture assertions:

| Original earned branch | Original ticks | Optional route | Optional ticks | Optional distance | Actual branch/basin ticks | Max step |
|---|---:|---|---:|---:|---:|---:|
| GUTTER | 575 | SWEPT_BANK | 433 | 36.422m | 239/94 | .098m |
| JUMP | 492 | RAIL_GRIND | 403 | 35.459m | 162/78 | .141m |
| CATCH_RECOVERY | 1575 | LOWER_TRAY | 428 | 35.504m | 151/80 | .119m |

Original rewards and clocks never change during extension. First retry
preserves the bank best while earning distinct rail best. Duplicate
result/clock and mutable-copy regressions pass. Tray has zero grind and
zero hops; rail counts real aligned grind support, not inferred proximity.
An explicitly initialized extension-only negative physically crosses the
same spill_entry, bank, rejoin and exit without earning the original
greenhouse; optional state remains LOCKED and no result. This fixture is
not claimed as an earned route. No graphical or human-play claim; no
owner GPU/foreground, no K80, no merge.
