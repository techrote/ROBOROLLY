# ROBOROLLY — Epic 001: Make motion irresistible

## North star
The player controls an endearing, original faux-furry mechanical creature riding a physically simulated wheel/disc. Every movement should feel expressive: a fast banked turn, a satisfying arc over a gap, the soft body reacting to a bad landing, a clean grind or slide carried into another jump. The eventual secret is a robotic endoskeleton revealed as synthetic fur is damaged and falls away with genuine cloth-like motion. Do not let the later reveal delay the core game.

Reference: [exact owner video](https://www.youtube.com/watch?v=CLu9z0sSKa4). The exact footage could not be opened in initial web research. A [fan-written index](https://xqcworld.com/games/rolly) describes a physics climber emphasizing wheel balance, momentum, forward jumping, slope grip, curved steering and a desire for larger slides/jumps/loops. Treat that as secondary context, not a direct viewing claim. Inspect original footage where genuinely accessible. Build an independent character and stages, not a reproduction. ROBOROLLY is separate from RUSTROLL; read the owner’s admitted RUSTROLL source only as a possible reusable technical reference for actual Rapier/native packaging, contact diagnostics, follow camera and control experiments. Do not overwrite or change RUSTROLL.

## Player experience
- Accessible controls, physically expressive skill ceiling, no endless calibration chore. Camera-relative WASD or comparable intuitive input, steering independent of gaze, analogue gamepad, remapping and sensible assists. Rolling uphill, accelerating from flat ground and rapid directional changes must not require incessant hopping.
- Actual wheel/chassis rigid bodies, mass/inertia/contact/momentum and controlled leaning. Use bounded physical assists, adjustable profiles, stable support normals and predictable curved/banked transitions; do not replace with a kinematic pawn or scripted route.
- Charged directional hops with real forward arc, optional short hop or controlled rearward intent, understandable air steering and landing recovery. Slide/grind through actual skids or rail contact, carry momentum, recover from edge cases without arbitrary kills. Offer forgiving and precision modes.
- A connected, oversized everyday world at creature scale: valves, ramps, curved gutters, greenhouse and workshop-like spaces, drainage and exterior structures, with original geometry and a cohesive color language. No literal recreation of the reference kitchen/sewer/playground sequence. Design landmarks, natural shortcuts, linked chambers, visually telegraph safe and risky lines.
- Main challenge is physical mastery and exploration rather than repeated punishing chores. Support optional checkpoint rules, timed routes, collectibles, route ranks and retries; preserve uninterrupted challenge for expert players without forcing one difficulty.

## Stages and real acceptance

### A — Native foundation and first fun room
- Pin a compatible Godot/Rapier3D build, confirm actual Rapier class and renderer, source-built repeatable launch. Vulkan Forward+ product target, headless CPU tests do not assert graphical qualification. Fallback only explicit.
- Construct original modular physical main body, wheel, baseline stable chassis and contact telemetry. Representative actual curved slope, turn, straight acceleration, raised lip, gap and safe return. First camera follows without dizzy rotation. Actual native ordinary inputs give movement and believable stopping.
- Deliver one small playable room with both positive and refusal/recovery test, not only a physics sandbox or documentation.

### B — Roll, tilt, turn, jump and recover
- Tune acceleration curve, coast, braking, leaning and balance recovery for brisk flow. Turning on banked, curved and mixed surfaces remains reliable under ordinary input; avoid snapping/teleport.
- Jump charge and recoil are real, air steering has intuitive bounds, landing preserves useful momentum. Compare actual dry flat, uphill, curve, edge and missed landing. Player must be able to make a clean line using reasonable controls and recover from a poor one.
- Physical slide/grind surface, approach acceptance, natural contact guidance where needed, mid-slide steering, exit and hop. No magical rigid spline attachment. Use real friction and contact evidence; preserve optional easy/advanced assists.

### C — One polished connected vertical slice
- Strong opening arrival, first discovery, clever ascending/descending loop with increasingly ambitious rolling lines, strong finale. At least two viable routes to a major destination; fluid curved transitions, launch profiles and a meaningful optional hard trick. Alternate path for a miss, not just death/reset.
- Real route/checkpoint markers, sensible recovery, timing, quality feedback and optional collection goals. No rewards from debug relocation or stationary farming. Manual player route is king; only targeted ordinary input checks, not massive scripted replay campaigns.
- Author modular scene kit and original physical objects, maintain camera visibility and collision. Later extend into distinctly themed linked areas, never repeat greybox corridors.

### D — Vulkan visual identity and character acting
- Use Godot Forward+ Vulkan, original mesh/material assets, PBR with readable rough/metal/wet/dry surface distinctions, natural lighting and shadows, selective volumetric light/fog, contact cues, color grading and restrained motion/dust/sparks. Budget features in scalable presets; look good on a modest GTX1070-class card if actual hardware supports it. Do not claim that card is installed before verified.
- Character: expressive head, ears/antennae and body pose on actual speed/lean/contact state with a stable original silhouette. Begin with smooth toy/faux-fur shell or efficient original fuzzy material **only**; no expensive simulated hair/cloth blocker.
- Readable camera, depth cues, responsive UI/audio and controls. Original procedural or authored sound effects only if legitimately licensed; no protected songs, game clips or downloaded franchise assets. Visual QA via actual Vulkan frames when available, with timestamps and exact runtime; no mockup mistaken for gameplay.

### E — Signature faux-fur damage reveal, later
- Design original layered shell and underlying robot from the start, so future faux-fur panels have stable names/attachment points. Once B/C are fun, implement bounded localized game collision damage/debug test, detach synthetic fabric patches with believable cloth or constrained mesh physics, expose endoskeleton progressively without gruesome biological injury. Cosmetic and physical identities are explicit; limited debris pool, sleep/LOD and safe restart. No real robotics/hardware instructions.
- Distinguish visible shell scuffs, missing patches and persistent cosmetic state. A game-ready cloth reveal must be visually readable, repeatable and performant; never mark complete from a static material toggle. Optional visual quality tiers, no compulsory high-end GPU.

### F — Polish, evaluation, then expand
- Menus, controls, first-run tutorial, save/reopen settings, optional challenge/assist modes, exact finite state, actual native complete route and genuine failed/recovery alternative. No claims of human play until observed; no metric inflation.
- One privately delivered source-matched portable Windows evaluator, no launch network requirement, pinned engine and extension/third-party notices, two useful graphics presets and actual startup/renderer/physics checks. Owner tests on intended hardware before mainline merge.
- Track measured frame/physics costs and actual storage, reduce expensive effects when needed, preserve quality. After vertical slice works and is genuinely enjoyable, extend campaign and the signature reveal. Do not stop at documentation, fixture counts or disconnected research. Stop once a polished full vertical slice and the later reveal milestone are complete, or owner redirects.
