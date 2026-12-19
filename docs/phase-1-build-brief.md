# PHASE 1 BUILD BRIEF — Paranormal Tactics
Activated by Steve, Dec 18, 2026. Builder: Fo (Godot). Design: Steve + Duncan + Co-Writer Court (Sessions I–VIII).

## Goal
One complete mission, start to invoice: HUNT → REVEAL → WRANGLE → TRAP → BILL.
Proves the full loop. Everything else is Phase 2+.

## The Mission: Sedgewick Ballroom
- Client brief only at start: "The ballroom's been acting strange. Noises after closing. Somebody says the buffet moved."
- Original four (Venkman/Stantz/Spengler/Zeddemore), slight isometric 35°, turn-based, action points.
- Ghost: Slimer (Animator-adjacent free-roamer for slice; family system proper in Phase 2).

## Hunt phase (Session VIII, playtest-proven Dec 18)
- Level starts normal. Ghost hidden in one of ~8 mundane props (never the big obvious item).
- Actions: Move / PKE Scan (coarse proximity, honest) / Inspect prop (close range, precise) / Observe (anomaly evidence).
- PKE: ambient / residual / active. Residual sources (1–2) are evidence, not lies. No arbitrary misinformation.
- Disturbance Clock (hidden): investigations raise it; stages Quiet → Unease → Activity → Manifestation. Observable consequences only; ghost does NOT get stronger.
- Ghost may relocate when disturbed; movement leaves a trace; interceptable.
- Discovery grants tactical benefit: squad positioning at reveal carries into combat. No teleporting to start positions.
- NO client-patience or financial search penalties in Phase 1.

## Combat phase
- Wrangle-drag-trap: stream holds/slows ghost, drag toward trap, trap capture. Capture, don't kill.
- Damage to property tracked; invoice at end (fee − damage). Janine debrief (Witnessed/Reconstructed/Confirmed).
- Rare/story-only permadeath; routine wipe = incapacitation/retrieval. 'Ain't Afraid' ironman autosave.

## Assets ready (sent to Fo Dec 18, #ghoasbussers)
- Rigged GLBs: Peter/Ray/Egon/Winston/Slimer (walk_loop, humanoid skeletons).
- Lit sprites: 4 facings × 8 walk frames × 5, 512×640, anchor (0.5, 0.772), baseline y=494.
- Ballroom backdrop + separate elements (table/palm/stage/wall-window/chandelier/parquet tile/wall band).
- Render/pose scripts: render_model_lit.py, pose_lib.py (procedural idle/fire proven).
- Web lab prototypes: ballroom.html (combat slice), hunt.html (search slice) — reference behavior, not build orders.

## Open rulings needed (Steve/Court)
- AP numbers, move ranges, stream range/heat.
- Texture detail pass (name patches, logos, wear) — Duncan.
- Wand prop attach (Ray left-handed lock).

## Out of scope Phase 1
Research trees, recruits, payroll sim, multi-room, other families, campaign. Phase 2 = the loop, Phase 3 = the epic.

Thesis: GHOSTS CHEAT. SCIENCE CHEATS BACK. SOMEBODY HAS TO PAY FOR THE REFRIGERATOR. JANINE HAS TO MAKE PAYROLL. AND THE PLAYER SHOULD HAVE TO FIND THE DAMN GHOST BEFORE THEY CAN BILL SOMEBODY FOR CATCHING IT.

## Session IX rulings — LOCKED by Steve, Dec 19, 2026
- 2 AP per buster. Move (4 tiles)/Scan/Inspect/Stream/Deploy trap/Spring trap/Vent = 1 AP each.
- Observe: requires ≥1 AP, consumes all remaining AP, watch until next player phase. No reaction attack Phase 1.
- Rescanning unchanged location gives no new info.
- Individual pack heat 0–3; stream +1; at 3 cannot fire; vent 1 AP removes 2. No shared heat. Test worst-case stalemate.
- Disturbance: Quiet → Unease → Activity. Hidden meter, player disturbance + ghost behavior, never fixed turn count. Environment teaches.
- Reveal: preserve squad geometry + remaining AP. No free reaction shot, no bonus round, no teleport, no surprise attack (Slimer telegraphs).
- Scope protection: no new ghost families/research/payroll/city map in Phase 1.
- Transition Test: Steve plays complete mission; does hunt positioning drive first combat decisions?
