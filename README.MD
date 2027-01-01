# ROBOROLLY

A fast, characterful 3D momentum platformer built in **Godot 4, Rapier3D and Vulkan Forward+**. A small soft-looking critter rolls, banks, slides and leaps through an oversized world. Under the costume is an original mechanical creature; a later damage-and-cloth pass reveals its robot construction as the synthetic fur detaches. The opening milestone is excellent gameplay, not fur technology.

Creative reference: [xQc keeps improving Rolly!](https://www.youtube.com/watch?v=CLu9z0sSKa4). This is an independent game: original character, environments, art, sound and code. No Rolly assets or recreation of its exact stages.

- [Epic and playable acceptance](docs/EPIC.md)
- [Six-lane swarm and shared contracts](docs/LANES.md)
- [Native toolchain, Vulkan and XeonRig](docs/TOOLCHAIN.md)

Status: first playable native room integrated on the cumulative draft. Headless native Rapier3D qualification is actual: ordinary keyboard and controller input reached a physical route finish and performed a fresh retry. No Vulkan frame or human playtest has been qualified yet.

Controls: WASD or arrows / left stick = camera-relative drive; hold then release Space / A to hop; Shift / B brake; right mouse drag / right stick orbit; wheel zoom; F / Y recenter; R / Start retry. The room has a gutter path and optional jump with a lower catch/return. A valid physical finish sets session-only route time; retry retains your best within the current session. No cloth, damage or grind mechanic is claimed yet.

For a private portable Windows evaluator, extract the complete bundle into a writable folder and run Launch ROBOROLLY.cmd. It uses the pinned engine and Rapier addon, not a system installation. Keep the default Vulkan renderer. The launch script accepts `--headless --quit-after 180` for automated CPU-only startup verification. Use the separate native qualification instructions in docs/TOOLCHAIN.md for evidence.
