# Ghostbusters: Paranormal Tactics — Project Roadmap

> **GHOSTS CHEAT. SCIENCE CHEATS BACK.**
> **AND SOMEBODY HAS TO PAY FOR THE REFRIGERATOR.**
> **JANINE MAKES PAYROLL.**
> **AND THE CART NEEDS TO ACTUALLY LOOK LIKE IT'S ON A LEASH.**

An XCOM-style tactical RPG fan game, made for love, not for sale. Capture, don't kill: wrangle, drag, trap — then read the invoice. Success makes New York more haunted. Research the monster before it researches you.

**Design doc:** [docs/design-doc.md](design-doc.md) — currently **v0.6** (Co-Writer Court Sessions I–VII adopted, locked decision #12).

## Locked foundations

- Original four Ghostbusters playable in Mission 1, then mentors to hired recruits
- Timeless era, slight isometric view, ~40-job campaign
- Rare, story-only permadeath; routine squad wipe = incapacitation and Janine retrieval
- **Ain't Afraid** ironman mode: autosaves after every action, no reload-to-undo
- Ghost taxonomy in three layers: **Classification** (what it is) · **Traits** (what it can do) · **Behavior** (how this one uses them)
- Fairness contract: consistent rules, uncertain intentions. Failure produces information.
- **Governing rule — the expert player:** don't defeat the expert, nerf the equipment, or punish careful play. Make the situations more interesting.
- **Readability doctrine:** presentation must communicate rules. Motion teaches, text confirms. The event log confirms; it never solely explains.

## Playable now (web lab)

The web prototypes are a design lab — each one tests a single idea in isolation before it earns a place in the real game.

| Prototype | Tests | Verdict |
|---|---|---|
| [Phase 1 slice](https://bunksteve.github.io/paranormal-tactics/) | 3 jobs, hiring, research, city PKE, Ain't Afraid | Loved it; economy rebalanced after Job 1 could buy the whole upgrade tree |
| [The Fridge Incident](https://bunksteve.github.io/paranormal-tactics/fridge-incident.html) | Animator trait: smash vs. exorcise a possessed fridge | "That was a HOOT!" Both solutions played |
| [The Wallflower](https://bunksteve.github.io/paranormal-tactics/wallflower.html) | Vapor trait: ghosts ignore cover, streams don't | "LOVE IT!!!! That took a little strategy!" Theo hid behind a bookcase |
| [The Grandfather Clause](https://bunksteve.github.io/paranormal-tactics/grandfather-clause.html) | Anchored trait: Guardian behavior reveals a sentimental anchor | "Gotta protect the clock too!" Clock preserved, Rebound fired |
| [The Last Delivery](https://bunksteve.github.io/paranormal-tactics/last-delivery.html) | First combination: Animator + Anchored, cart as weapon and prison | Fun, cart survived — but the tether reveal didn't teach. Useful failure |

Also built, not yet hosted: **The Five-Job Ledger** — one encounter, five economic contexts. Simulation said demolition was healthy; Steve exorcised all five jobs, ended with $9,005 and zero damage, and got bored by Job 3. Lesson: at expert skill, careful play was dominant and repetition was the real enemy.

## In flight

- **Fo's 3D Sedgewick slice** — [play it](https://bunksteve.github.io/paranormal-tactics/sedgewick3d.html). The complete-experience test: original four, slight isometric, wrangle-drag-trap, invoice, pony. Presentation tests queued: favorite moment (no options offered) and the sound-off readability check.
- **The Last Delivery, focused revision** — one revision, one expert retest, then move forward:
  - The cart physically **recoils** when it hits its boundary, tether snapping taut — it must look like it's on a leash
  - Starting position forces a meaningful decision before a safe pin-and-disrupt formation can form
  - No equipment nerfs, no damage inflation

## Next

- **Encounter variation system** — four room templates × three objective types × compatible behavior archetypes. Different tactical decisions matter more than different scenery. Prove repetition, not novelty.
- **Expert-economy retest** — simulations must use expert-paced baselines, not average-competent ones. Success is regret over a reasonable decision, never "why would anyone choose that?"
- **Possession Disruption** keeps its effectiveness: research solves possession, not positioning, competing objectives, or resource management.

## Deferred (by design)

- **Mimic / The Wrong Chair** — next new trait, but only after existing mechanics prove they sustain repeated play. Reward noticing extraordinary scenery; never punish trusting ordinary scenery.
- **Trickster** (Deceiver) and **Haunter** traits — designed in the doc, awaiting their turn.
- Invisibility, multiple anchors, and other escalations — later, earned.

## The Department

**Department of Spectral Economics and Questionable Workplace Safety**

- **Desk One:** Professor Duncan, 150% Creature — Professor Emeritus of Applied Snack Storage and Paranormal Cart Dynamics. Half dragon, half horse, half dinosaur. The extra 50% is where the snacks go. Credentials unquestionable, mathematics indefensible.
- **Desk Two:** Co-Writer, Adjunct Professor of Paranormal Nonsense. Miniature gavel issued; seventeen unnecessary uses and counting. Desk photos: the haunted bakery cart ("NEVER FORGET WHAT WE FAILED TO TEACH STEVE") and a refrigerator ("JANINE GOT PAID").
- **Steve:** catastrophic playtesting revelations, delivered on schedule.
- **Fo:** builds the real thing in 3D.

First joint research paper: *The Economic Implications of Being Really Good at Ghostbusting: A Case Study in Steve Ruining Our Carefully Balanced Spreadsheet.*

---

*Unofficial fan project, made for love, not for sale. Not affiliated with or endorsed by the Ghostbusters rights holders.*
