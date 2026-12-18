# Sedgewick keyframe set (2026-12-18)

Made by Duncan at Steve's approval for Fo's 2D-first Sedgewick rebuild. Option B painterly style, matching `../sprites-option-b/` and `../sedgewick-assets-round2/`. Original-ish fan art, no ripped assets, **no beams baked in** — proton streams are Fo's swirly particle assets.

## Files (28 sprites, all 512×512 transparent PNG)

Per buster (`venkman`, `stantz`, `spengler`, `zeddemore`):
- `{name}-walk-a.png` / `{name}-walk-b.png` — opposite walk strides, wand low
- `{name}-fire.png` — braced, wand raised/aimed forward-right, no beam
- `{name}-wrangle.png` — leaning back, both hands gripping wand, straining, no beam
- `{name}-slimed.png` — head-to-toe green slime, disgusted stagger
- `{name}-down.png` — incapacitated on ground, pack visible, wand dropped beside

Plus:
- `slimer-wrangled.png` — stretched/distorted, panicked, no beam
- `slimer-trapped-suck.png` — elongated spiraling down into vortex tail
- `trap-closed.png` / `trap-open.png` — hazard stripes, indicator lights, cable; open trap glows warm from inside

Review: `contact-sheet.jpg` (all 28 labeled), `proof-96px.jpg`, `proof-64px.jpg` (game-scale readability on light board). `manifest.json` has source bounding boxes. `raw/` holds the generated pose sheets.

## Anchor / usage notes

- Every sprite is on a 512×512 canvas with a **consistent baseline at y=494** (feet / body bottom / trap base) and horizontal center x=256. Use anchor (0.5, 0.965) and all poses swap without jumping.
- Standing poses normalized to ~460px tall on-canvas; `down` poses normalized by width (~472px wide) so they occupy a full tile footprint; Slimer/trap fit within ~440px.
- Soft elliptical shadow baked in at the baseline, consistent with the Option B sprite treatment. Say the word if Fo wants shadow-free versions — the raw sheets allow re-slicing.
- Facing is front-right 3/4 for all busters; flip horizontally for front-left.
- Wand tip in `fire`/`wrangle` points right-of-center at roughly (0.72, 0.38) of canvas — a starting guess for beam emitter placement; Fo should eyeball per character.

## Verification

- Transparency checked programmatically: corners alpha 0, 63–84% fully transparent pixels per file.
- Identities consistent with reference squad (Venkman smirk/rolled sleeves, Stantz goggles, Spengler glasses/slim, Zeddemore heavy armor) — checked on contact sheet.
- Poses readable at 96px and 64px (see proofs); slimed/wrangle/down silhouettes distinct at 64px.
- No baked beams, text, logos, or watermarks in any sprite.

## Honest weak spots

1. **Walk cycle is subtle.** Walk-a vs walk-b differ mainly in leg position; arms/wand barely move. Fine as a 2-frame shuffle with a bob, weak as a full stride cycle. A mid-stride passing frame would help if Fo wants 3–4 frames.
2. **Venkman-slimed identity.** Under the slime he reads slightly Stantz-like (headgear hint). At game scale the slime dominates and it passes; at full res it's the weakest identity match.
3. **Down poses sit small** relative to standing height (width-normalized). Intentional for tile footprint, but Fo may want them scaled up ~15% in-engine.
4. **Trap-closed is dark** — near-black box reads great on the light parquet, murky on dark backgrounds. Indicator lights and hazard stripes carry it.
5. First generated fire column had identity shift (Venkman missing); discarded and regenerated as a dedicated fire sheet — the shipped `*-fire.png` files are from the corrected sheet.

## Fix pass (2026-12-18, Steve spotted missing parts)

Steve was right: in the first set the neutrino wands floated detached from hands (walk wands hovered at feet, fire/wrangle wands hung in air with gaps, down wands floated), and dark gear had been eaten by flood-keying off the dark-navy sheet background.

Regenerated on a bright magenta screen with explicit grip/hose instructions and re-keyed: all `walk-a/b`, `fire`, `wrangle`, `down` for all four busters, plus `venkman-slimed` (identity now clear: smirk, swept hair, rolled sleeves, no goggles). Wands are gripped in both hands (fire/wrangle) or right hand at side (walk), hose connects wand to pack, down wands touch the outstretched hand. `trap-closed` shadow-lifted for rim/detail. Down poses now fill ~496px width. Same 512×512 canvas, baseline y=494, anchor (0.5, 0.965). Raw fix sheets in `raw-fix/`.

Remaining honest flaws: walk-a vs walk-b stride difference is still modest (leg/foot placement differs, arm swing subtle — shuffle+bob, not a full stride); fire poses read narrower than wrangle; trap-closed still dark on dark backgrounds though rim/stripes now carry; tiny debris specks cleaned programmatically. Verified visually on rebuilt contact sheet + 96px proof and full-res spot checks; alpha corners 0, 58–84% transparent.
