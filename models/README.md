# models/ — character meshes for the Sedgewick 3D slice

Drop the finished character files here. Fo wires them into sedgewick3d.html
(buildBuster / buildSlimer / buildPony swap to real meshes when a file is present,
procedural stand-ins stay as the fallback).

## Format
- glTF binary (.glb), one file per character, textures embedded
- Y-up, character standing at the origin, feet at y=0
- Facing +Z, about 1.8 units tall for a person (Slimer and the pony can deviate)
- Keep polycounts sane (a few thousand tris per character is plenty)

## Expected filenames
- peter.glb
- ray.glb
- egon.glb
- winston.glb
- slimer.glb
- pony.glb

Uniforms/flightsuits in-universe colors are fine baked into textures. No copyrighted
logos or likenesses beyond the fan-project rules already in the repo README.

## Update Dec 19 night
models/ now holds the ludo.ai rigged GLBs (Steve's Dec 19 delivery, ludo-squad-models.zip) — the earlier files here were stale pre-ludo skeleton exports and have been replaced. Actual animation name is `walk_loop_quaternius`. Pack textures are pre-recolor (blue/magenta); the gunmetal pass is a render/material-stage step.
