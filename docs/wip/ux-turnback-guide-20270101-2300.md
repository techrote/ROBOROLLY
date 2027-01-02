# ROBOROLLY: unscored Turnback Bowl guidance (2027-01-01 23:00)

Exact #1 edef83cce3c2901c41d3c7505971c2c3cec39f03. The optional Turnback Bowl already exists as an unscored continuous practice loop beyond GardenEnd. The ordinary HUD now adds a separate small untimed-practice hint conditioned on actual current supporting wheel contacts and authored marker availability. It advertises the nearby entry only within nine horizontal units on actual CanopyEnd, shows the high rim / low inside choice on the physical entry, distinctly describes high bank and low recovery apron on those surfaces, guides the return climb/curve and the final return link. Nothing claims completion, awards a badge, or extends the scored three-stage system. Airborne, unrelated support, far prior deck and missing authored markers suppress the hint.

The heading is the local tangent of the authored ring/return curve or the current actual connector, translated into camera-relative eight-way plain-language direction; it never points directly through the empty bowl interior, controls the actor, or changes camera framing. The real current room/robot/camera are passed from normal composition; existing two-argument HUD bind remains compatible. No physics/gameplay/world/input/PB/save changes. Only relevant supports request a copied marker map; unchanged label text is retained, no needless visible hide/show churn.

Actual isolated pinned Godot4.8 stable / native Rapier3D0.36.2 XeonRig CPU headless. Focused 29/29 passed: ordinary main fresh spawn hides the distant optional hint and actual ordinary F/R resets/rebinds to fresh actor; original unearned HUD and controls unchanged. Seven independent local placements on the real native world, no old route replay or subsequent body pose/velocity edits, actual grounded contacts:
- GardenEnd (x0,z-125.5): nearby / Ahead.
- TurnbackEntry (x1.49,z-133): outer/lower choice / Ahead.
- TurnbackRim05/06 (x9.98,z-149.97): high rim / Right.
- TurnbackApron05/06 (x9.97,z-145.49): low apron / Right, drive uphill recovery.
- TurnbackExitMerge (x18.51,z-136.50): return / Back.
- TurnbackExitCurve02/03 (x18.14,z-128.44): curving return / Back Left.
- TurnbackExitLink (x10,z-126.50): rejoin / Left.

For each native local support case, actual 180-degree camera orbit reverses indicated bearing as expected, and independently mounted two-argument legacy-bind HUD on the same actual actor and retained native 2040 receipt has identical original nine fields (three-stage clocks, PBs, charge and controls/motion); the actual source receipt remains unchanged. Supplemental negative pure presenter cases cover airborne, missing authored markers, far deck and unrelated support. No human/GPU/graphical claim or full old scored route replay. Actual final native log SHA256 cc8d5a10f4c1038563cf9cf82c32fe79de83faeb020c64f8f58d2ae0358cb03c. Initial test syntax and a brittle expected HUD literal were corrected before final direct legacy-bind comparison; no weakened guidance assertion. Reproduce with pinned console Godot --headless --path <isolated source> --fixed-fps 60 --script res://tests/ux/turnback_guide_test.gd. Previous portable package unchanged.
