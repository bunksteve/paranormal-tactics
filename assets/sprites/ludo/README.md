# Paranormal Tactics — Ludo Squad Package (Dec 18, 2026)
Steve generated rigged GLBs via ludo.ai from clean front-view art. Duncan renders sprites locally.
- Models: peter/ray/egon/winston/slimer GLB, each with walk_loop animation, humanoid skeleton.
- Sprites: facings-<name>/ = SW/SE/NW/NE x 8 walk frames, 512x640 transparent PNG, anchor (0.5, 0.772), baseline y=494, soft shadow baked.
- Pack recolor: blue/magenta texture -> gunmetal at render time (see render_model_facings.py).
- Peter's wand is separable at render time (bones 25-30 filtered); other models generated wand-free. Wand prop TBD.
- Procedural poses proven: peter-idle-sw.gif, peter-fire-sw.gif via pose_lib.py bone deltas — idle/fire/slimed/down can be authored in code, no presets needed.
- Slimer: use slow timing (~240ms/frame), ghostly bob.
- Handedness lock: all right-handed except Ray left-handed (wand prop stage).
Candidate art, not locked until Steve calls it. Sedgewick spec unchanged.
