# ROBOROLLY — planted sprint arcs (2027-01-02 00:20 UTC)

Actual failure on the ordinary native rolling game chassis: a full 75-tick steer at about 7.75 m/s is physically supported but excessive at that speed, almost rolling the creature onto its shell after both neutral and brake transitions. The change smoothly broadens the commanded turn-rate envelope only during supported, non-slide, non-brake ordinary rolling. Blend from 4 m/s to 7 m/s toward a speed-proportional broad arc; existing actual yaw and balance torques, motor, contact and grip remain unchanged. No force/pose/velocity injection, no scoring, real-world application, new cloth or world changes. Flight, slide/grind, low-speed and held-brake steering keep their old law. This is a deliberately wider sprint turn, not a claim of sharper turning.

## Matched native CPU evidence

Exact #1 base a60b9cf96175e608ee2cb7b8e93b67c5a57c1d9b. All four robot/physics/project inputs verified. XeonRig pinned Godot 4.8 / native Rapier3D 0.36.2, fixed 60Hz, same ordinary public intent, real native chassis/wheel and broad physical floor; exact changes only, no GPU/foreground.

Five matched trials: stock 7/7 exposes the known defect; candidate 9/9:
- Sprint right, starting 7.752 m/s, 75/75 supported turn and 100/100 supported neutral-release ticks. Actual angular change ~64.66 to 35.09 degrees. Minimum upright during turn 0.600 to 0.964, after release 0.387 to 0.911. Uncommanded remaining facing travel 23.49 to 12.19 degrees; end speed 8.264 to 8.539 m/s. Same actor and motor cap.
- Same right turn then ordinary brake: minimum post-release upright 0.293 to 0.819; extra yaw 31.75 to 6.95 degrees; native speed still decays to 0.772 m/s (stock 0.708). No claim stronger brakes or shorter distance.
- Mirrored left: actual normal arc 67.05 to 34.73 degrees, minimum turn upright 0.595 to 0.889 and neutral-release 0.374 to 0.828, end speed 8.276 to 8.437; all support samples retained.
- Lower-speed 2.313 m/s trial and the explicitly held 75-tick fast slide trial had byte-identical numeric and position results across stock/candidate; the latter's sharp 75.29-degree arc is still available. The existing post-slide grip reacquisition can still dip upright to 0.418, and is a separate follow-up, not an improvement claimed here.
- Direct prior ordinary locomotion suite 9/9: actual curve, brake, hop/landing and grade unchanged in their pass contract. No old seam/inversion suite or full-world replay. No graphical/human or frame-rate claim.

Reproduce using pinned engine: `godot --headless --fixed-fps 60 --path . --script res://tests/robot/steering_lead_test.gd`. The --stock user argument is only for the exact prior source.
