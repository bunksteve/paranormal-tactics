# godot/ — Phase 1 hybrid slice (Fo's bench)

One buster first: Peter + Slimer + trap placeholder, Court-locked 35-degree camera,
feet/shadows/occlusion/lighting before any squad import.

- `scenes/camtest.tscn` + `scripts/camtest.gd`: the camera-fit rig. It measures the
  character mesh at runtime and solves distance + aim so Peter's feet land on the
  2D slice baseline (y = 494/640 = 0.772) at ~55% of frame height, elevation locked
  at 35 degrees. No hand-tuned numbers.
- `scripts/validate.gd`: headless gate. `godot --headless -s res://scripts/validate.gd`
  prints PASS/FAIL for pitch, feet-at-zero, composition, cast presence, idle animation.
- `models/`: copies of `../models/peter.glb` and `slimer.glb` (re-copy when rigs update;
  single source of truth stays at repo root).
- Walk animation: the current GLBs ship with `Idle` only. Rig review to confirm whether
  Ludo walk clips can be added; until then the AnimationTree grows around Idle.

Run in the editor: open this folder as a project, F5. Camera fit runs at _ready.

## Firehouse HQ (interactive cutaway)

`scenes/firehouse_hq.tscn` stages the approved v8 painterly HQ (`models/gb_hq_painterly_v8.glb`) with the NYC night backdrop, Forward+ lighting matched to the locked v8 Cycles stills, per-floor camera focus, clickable rooms, dark-glass CRT screens, and living lab tanks. The v8 GLB includes the bay, chocks, and Ecto contact shadow; the car mesh itself was not in that export, so the scene stages a readable Ecto-1 on `marker_dispatch_ecto`.

Launch the HQ directly:

```
godot --path godot res://scenes/firehouse_hq.tscn
```

The Ballroom tactical slice stays the main scene. From a live Ballroom run, **F8** returns to Firehouse HQ. From HQ, Janine's desk / Ecto-1 **Launch Mission / Ballroom** opens the Ballroom.

HQ controls: **1–5** focus 4F / 3F / 2F / 1F / B1 · **Q / E** 1F bay / Janine's admin · **Esc** overview · click a room or floor · HUD bar along the bottom.

Headless gate: `godot --headless --path godot -s res://scripts/validate_firehouse.gd`
