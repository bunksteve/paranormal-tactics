# Isometric direction sprites — proof set (Dec 18, 2026)

Steve's ruling: rig dropped for now; prior art was straight-on, game is isometric elevated. This set gets the angle right first. **Not sent to Fo — awaiting Steve's angle approval.**

## Camera spec
- **35° elevation** isometric tactical camera looking down (design doc locks "slight isometric"; 30° first pass still read eye-level, 35° reads clearly from-above while keeping faces/packs readable).
- Tops of head/shoulders prominent, torso/legs foreshortened (~60% leg length), boots seen from above, compressed vertical proportions.
- Tile geometry assumed 2:1 diamond (see mock-grid.jpg).

## Directions (naming for Fo)
- `-sw` front-left, facing camera-left-down (face visible)
- `-se` front-right, facing camera-right-down (face visible)
- `-nw` back-left, facing away-left-up (pack visible)
- `-ne` back-right, facing away-right-up (pack visible)
- Mirroring note: sw/se and nw/ne are distinct drawings, not flips (wand stays right hand). Pure side profiles not included — 4 diagonals cover grid movement; add sides only if Fo needs 8-way.

## Files
20 transparent PNGs, 512×512, figure height 440px, baseline y=494, anchor ~(0.5, 0.965), baked soft shadow:
venkman/stantz/spengler/zeddemore/slimer × sw/se/nw/ne.
Slimer scaled 0.72× and floated above baseline.
- contact-sheet.jpg — all 20 labeled
- proof-96px.jpg / proof-64px.jpg — game-scale readability (shown 2× nearest)
- mock-grid.jpg — squad + Slimer on 2:1 iso tile grid
- raw/ — magenta generation sheets (incl. rejected eye-level Venkman take + Slimer take 2)

## Honest flaws
- NW vs NE backs are very similar for every character (subtle turn difference) — readable as "away" but left/right distinction is weak; may need stronger body turn or Fo-side flip+wand-hand compromise.
- Spengler SE holds wand in left hand (others right); Spengler slightly less compressed/taller legs.
- Slimer elevation weaker than busters (take 1 chosen for clean identity; take 2 steeper but dark tail spots — in raw/).
- Wand still large-ish; hose connection not always visible front views; Stantz SW left glove partly hidden, SE bare fingertips under glove.
- Proportions stockier than straight-on Option B (foreshortening) — intentional for iso, Steve to judge.

## Fix pass Dec 18, 2026 (Steve dailies notes; angle/art approved)
- **Handedness lock:** Venkman, Spengler, Zeddemore right-handed; **Ray Stantz left-handed** (Steve: "Don't know why. It just makes sense."). Wand held one-handed only in all facings, free hand visible. Spengler SE left-hand error fixed.
- **Back distinction:** NW vs NE now read by wand placement — right-handers: NW wand far-side/tucked behind pack-leg with free hand visible screen-left, NE wand near-side clear screen-right; Stantz mirrored (NW wand clear screen-left, NE tucked, free right hand screen-right).
- **Slimer:** SE/NE are mirrored variants so tail curl/arm side reverses vs SW/NW.
- **Grounding/shadow spec:** baked tight elliptical contact shadow directly under boots (dark core + soft falloff, centered on baseline y=494, no offset), feet planted on baseline. Slimer shadow softer/smaller under tail (he floats slightly). Mock grid rebuilt to prove planted read.
- Raw fix sheets in raw-fix2/; pre-fix set backed up in backup-pre-fix2/.
- Remaining flaws: Venkman SW free hand rests near wand (reads one-handed grip but close); wand still large-ish; hose connection not always visible; Slimer elevation weaker than busters; SE/NE Slimer are mirrors (intentional per Steve).

## Shadow rotation fix Dec 18, 2026 (Steve note: shadows made figures look floating)
- Old baked shadows were screen-horizontal ellipses. New contact shadow is an ellipse **rotated +26.565°** (long axis sloping down-right in screen space), parallel to the 2:1 tile-diamond edge and to the boot-to-boot stance line; −26.565° was tested and fought the stance. Sign convention: positive = clockwise in screen coords (y down).
- Busters: radii 96×44px, peak alpha 160, center (252,484), soft smoothstep falloff + 3.5px blur. Slimer: 80×36, peak 130, center (252,488), softer (he floats slightly).
- Old shadow stripped programmatically (pure-black, alpha<200, y>440) before re-baking; pre-fix sprites in backup-pre-shadow-rotation/. Contact sheet, mock grid, 96/64px proofs rebuilt; figures read planted on the grid, no double-shadow remnants, boots intact.
- Note: faint shadow tail is clipped by the 512 canvas bottom edge (baseline y=494 leaves little room); alpha there is near zero, not visible at game scale.

## Shadow fix round 3 Dec 18, 2026 (Steve annotated screenshot: shadow must extend under BOTH feet)
- Per-sprite contact shadow, not uniform: both boot contact points located per sprite (dark-component analysis + visual feet sheet), old shadow stripped, new shadow = soft capsule along boot-to-boot line (peak alpha 105, 46px falloff radius) + darker rotated elliptical contact patch under each boot (58×27px radii, peak alpha 170, long axis along boot-to-boot line, ~28–39° depending on facing/stance). Slimer: single soft shadow centered under tail tip.
- Pre-round-3 sprites in backup-pre-shadow-round3/. Contact sheet, mock grid, 96/64px proofs rebuilt; feet-region zooms verified shadow under both boots in all 16 buster facings.

## Shadow fix round 4 Dec 18, 2026 (Steve: shadows went to the side, didn't fill under foot, cut off at edges)
- **Canvas 512×640** (was 512×512). Figure position unchanged; extra 128px is footroom below. **Baseline y=494, anchor (0.5, 0.772)** — place anchor at tile center. Figure height still 440px.
- Old shadows stripped (near-black, alpha<200, y>400); pre-round-4 set in backup-pre-shadow-round4/.
- New per-boot contact shadow: rotated ellipse (72×38px radii, peak alpha 195, flatter profile) centered on each boot's **sole center** (14px above boot tip, heel-to-toe midpoint), long axis along boot-to-boot line in iso plane, sized larger than boot footprint with margin all around; soft capsule (peak 90) connecting boots. Slimer: single soft ellipse under tail.
- Verified: alpha = 0 on all four canvas borders for all 20 PNGs (no clipping); feet zooms (feet-zooms.jpg) all 16 facings show shadow surrounding both boots; mock grid + contact sheet + 96/64px proofs rebuilt.
