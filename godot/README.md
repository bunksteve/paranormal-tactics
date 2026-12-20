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
