# Cast v2 + prop interaction instructions (Steve approved Dec 21, 2026)
Clean bases, no baked pack/goggles/wand. All front +Z, floor origin, metallic 0.15/roughness 0.65 (Slimer glossy/emissive).
Heights: Peter 1.00, Ray 1.00, Egon 1.03, Winston 1.02, Slimer 0.63.
Rig: 24-joint Mixamo-style, identical names all four busters -> one Godot BoneMap profile (spine numbering reversed, lowercase neck, no fingers). Static rest clip only; animations via UAL retarget (Unimportant Positions ON, Fix Silhouette if needed).
Slimer: custom 9-joint rig Root>Body>Brow/Jaw/Arms; procedural anim (jaw chomp, arm wave, bob/squash via Body). No tail (Steve approved). Origin center-bottom.

## Sockets (on each buster)
- hand_wand_socket: wand prop parent. Ray LEFT hand, others RIGHT (locked). Wand tip -Z local points forward.
- hand_support_target: support-hand IK target on wand foregrip.
- pack_socket: proton pack parent (back, faces backward). Pack on missions, off at firehouse.
- goggles_socket: ecto-goggles forehead; rotate down over eyes for Observe.
Eyeball sockets once in Godot, nudge if needed.

## Props already sent (bundle + PKE v2 + wand v3)
- Wand: beam_origin tip, hose_port rear. Hose = dynamic curve pack hose_port -> wand hose_port, verlet sag.
- Pack decimated 40k, hose_port marker, straps real geometry. Cyclotron/power-cell glow = Godot emissive/bloom.
- Trap decimated 15k, Trap_Open_Close 85deg, light_cone_origin. Cable = dynamic curve trap cable_port -> pedal cable_port.
- Pedal v3 weathered, tread_hinge stomp node.
- PKE v2: wing hinges scrub Open/Scan_Loop vs proximity, 8 separate emissive lights blink independently. Egon primary.
- Slime decals + goggles prop: pending Steve send decision (reference ready).

## Gameplay ties
PKE scan: wing angle + light chase speed = proximity (honest-but-coarse). Observe: goggles down. Stream: wand tip beam origin, pack heat lights. Trap spring: pedal stomp + trap doors + light cone. Slimed: slime decals on buster/floor.
