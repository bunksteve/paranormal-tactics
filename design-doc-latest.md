# GHOSTBUSTERS: PARANORMAL TACTICS
## Design Document v0.6 — December 17, 2026 (Steve's decisions locked)

**v0.6 changelog (Dec 17, 2026):** Steve adopted Co-Writer Court Sessions
V ("The Business of Busting Ghosts"), VI (Final Closing Statement), and VII
(the cart ruling) after the Five-Job Ledger and The Last Delivery playtests:
the expert-player governing principle (§1), presentation-readability
doctrine (§3.7), combination missions and the Animator+Anchored radius
interaction (§5.2, §10), Possession Disruption's preserved effectiveness
(§6.2), the Five-Job Ledger as built and tested with Pass A/Pass B results
(§8.4), the repetition/variation system (§10), Mimic/The Wrong Chair
recorded as deferred design (§5.2), and The Last Delivery prototype record
with Session VII's focused-revision ruling (§10, §13). Fo's Sedgewick
first-level spec is unchanged (original four, slight isometric,
wrangle-drag-trap, invoice, pony). Note on Fo's build state: the
`sedgewick.html` that landed in the repo was, per Steve's screenshot, the
prototype slightly bigger — not the fancy presentation slice. Fo said she
would start an actual 3D version at 8pm Dec 17, 2026; the Session V
presentation tests (§3.7) are queued for that real slice, not spent on a
scaled-up prototype.

**v0.5 changelog (Dec 17, 2026):** Steve adopted Co-Writer Court Session IV
("The Things We Leave Behind") after playtesting The Grandfather Clause:
finalized Anchored rules — Guardian interposition, investigate-first play,
controlled severance with starting equipment, destroy-vs-preserve priced in
client emotion, Rebound only as an avoidable fallback (§5, §5.2) — Phase-Lock
resistance that reduces control without erasing it (§6.2), Stalker support
readability and the hesitation tell (§5), the Five-Job Ledger campaign-economy
test and varied client incentives (§8.4), and The Grandfather Clause prototype
record (§10, §13). All three scope-order prototypes (Animator, Vapor,
Anchored) are now built, playtested, and hosted. Fo's Sedgewick first-level
spec is unchanged.

**v0.4 changelog (Dec 17, 2026):** Steve adopted Co-Writer Court Session III
("The Phantom, the Debrief, and the Price of Knowing") after playtesting The
Wallflower: Vapor phasing/manifestation rules and pack heat as a tactical
currency (§3.1, §5.2), Janine's debrief knowledge levels and routine-wipe
consequences (§5.3, §9, §9.1), research showcase tech — Possession
Disruption, Phase-Lock Stream, Resonance Severance (§6.2) — six behavior
archetypes (§5), and The Wallflower prototype record (§10, §13).

**v0.3 changelog (Dec 17, 2026):** Steve adopted the Co-Writer Court package
from "Ghosts Don't Respect the Grid" (Co-Writer / Microsoft Copilot, critiqued
by Duncan): the two-sentence thesis (§1), Classification/Traits/Behavior
layering (§5), the six-point fairness contract (§3.6), complexity budget and
tactical event log (§3.6), Animator → Vapor → Anchored scope order (§5.2,
§13), failure-produces-information (§5.3, §9.1), and The Fridge Incident
prototype spec (§10, §13).

*A turn-based tactical RPG in the XCOM mold, set in the Ghostbusters universe.
Personal fan game for Steve only. Not for sale, not for distribution.*

> "We came, we saw, we kicked its—" — well. You know.

---

## 0. A Note on Assets & Rights (read first, fren)

This is a private fan game, built for love and played on Steve's phone and PC.
Per Steve (Dec 17, 2026): "Fan game for me only. Not selling it. So feel free
to use whatever assets are handy."

Design stance:
- **Names, lore, ghost classes, equipment, locations** — used freely; this doc
  is steeped in franchise canon (films, The Real Ghostbusters, IDW comics,
  Ghostbusters: The Video Game 2009, Tobin's Spirit Guide).
- **Art** — default is *original art in our EC-ink hybrid style* (the Zombie
  Smash look: chunky ink outlines, crosshatch, halftone, sickly orange/green).
  This keeps the game feeling like *ours*, avoids melted likenesses of actors,
  and means if Steve ever wants to show it off publicly, nothing needs ripping
  out. Where a handy reference image helps nail a silhouette (a trap, a pack,
  Stay Puft's proportions), we use it as *reference*, then draw our own.
- **Audio** — synthesized/original. No film score, no Ray Parker Jr. (A
  beep-beep-spirit original jingle, like the Morning Dump theme, is fair game.)
- **Fallback rule:** every system below works with renamed originals
  ("Paranormal Eliminators," "Class V free-roamer," etc.) if that ever matters.

---

## 1. Vision

**You run a small, broke, brilliant paranormal elimination business in New York
City. Every job pays the bills and makes the city weirder.**

XCOM's genius is the tension between the tactical layer (squad, grid, cover,
permanent consequences) and the strategic layer (base, research, a world map
sliding toward doom). Ghostbusters maps onto that skeleton almost eerily well:

| XCOM | Ghostbusters Tactics |
|---|---|
| Squad of soldiers | Squad of busters (start: 3, grow to 5–6) |
| Aliens | Ghosts, Class I–VII |
| Kill the enemy | **Wrangle → drag → trap** (capture, not kill) |
| Cover & overwatch | Furniture, doorways, "hold the stream ready" |
| Base building | The firehouse (Hook & Ladder No. 8) |
| Research & engineering | Egon's lab: gear + ghost weaknesses |
| Council funding | Job fees, city contract, reputation |
| Avatar Project doom clock | **PKE Surge / City Panic** |
| Permadeath | Possession, burnout, quitting, injury (see §9) |
| Geoscape | NYC borough map, Ecto-1 dispatch |

### Design Pillars

1. **Capture, don't kill.** The core verb is a three-beat dance — weaken with
   streams, drag the ghost where you want it, spring the trap. Positioning
   *the enemy* is the game. No other tactics game does this.
2. **A business, not an army.** Money is oxygen. Fees, damage bills, payroll,
   containment upkeep. The funniest and tensest decisions are financial:
   "Can we afford to cross the streams in a china shop?"
3. **Success makes it worse.** Steve's core idea, and the campaign engine:
   every bust raises ambient PKE, containment pressure, and public attention.
   The city escalates *because* you're winning. (§7)
4. **Research the monster.** Tobin's Spirit Guide is a real system: scan,
   identify, learn the weakness, exploit it next time. Knowledge is loot.
5. **Comedy with stakes.** Slime is funny until it costs you an action point
   on the turn the Class VI charges. Tone: blue-collar exterminators vs. gods.
6. **Ghosts cheat. Science cheats back. And somebody has to pay for the
   refrigerator.** (Adopted v0.3, Co-Writer Court.) Each ghost family
   violates a different tactical rule — walls, objects, scenery, the map,
   information, damage. Research doesn't just make the busters stronger; it
   teaches them which rule is being broken and hands them a priced, imperfect
   way to break it back. The supernatural breaks the rules, the Ghostbusters
   figure out how to beat it, and the accountant makes sure nobody forgets
   what it cost. Adopted codas (v0.6, Sessions V–VII): **AND JANINE HAS TO
   MAKE PAYROLL ON FRIDAY** (winning the encounter ≠ running a successful
   business) and **AND THE CART NEEDS TO ACTUALLY LOOK LIKE IT'S ON A
   LEASH** (a rule the player cannot see is a rule the player cannot use).

### The Fantasy in One Sentence
Four tired people in jumpsuits, armed with unlicensed nuclear accelerators,
arguing about the invoice while a god manifests over Central Park West.

### Governing Rule: The Expert Player (adopted v0.6, Session VI)

**We don't need to defeat the expert player. We need to give the expert
player something worth being an expert at.** When Steve masters a system —
and he will; the Ledger proved it (§8.4) — the wrong responses are to nerf
equipment, arbitrarily strengthen enemies, or make careful decisions less
rewarding. The right response is to make the *situations* more interesting:
interacting traits (§5.2), competing objectives, positioning problems that
research doesn't solve (§6.2), and encounter variation that changes the
decisions, not just the scenery (§10). Steve getting good at being a
Ghostbuster is the goal, not a balance failure. Stale-by-Job-3 is a mastery
signal; answer it with better problems, never with punishment for skill.

---

## 2. Core Loops

### 2.1 The Tactical Loop (per mission, 10–20 min)
Encounter → Observe → Identify → Adapt → Capture → Research → Counter.
In mission terms: scout (PKE) → identify ghost(s) → position traps →
wrangle & drag → spring traps → mop up / escape → invoice screen
(fees − damage = payday). Players don't simply become stronger; they become
better ghost hunters.

### 2.2 The Firehouse Loop (between jobs, 3–5 min)
Collect fees → pay bills → research (gear or ghost lore) → build/upgrade →
hire/train/rest busters → pick next job from the board → dispatch Ecto-1.

### 2.3 The City Loop (campaign, ~40 jobs — EPIC, locked)
Bust ghosts → PKE Surge rises → hauntings get stronger, stranger, more
frequent → better jobs unlock, worse things wake up → containment fills →
story beats fire (Peck, Vigo, Shandor, Gozer-tier finale).

### 2.4 Session Shape
One job + one firehouse visit = a perfect work-break session on the phone.
Autosave between every phase (see §9.1 "Ain't Afraid" mode for the hardcore
variant). No mission should demand more than ~20 minutes.

---

## 3. Tactical Missions — Building on the Prototype

The existing toy slice, **Proton & Trap**
(`workspace/proactivity/2026-12-17-ghost-tactics-prototype/proton-and-trap-prototype.html`),
already proves the loop: 11×8 library grid, 3 busters, 2 AP each, move 4
tiles/AP, proton stream range 5 with line-of-sight, stream drains 25 stamina
and **drags the ghost 1 tile toward the shooter**, crossed-stream bonus,
deployable traps, spring at ≤50 stamina, ghost AI hunts nearest buster and
slimes anyone adjacent (−1 AP), stamina regen if left unwrangled.

The full game keeps all of that and adds:

### 3.1 Grid, Movement, Cover
- Maps 12×10 to 20×16, multi-room interiors (hotel ballroom, library stacks,
  subway platform, museum hall, apartment, warehouse, rooftop).
- 2 AP per buster (XCOM-style): Move (4 tiles) + Action, or double-move.
- **Cover:** furniture/walls block streams and ghost charges; half-cover
  (desks, pews) reduces slime/charge hit chance. Ghosts ignore *some* cover
  by phasing — which ghosts can phase is a research discovery.
- Doors cost 1 tile to open; some ghosts lock them. Elevators/stairs = teleporter
  tiles between floors on big maps.
- **Overwatch = "Stream Ready":** commit an action to hold a stream; a ghost
  that manifests (or enters range/LOS) gets intercepted — drained, and its
  attack interrupted. Essential vs. fast Class VIs and Vapors (§5.2). A
  prepared stream still needs line of sight: **the ghost ignores cover, the
  proton stream does not.** That asymmetry is a core lesson of the game.
- **Pack heat (adopted v0.4):** streams and triggered Stream Ready build heat
  on the firing pack; venting costs an action; an overheated pack cannot
  stream until vented. Heat is the currency for controlling *time*
  (interception, aggression), while actions/positioning control *space*
  (repositioning, patience) — every Vapor encounter prices that choice.
  Recharge shows up on the invoice: science sends a small electricity bill.

### 3.2 The Wrangle System (the heart)
- Ghosts have **Stamina** (not HP). Streams drain it; at ≤50% the ghost is
  *wrangleable* — streams now drag it 1 tile (2 tiles with upgrades/research).
- **Drag direction matters:** each stream pulls toward its shooter, so squad
  geometry is a tug-of-war puzzle. Two streams from opposite sides = pin.
  Streams don't pull ghosts through matter: a drag into a wall or cabinet
  stops at the obstacle (adopted v0.4).
- **Crossing the streams:** two+ streams on one ghost in a round = bonus
  drain (prototype rule) BUT each crossed round adds **Instability**; at
  threshold, a random stream backlashes (buster knocked down, pack vented,
  furniture destroyed → damage bill). Egon's warning as a risk meter.
- **Slam:** a wrangled ghost can be slammed into walls/floor (2009 game) for
  big stamina loss + stun, at the cost of property damage. Funny every time.
- **Trap:** deploy (1 AP, adjacent tile), spring (1 AP, any buster with LOS)
  when ghost is on/adjacent and wrangleable. Capture chance = base 100% at
  ≤25% stamina, scaling down above that — greedy early springs can fail and
  the ghost breaks free enraged. Traps are single-use per mission until
  emptied at containment; you carry what you built.
- **Dispersal / exorcism:** corporeal/animated-object ghosts (possessed
  furniture, golems) can't be trapped inside their vessel. Two solutions,
  always: **smash the vessel** (fast, property damage on the invoice, ghost
  expelled) or **exorcise it** (hold a controlled stream a full round while
  it fights back; vessel survives, client stays happy, ghost expelled).
  Either way the expelled ghost still has to be wrangled and trapped —
  capture, don't kill, preserved. Exorcism must work solo; a second buster
  assisting makes it safer/faster, never mandatory.

### 3.3 Buster Health & Status
Busters don't die to ghosts easily — they get **slimed** (−1 AP), **knocked
down** (lose next move), **possessed** (ghost controls them; slime blower or
a teammate's stream breaks it), **terrified** (must move away), **burned out**
(campaign-level fatigue). True death is rare and story-gated; the real
permanent losses are quitting, injury layoffs, and possession scars (§9).

### 3.4 Property Damage — the Invoice
Every stream that misses, slams, or crosses badly breaks things, and the game
*tallies it live* (the 2009 game did this and it was genius). End-of-mission
invoice: **Fee + bonuses − damage − expenses = payday.** Sometimes the right
tactical call is the expensive one. Sometimes Peter talks the client up.

### 3.5 Civilians & Clients
Clients/bystanders on map: keep them unslimed and unpossessed for reputation
bonuses. A possessed client is a mission complication, not a fail — exorcise
with positive slime. The client watching you destroy their ballroom has
*opinions*, shown as a little mood meter that feeds the invoice negotiation.

### 3.6 The Fairness Contract & Complexity Budget (adopted v0.3)

Ghosts cheat; cheating is only fun if it's learnable. Every rule-breaking
ghost obeys the contract (Co-Writer Court, Dec 17, 2026):

1. **Telegraph before punishment.** Every dangerous supernatural ability
   provides an observable warning. The fridge rattles before it charges.
   First encounters teach.
2. **Consistent rules, uncertain intentions.** Abilities follow
   understandable limitations (a Phantom must manifest before attacking);
   tactical choices vary (whom it attacks is its own business). Understand
   the rules without knowing exactly what happens next.
3. **Counterplay exists before research.** Research improves efficiency,
   reliability, and safety; it never creates the only possible solution.
4. **Equipment has multiple applications.** Broad tools, alternate firing
   modes, and tactical combinations over one gadget per enemy. Counters fold
   into Egon's lab branches (§6.2) as pack modes and loadout choices.
5. **Science sends a bill — and sometimes saves money.** Every tactical
   advantage carries an opportunity cost (money, time, damage, risk, a
   loadout slot), but research must occasionally yield a genuinely superior
   solution. The cost was paid in observation, capture, and lab time;
   progress must feel like progress, not a treadmill.
6. **Failure should produce information.** A surprising ghost teaches
   something: observations enter Tobin's Spirit Guide even on a failed job
   (§5.3). Costly mistakes create tension; unknowable mistakes create
   resentment. The game punishes bad decisions, never undisclosed mechanics.

**Information integrity:** deception lives in the battlefield, never in the
accounting. Tricksters may falsify PKE signatures; health, action points,
trap status, and equipment functionality always tell the truth. Inspecting
already-visible information is free; active PKE scanning is the paid action
that keeps the Scientist's teeth sharp.

**Complexity budget:** early game, one unfamiliar supernatural trait per
encounter (other enemies use understood behaviors); midgame, two interacting
traits (ideally one familiar, one new); late game, up to three — each
encountered individually first. Never more than two independently escalating
supernatural problems at once. The number of simultaneous *rule changes*
matters more than the number of enemies.

**Tactical event log:** a compact running log explains cause and effect —
"Refrigerator animated." "Phantom manifested." "Spectral anchor detected."
Complexity comes from tactical interactions, not invisible rules.

### 3.7 Presentation Readability Doctrine (adopted v0.6, Session V)

Presentation must communicate rules, not merely atmosphere — beautiful
presentation can conceal bad readability. This doctrine binds Fo's
Sedgewick slice *and* the web lab equally. Five categories:

1. **Supernatural readability:** anticipation, movement, manifestation
   states, vulnerability windows, and cause/effect must read without the
   event log. The log confirms understanding; it never solely explains.
2. **Tactical readability:** movement tiles, firing lanes, blocked shots,
   trap placement, stamina, heat, and danger areas stay legible; art never
   obscures grid truth.
3. **Physicality:** streams feel powerful, traps satisfying, ghosts
   resistant, drag a struggle. Watch the first wrangle-trap: does the
   player celebrate a capture, or merely register a disappearance?
4. **Comedy through consequences:** destruction is seen first, then the
   damage tally lands. Timing rule: destruction before bill — Janine ruins
   it second.
5. **Ghostbusters identity:** improvised science, dangerous phenomena,
   blue-collar teamwork, chaotic containment, financial irresponsibility,
   comedy under pressure. Not "X-COM with translucent enemies."

**Tests:** after a slice, ask "What was your favorite moment?" with no
options offered — a polish-only answer means gameplay was overshadowed.
**Sound-off test:** mechanics must be understandable muted; sound
reinforces telegraphs, equipment, behavior, and captures, never solely
carries critical information. Animation is shortenable on repetition:
spectacle first, efficiency after.

**The STRAIN lesson (Session VII):** in The Last Delivery the radius reveal
fired as a text label — "STRAIN" — and Steve saw it without understanding
the cart was tethered. A label is not a lesson. Motion teaches; text
confirms. Compare Guardian interposition (§5), which explained itself with
no label at all. Any mechanic whose reveal is only a word popping up has
failed this doctrine, however correct its math.

---

## 4. Busters — Classes, Roles, Progression

**Squad structure (locked Dec 17, 2026): Mission 1 is the original four**
(Peter, Ray, Egon, Winston) as playable heroes — the Sedgewick-style debut.
**Every mission after that, the original four are mentors** and the player
fields **hired recruits**: mentors run research/training/invoice bonuses,
give radio advice mid-mission, and unlock mentor perks for recruits bonded
to them, but they no longer deploy (except rare story missions). Squad cap
grows 4 → 5 → 6 via firehouse upgrades (bunk room, Ecto seating). Roster
cap ~10 so injuries/fatigue force rotation, XCOM-style.

### 4.1 Roles (classes)
Roles are *jobs within the job*, unlocked by training, not rigid classes —
any buster can carry any gear, but perks make specialists sing.

| Role | Fantasy | Signature perks |
|---|---|---|
| **Wrangler** (Ray) | Stream specialist | +drag tiles, slam master, crossed-stream stability |
| **Trapper** (Winston) | Trap & positioning | Deploy trap as free action, bigger trap radius, carry +1 trap |
| **Scientist** (Egon) | PKE & research | Scan range+, identify weaknesses mid-mission, field repairs |
| **Face** (Peter) | Client & morale | Invoice bonuses, calm civilians, taunt ghosts (aggro pull) |
| **Slime Tech** (unlock) | Mood slime | Slime blower mastery, exorcism, slime tethers |
| **Rookie** | Blank slate | Cheap, fast learner, comic relief, "experimental equipment tester" |

The original four are Mission 1's playable heroes, then mentors (§4 intro).
Recruits are original characters (Steve can rename them). Each recruit picks
a mentor: Ray = Wrangler track, Winston = Trapper, Egon = Scientist,
Peter = Face. Mentor bond levels unlock paired perks and radio banter.

### 4.2 Stats & Progression
- **Stats:** Aim (stream hit), Muscle (drag/slam), Nerve (resist terror/
  possession), Brains (scan/research speed), Charm (invoice/civilians),
  Stamina (AP efficiency, fatigue resistance).
- **XP** from captures, scans, saves, and surviving. Level-ups pick 1 of 2–3
  perks (XCOM style) from role tree + a universal tree.
- **Bonds:** pairs who bust together gain synergy perks (crossed streams
  safer together; "he slimed me" rescue bonuses). Losing a bonded partner
  hurts morale.
- **Fatigue & morale:** back-to-back jobs tire busters (−Aim/Nerve); rest,
  pay raises, and wins restore. Unhappy busters quit — Janine will warn you.
- **Injuries:** knocked-out busters spend days in recovery; playing hurt
  risks worse. Payroll continues. Ouch.

### 4.3 Hiring
Recruit pool refreshes weekly: ex-cops, grad students, a haunted-house actor,
someone's cousin. Each has stats, a trait (e.g. "Afraid of libraries,"
"Former exterminator: +vs Class VI," "Believes everything: +Charm, −Nerve"),
and a salary demand. Winston's interview is the template: *"If there's a
steady paycheck in it, I'll believe anything you say."* Starting salary
reference: Winston was offered $11,500/yr in 1984 — our economy scales from
there (§6). **Era is timeless (locked):** 1984-flavored dollars and tech,
no fixed year; phones/laptops may appear as jokes, never as plot.

---

## 5. Ghosts — Taxonomy as Enemy Design

Ghost classification follows Tobin's Spirit Guide / the CDI system
(Classification–Description–Intensity) from the RPG and IDW comics: seven
classes, where class describes *what kind of thing it is* (identity, form,
grip on reality), not just raw power — a clever Class IV can outplay a
stronger number. Games have stretched to Class 8–9 for extremes; we keep
I–VII and let Intensity (1–10) carry the power scaling. Descriptive tags
(Free-Roaming, Anchored, Repeater, Animator, Vapor, Caustic, Possessor)
become mechanical traits.

**Three layers (adopted v0.3):** *Classification* = what the entity is
(Tobin I–VII). *Traits* = what supernatural capabilities it possesses.
*Behavior* = how this individual uses those capabilities in this encounter —
one Animator aggressively throws furniture, another quietly repositions
objects to isolate squad members. Same capability, different tactical
personality: enemy variety without multiplying systems. Once witnessed, a
behavior becomes a named archetype in Tobin's Guide ("Animator —
Aggressive"), so uncertain intentions never read as arbitrary AI. The
Co-Writer families (Phantom, Poltergeist, Mimic, Haunter, Trickster, Anchor)
are design shorthand for rule-breaking trait/behavior combos, not
replacement lore.

**Behavior archetypes (adopted v0.4):** names describe observable behavior,
not AI personality, and are *earned* through observation — the Guide shows
UNKNOWN BEHAVIOR until the defining action is witnessed ("VAPOR — FLANKER
OBSERVED"), then records the archetype. Each has one readable tell,
recognizable without opening the Guide (the Guide confirms understanding; it
isn't required to interpret a warning), and pairs share systems rather than
multiplying combat engines:

- **Animator — Charger:** possesses an object and charges it at a buster.
  Tell: the object rattles and rotates toward its target; telegraphed path
  (the fridge).
- **Animator — Hurler:** weaponizes loose objects as projectiles. Tell: an
  object rises and points at its target; visible trajectory; cover matters.
- **Vapor — Flanker:** phases through barriers to approach exposed targets.
  Tell: translucent silhouette through an obstacle, manifesting beside a
  buster (The Wallflower).
- **Vapor — Stalker:** shadows isolated busters and manifests when they're
  vulnerable. Tell: a persistent disturbance tracking one squad member;
  regrouping within support range is the counter. Same phase/manifest
  systems as Flanker — different target selection, not a new system.
  **Readability (adopted v0.5):** support is shown contextually, never as
  permanent circles (phone clutter). A buster is *supported* when an ally is
  within 3 traversable tiles — path distance, not geometry through walls.
  On selection, supported allies get a subtle outline, an unsupported buster
  gets an isolation warning, and a faint radius overlay appears; when a
  Stalker targets someone, the disturbance follows them, the isolation
  warning pulses, and the threatened area shows before manifestation. The
  best tell: the disturbance visibly hesitates, diminishes, or withdraws
  when its target regains support — the player sees their own action change
  enemy behavior. Support reduces vulnerability; it never grants immunity,
  and must never reward a permanent deathball.
- **Anchored — Guardian:** defends its anchor object. Tell: deterministic
  interposition — when a buster approaches the protected object, the ghost
  steps onto the tile between buster and object, without attacking, and
  adjusts when the buster repositions. Protective positioning reveals the
  anchor; no quest marker, highlight, or arrow ever does (adopted v0.5).
- **Anchored — Rebound:** reconstitutes near its anchor after first collapse
  — but only as a fallback (adopted v0.5, §5.2): if the ghost is weakened
  before its anchor is identified or neutralized. Investigating first avoids
  Rebound entirely. Tell: visible spectral tether to the anchor; one
  reconstitution maximum, and the objective changes the moment the tether
  shows.

### 5.1 The Seven Classes as Enemy Archetypes

| Class | Nature | Tactical role | Example |
|---|---|---|---|
| **I** | Undeveloped echo: lights, voices, cold spots | Tutorial fodder; reveals itself via PKE; 1 stream + trap | Spectral lights, subway specters |
| **II** | Incomplete form; possesses objects briefly | Animator: haunts furniture that attacks; destroy vessel or exorcise | Haunted toaster, possessed paintings |
| **III** | Humanoid, anonymous, purposeful | Standard infantry ghost; phases through furniture | Jogger ghost, subway driver |
| **IV** | Human form, knows who it was, remembers | **Named hauntings with a story**; research its life to find the weakness (unfinished business, anchor object) | The Librarian (Eleanor Twitty), Pappy Sargassi |
| **V** | Fully-formed manifestation of emotion/PKE; often non-human, slimy | Bruiser/chaos agent; slimes, eats, phases; high stamina | Slimer (Class 5 free-roamer), Onionhead |
| **VI** | Animal-form, instinct-driven | Fast charger/flanker; pack tactics; can't be reasoned with, hard to drag | Terror dogs (Zuul/Vinz Clortho), ghost shark, hellhounds |
| **VII** | Godlike: deities, demons, metaspectres | Boss encounters; multi-phase; cannot simply be trapped — weaken, banish, or contain via story device | Gozer, Vigo, Samhain, Idulnas, Garraka-tier |

### 5.2 Trait System (Description tags → mechanics)
- **Free-Roaming:** moves anywhere; **Anchored:** bound to a room/object
  (full rules below).
- **Repeater:** returns on a cycle (every N rounds / nightly) until its
  source is disabled — a mission timer with teeth.
- **Animator:** possesses objects → animated-object enemies spawn.
- **Possessor:** can possess busters/civilians; slime is the cure.
- **Caustic:** black-slime aura; damages gear, corrodes traps.
- **Vapor (rules adopted v0.4):** while *phased*, passes through walls and
  furniture but cannot attack, be wrangled, or be trapped; leaves a visible
  spectral disturbance (PKE scan pinpoints it, never required to survive).
  Must *manifest* before attacking — manifestation is telegraphed (brightening
  silhouette, distortion, threatened tiles) and grants a full player response
  window: reposition (control space) or Stream Ready intercept (control time,
  paid in pack heat, §3.1). While manifested it is vulnerable to ordinary
  streams; it can never attack and vanish without a response window. Streams
  do not phase — no line of sight, no shot, and the game says so honestly
  instead of silently disabling the button. Invisibility is a *later* Vapor
  escalation (PKE goggles reveal), never combined with a first phasing
  encounter: one new supernatural rule per introduction.
- **Composite:** builds a golem body from nearby objects (2009 game);
  slam it apart.
- **Focused:** bound to where it died; kiting it out is impossible, bring
  the trap to it.
- **Disguised** *(deferred — adopted as deferred design v0.6, Session V)*:
  Mimic — hides as an eligible environmental object with a readable
  inconsistency. Limited object pool, capped harmless anomalies that
  resolve fast; never a scan-everything tax. First-prototype spec on
  record, **The Wrong Chair**: a waiting room (three chairs, reception
  desk, potted plant, wall clock) with one chair facing the wall; it
  shifts, returns with changed orientation and ectoplasm beneath; a
  careless approach triggers a telegraphed transformation with a response
  window, then DISGUISED TRAIT OBSERVED. Philosophy: don't punish trusting
  ordinary scenery — reward noticing extraordinary scenery. Six fairness
  restrictions: no untelegraphed first attack; limited eligible object
  category; multiple consistent clues (movement, residue, orientation);
  one harmless anomaly maximum in the prototype; scanning optional
  (observation suggests, scanning confirms); curiosity is not a tax. The
  question must be "What is wrong with that chair?" — never "Which of
  twenty chairs contains the monster?" Investigation, not pixel hunting.
  **Deferred until repetition is proven** (§10): the Wrong Chair is the
  next new trait, but only after existing mechanics sustain repeated
  play.
- **Deceiver** *(deferred)*: Trickster — false PKE signatures only; core UI
  stays truthful (§3.6). First encounter: one real ghost, one false
  signature, one reliable environmental clue, no extra layers.
- **Haunter** *(deferred)*: not a unit — a location-level system that
  manipulates rooms (sealed doors, hazards, visibility) from a discoverable
  focal point. Hard safety rules: a viable route always remains, barriers
  are temporary, the squad can never be permanently isolated, solvable with
  starting equipment, automated reachability testing after every
  environmental change (note for Fo).

**Scope order (adopted v0.3): Animator → Vapor → Anchored.** Animator
establishes personality (visible, funny, invoice-relevant); Vapor establishes
that ghosts differ from ordinary tactical enemies (positioning, line of
sight); Anchored establishes that busting requires understanding, not just
overpowering. Mimic/Trickster/Haunter are postponed as dedicated systems —
scripted tastes only until detection UI and player expectations are firm.
Anchored combines with Animator or Vapor, so this is not three separate
enemy architectures. All three scope-order prototypes are built, playtested,
and hosted (§10, Appendix B); Disguised/Deceiver/Haunter remain deferred.
**Combination order (adopted v0.6, Sessions V–VI):** the first two-trait
combination, Animator+Anchored (§5.2, §10), comes ahead of Mimic in
production order even though Mimic is the next new trait — proving that
mastered individual rules don't auto-solve their interaction matters more
than inventing the next rule.

**Anchored rules (finalized v0.5, Session IV + The Grandfather Clause
playtest):** observation becomes strategy. The Guardian's deterministic
interposition (§5) reveals what the ghost protects; approaching or PKE
scanning that object identifies it ("UNUSUAL RESONANCE DETECTED — POSSIBLE
ANCHOR IDENTIFIED," tether briefly visible) and changes the objective:
weakening alone may not suffice. While anchored, the ghost cannot be trapped
or dragged, and the game refuses honestly at no action cost ("It won't hold
— something is anchoring it") rather than silently disabling buttons.

Two solutions, always, mirroring the Fridge grammar (§3.2):
- **Destroy the anchor:** immediate severance, fastest capture — priced in
  client emotion, not just money. Anchor objects may be sentimental (a late
  husband's clock): destruction means property damage *plus* severe client
  dissatisfaction and reputation consequences. Irreplaceable is not an
  appliance with a bigger price tag.
- **Preserve the anchor:** controlled severance with starting equipment,
  pre-research — one buster channels at the anchor while a partner assists
  or distracts/suppresses the ghost, finishing in a round; solo severance
  works across rounds but is risky and interruptible if the channeler is
  hit. Same grammar as Fridge exorcism: teamwork safer, never mandatory.
  Costs actions, positioning, and exposure; satisfaction and reputation
  survive with the object. Resonance Severance (§6.2) later makes it
  faster and safer, never newly possible.

**Rebound is a fallback, never a gate:** it fires only if the ghost is
weakened to collapse before its anchor is identified or neutralized —
collapse → anchor strikes/flares → visible tether → one reconstitution →
"ANCHORED — REBOUND OBSERVED" → the encounter becomes
investigation/containment, not another damage cycle. Investigating first
avoids Rebound entirely; that avoidance is the reward for observation.
Capped at one reconstitution, ever; after the anchor is neutralized the
ghost stays weakened and containable. Never require repeating an identical
combat phase to prove the mechanic was understood.

**Combination missions (adopted v0.6, Sessions V–VII):** midgame encounters
pair two familiar traits so that each trait is the counter to the other —
the new decision is *use one rule to beat the other*, not merely survive
both. First combination: **Animator + Anchored**, where the possessed
object is also the anchor and the ghost cannot move beyond its anchoring
radius: the weapon is also the prison. Destroy = immediate severance at
heirloom cost; preserve = bait it to the radius edge and sever while a
partner distracts; manipulate = proton-push the object into bad ground it
cannot freely leave. One ghost, one object, one anchor, one room; no
additional enemies, equipment, or unfamiliar statuses in the first
combination. Restrictions inherited from both parents: telegraphed charges,
honest anchored refusals, one Rebound maximum. The radius must be
*visible in motion* — physical recoil at the boundary (§3.7, §10) — because
a mathematically tethered enemy that doesn't look yanked back teaches
nothing. Mastering Animator and Anchored separately must not automatically
solve their interaction; if the expert routine routes around the
interaction without noticing it, the encounter — not the player — has
failed.

### 5.3 Weaknesses & Research (Steve's "find weaknesses of specific ghosts")
Every ghost species has hidden traits revealed by:
1. **PKE scan in-mission** (Scientist action): reveals class, stamina,
   one trait. Risky: scanning takes an AP in range of the ghost.
2. **Capture + containment study:** contained ghosts can be studied in the
   firehouse lab → full Tobin's entry, weakness unlocked permanently.
3. **Lore research:** Class IVs have *personal* weaknesses — the Librarian
   hates noise in her stacks (streams near shelves enrage her; a quiet
   approach + her overdue book anchor weakens her), a drowned sailor fears
   dry land tiles, etc.
4. **Failure observations & Janine's debrief (adopted v0.3, ruled v0.4):**
   knowledge has three levels. **Witnessed:** a buster directly observes a
   behavior; if the squad survives it becomes a confirmed Guide observation.
   **Reconstructed:** total squad incapacitation — Janine recovers partial
   PKE telemetry from the equipment and records an *unconfirmed hypothesis*
   ("Unexplained PKE displacement near structural barrier. Possible Vapor
   behavior."). **Confirmed:** a later direct observation or capture upgrades
   the entry to actionable intelligence. Reconstruction never unlocks
   counters, completes entries, or grants capture rewards, and each behavior
   yields one first-time reconstruction only — no failure farming.
   *Failure provides clues. Success provides understanding.* Janine's debrief
   is a short flavor event ("Next time, try to bring the equipment back with
   you. Preferably while you're still wearing it.").

Weakness examples (mechanical, exploitable):
- Slimer-types: food bait tile lures them; positive slime slows them.
- Terror dogs: boson darts crack their stone skin; stasis stream pins them.
- Black-slime entities: only slime blower harms them (2009 canon).
- Possessors: PKE goggles show the tether; cut it with a stream.
- Samhain-type: light tiles weaken; fight him in a lit ballroom, not a crypt.
- Vigo-type: anchored to a painting; slime the painting, not the ghost.

### 5.4 Notable Entities Roster (campaign bestiary seed)
Slimer · The Librarian · Terror Dogs · Stay Puft Marshmallow Man (Destructor
form — giant multi-tile boss) · Vigo the Carpathian · Samhain · The
Scoleri Brothers (electric-chair ghosts, courtroom mission!) · Jogger Ghost ·
Spider Witch · Pappy Sargassi & the ghost shark · Phantom of the Opera ·
Granny Gross / Hard Hat Horror / X-Cop (Kenner Haunted Humans — possessed
civilians) · Idulnas · Gozer (finale). Plus originals in the same spirit:
the Subway Conductor, the Broadway Understudy, the Landlord of 55 CPW, etc.

---

## 6. Equipment & Research

### 6.1 Starting Kit (Steve: "a few proton packs and a ghost trap")
3 proton packs (Blast/Capture stream), 2 traps, 1 PKE meter, jumpsuits,
Ecto-1 (beat-up), containment unit (small, temperamental), Janine.

### 6.2 Research Tree (three branches, Egon's lab)
Research costs **money + time + ectoplasm/contained-ghost study**. One
project at a time early; lab upgrades add parallel slots.

**Research arc (adopted v0.3): Detection → Disruption → Containment/Control.**
Early game, equipment helps you understand what you're fighting; midgame, it
interferes with supernatural abilities; late game, it lets you rewrite the
tactical environment. Early, the ghosts control the rules; late, the
Ghostbusters rewrite them — while combined behaviors (§3.6 budget) keep
uncertainty alive. Per the fairness contract, counters are broad tools and
pack modes inside the three branches below, and researched solutions may be
genuinely superior — science sometimes saves money.

**Research showcase (adopted v0.4)** — one genuinely-superior counter per
scope-order trait, each a broad tool rather than a one-enemy gadget, each
occupying a secondary pack-mode/equipment slot, none mandatory (base
counterplay stays viable), none charging money per use (the price was
research, build time, and the slot):
- **Possession Disruption Mode** (Animator; Slime & Support / Proton Tech):
  expels a ghost from a possessed object without destroying the vessel —
  faster and safer than manual exorcism, preserves valuable property.
  **Effectiveness preserved (adopted v0.6, Session VI):** research solves
  the possession problem; it must not automatically solve positioning,
  competing objectives, or resource management. When disruption starts
  solving everything, the fix is never to nerf it — it is to add problems
  it doesn't solve (range/LOS/channel exposure while the vessel charges,
  a second objective, heat economics). Science cheats back; it doesn't
  solve the whole game.
- **Phase-Lock Stream** (Vapor; Proton Tech): a manifested ghost struck by
  it cannot phase on its next movement — temporarily convinced that walls
  exist. Costs extra pack heat; also interferes with other phasing movement.
  It must reward good positioning, not replace it. **Resistance (adopted
  v0.5): resistance reduces control, never erases it.** Starting tiers:
  Classes III–V lose one complete phase-movement opportunity; Class VI loses
  its next attempted phasing action (ordinary movement and other abilities
  remain); Class VII has a specific phase-dependent action interrupted
  (e.g. a focal-point teleport) while its other attacks function. Tiers
  ultimately key off Intensity, traits, and encounter rules, not Class
  alone — Class is nature, not power, and an intense Class IV may resist
  more than a weak Class VI. Anti-stunlock: after a successful Phase-Lock
  the entity gains temporary resistance to repeats until it completes a
  movement opportunity. The first successful use always does something
  meaningful to an eligible phase action: research creates opportunities,
  it does not delete boss mechanics.
- **Resonance Severance Mode** (Anchored; Capture & Containment + Slime &
  Support): a modified slime tether disconnects ghost from anchor, anchor
  intact — grandma's clock survives, client satisfaction included, faster
  and safer than starting-equipment severance (§5.2). Tether
  breaks if the buster is displaced or incapacitated; also weakens
  possession links and haunting focal points.

**Branch A — Proton Tech** (from the 2009 game's arsenal):
- Boson Darts (burst damage, overheats pack → vent action)
- Dark Matter Generator: Shock Blast (close-range cone vs. corporeal) +
  Stasis Stream (freeze/pin ghost 1 round)
- Meson Collider: long-range precision stream + Overload Pulse (AoE)
- Pack upgrades: heat sink (fewer vents), stream stabilizer (crossed-stream
  safety), capture-stream amplifier (+drag), neutrona wand Mk II (+Aim)

**Branch B — Capture & Containment:**
- Trap Mk II (bigger radius), Super Slammer Muon Trap (IDW; holds Class VI),
  Remote Trap (spring from anywhere), Trap Tether (drag trap with ghost)
- Containment Unit upgrades: capacity, shielding (less PKE bleed), study lab
- Ecto-1 upgrades: seating (squad size), mobile trap, PKE radar (job intel),
  siren (arrive with morale buff / civilians cleared)

**Branch C — Slime & Support:**
- Slime Blower (positive mood slime: exorcise, neutralize black slime,
  calm Class Vs), Slime Tether (2009: anchor ghost/object to a point),
  Slime Mines, Mood Slime research (Ghostbusters II river — late game)
- PKE Meter Mk II (scan through walls), Ecto-Goggles (see Vapor ghosts),
  Giga Meter (GBII; detects mood-slime entities), Tobin's Spirit Guide
  (digitized: auto-identify scanned species)
- Protective gear: slime-proof suits (−slime effects), insulated gloves
  (Scoleri-proof), ear protection (banshee-proof)

### 6.3 Gear as Loadout
Each buster carries: pack mode (1 primary + 1 secondary), 1 tool (trap /
PKE / goggles / medkit-equivalent "smelling salts"), 1 consumable (slime
canister, boson battery, bait). Pre-mission loadout screen = XCOM's best
ritual, Ghostbusters-flavored. Experimental gear can malfunction until
field-tested (the Rookie's whole job in 2009).

---

## 7. The City — NYC Map & Threat Escalation

### 7.1 The Map
Five boroughs as regions, each with haunting level, client wealth, and
character: Manhattan (rich clients, Shandor architecture), Brooklyn
(warehouses, brownstones), Queens (subway, cemeteries), Bronx (zoo, stadium),
Staten Island (ferry, forgotten places). Jobs appear as pins; Ecto-1 travel
time matters when two calls compete — pick one, the other festers.

### 7.2 "The More You Bust, the Weirder It Gets" (Steve's engine)
Three interlocking meters:
- **PKE Surge (global):** every capture adds PKE to the city (containment
  bleed + displaced energy + *something noticing you*). Surge tiers unlock
  stronger ghost classes, multi-ghost jobs, and story beats. It never goes
  down — only its *rate* can be managed (containment shielding, finishing
  anchored hauntings properly instead of just trapping the symptom).
- **Borough Haunting:** ignored jobs raise local haunting; high haunting =
  panic events, possessed civilians, property values (and fees) tanking,
  eventually a borough "goes dark" (income/reputation loss, harder jobs).
- **City Panic / Reputation:** wins + happy clients raise reputation (better
  fees, city contract, mayor's gratitude); public disasters, damage bills,
  and Peck's press conferences lower it. Panic feeds mood slime (GBII):
  a frightened city literally makes stronger ghosts.

This creates XCOM's doom-clock pressure with a Ghostbusters twist: *you are
the cause*. The optimal play is never "stop busting" (bills!) — it's
"bust smarter, research faster, shield the containment unit, and find out
what's drinking all this PKE before it finishes waking up."

### 7.3 The Containment Unit Problem
Capacity is finite; every contained ghost is stored PKE in your basement.
Near capacity: flickering lights, Slimer escaping into the firehouse kitchen
(comedy events), Peck inspections. Overflow or a Peck shutdown = **containment
breach mission**: defend the firehouse against your own greatest hits.
Upgrading containment is the least sexy, most essential spend in the game —
exactly like XCOM's power relays, and funnier.

### 7.4 Antagonist Pressure: Walter Peck & PCOC
Peck (EPA in '84, Paranormal Contracts Oversight Commission in 2009) is the
bureaucratic doom clock: inspections, fines, equipment restrictions ("packs
off in public areas"), permit delays for lab upgrades. Reputation and city
contract progress keep him leashed; disasters hand him ammunition. He is
never a boss fight. He is worse: paperwork with a face.

---

## 8. Economy — A Business, Not an Army

### 8.1 Income
- **Job fees:** base fee by ghost class/client wealth + per-ghost bounty.
  Canon anchor: Slimer at the Sedgewick = $5,000 + $1,000 trap storage.
  **Timeless era (locked):** period-flavored dollars, no fixed year.
- **Bonuses:** no-damage, no-civilian-slimed, fast capture, scanned new
  species (Tobin's bounty), cursed artifacts recovered (2009: scanning
  artifacts = money).
- **City contract:** monthly retainer once reputation is high; Peck can
  suspend it.
- **Merch/licensing (late game, comedy):** action figures of *your* busters.

### 8.2 Expenses
- **Payroll** (weekly): busters + Janine. Underpay → morale/quit risk.
- **Damage bills:** deducted from invoice; unpaid damage = reputation hit
  and possible lawsuit event.
- **Rent & utilities** for the firehouse (Hook & Ladder No. 8, 14 N. Moore St).
- **The mortgage:** Ray's third mortgage at 19% is the opening debt — a
  campaign-long loan shark of a mechanic. Pay it down or it eats you.
- **Gear:** build costs, repairs (packs break), trap replacement, Ecto fuel.
- **Containment upkeep:** power bill scales with ghosts stored. Success
  literally costs money every week.

### 8.3 The Invoice Negotiation (mini-game)
After each job, the Face can haggle: push for full fee (Charm check vs.
client mood/damage), accept a discount for reputation, or walk away
(Venkman style — risky, sometimes they cave). Small, funny, characterful.

**Varied client incentives (adopted v0.5):** clients want different things —
speed, preservation, discretion, or simply an end to the terror — and
bonuses must reflect that mix. If every job pays a swift-resolution bonus,
the campaign economy quietly drags every decision toward demolition;
preservation-minded clients (Mrs. Halloran pays for *careful*, not fast)
keep smash-vs-save a real choice.

### 8.4 The Five-Job Ledger (campaign-economy test, adopted v0.5)

Steve playing both Fridge solutions proves both are interesting, not that
both survive campaign financial pressure. The test: five consecutive
comparable possessed-object jobs with simplified payroll, pack recharge,
damage, injury recovery, satisfaction, reputation, and research spend,
played three ways — **Demolition Crew** (prioritize Overload),
**Conservationists** (prioritize exorcism), **Practical Ghostbusters**
(mixed, by circumstance). Measure net campaign profit; mission
duration/actions (Overload must actually be faster); squad condition
(injuries, fatigue, lost actions, equipment failures); client satisfaction
(proportionate — one fridge can't ruin a campaign); future opportunities
(job availability, contract quality, bonuses, negotiation leverage); and
player choice plus reasoning recorded *before* the invoice reveal.
Controlled variations: financial pressure, injured squad, valuable
property, high threat, and research unlocked — including whether
Possession Disruption (§6.2) improves the options or obsoletes both
originals. Success is not an artificial 50/50 split: both approaches chosen
voluntarily, both campaign-sustainable, preference shifting with
circumstances, and players explaining decisions in human terms ("I hated
destroying that clock, but I couldn't risk losing Theo").

**As built and tested (adopted v0.6, Sessions V–VI):** one reusable
possessed-object encounter in five economic contexts — Starlite Diner
fridge (speed, swift bonus), Abernathy antique cabinet (preservation, no
speed bonus), Delaney Freight press (dangerous ghost, injury risk),
Marchetti's range (reputation/discretion; satisfaction moves the next
contract's fee), Meridian Grand brass elevator (mixed, arrives with
whatever the first four jobs left you). Start $2,000, reputation 50/100,
two busters, basic gear (experimental values, not campaign balance).
**Carries between jobs:** cash, reputation, squad condition
(injuries/fatigue persist), equipment condition/recharge, one research
opportunity (Possession Disruption, offered after Job 2), compact
job-history ledger. **Resets:** ghost stamina, positions, AP, pack heat
after recharge, hazards, per-job satisfaction, temporary statuses — only
meaningful campaign consequences persist. Hard rule: no contract secretly
forces a preferred solution; a skilled player can preserve even in the
warehouse. Skill beats designer-answer recognition.

**Pass A (controlled simulation, identical starts):** Demolition —
$6,445 ending cash, reputation 53, 17 rounds, 1 injury. Exorcism +
Possession Disruption — $7,215, reputation 85, 23 rounds, 3 injuries.
Context-sensitive — $7,555, reputation 81, 21 rounds, 2 injuries. No
dominance; demolition fastest/safest and cash-positive, exorcism wins
reputation, context wins cash. **Demolition judged healthy** — in
simulation.

**Pass B (Steve, blind, unexplained):** exorcism all five jobs; ending
cash **$9,005**, reputation **89**, **19 rounds**, **2 injuries**, **$0
damage**, Possession Disruption bought, and "No — I'd run it back the
same." He beat every Pass A baseline on cash and reputation and nearly
matched demolition's pace. Per-job notes: loved Job 1 ("Great intro
stage!"), stale and too easy by Job 3 ("Same layout and mechanics are
starting to get stale"), checking out by Job 4 while still liking the
core loop, "ready for something different" by Job 5.

**Verdict:** at expert skill, exorcism was dominant — faster, safer, and
richer — the incentives never tempted demolition, preference never
changed with circumstances, and there was no regret. The success
criterion — *occasionally regret a reasonable decision without it
becoming retrospectively foolish* ("Damn, that cost more than I
expected," never "Why would anyone ever choose that?") — was not met,
because mastery dissolved the tradeoff the test was built to measure.
Pass A's flaw was its average-competent encounter model. **Economy
retests must model expert play** — players who minimize careful-exorcism
costs (Steve-paced baselines: ~3–4-round exorcisms, minimal hearts) —
and the design answer is the expert-player principle (§1): more
interesting situations and real variation (§10), not nerfed equipment or
punished care. The Ledger prototype is built and playtested but **not
hosted** (Appendix B).

---

## 9. Difficulty, Fail States, Consequences

- **Bankruptcy:** can't make payroll/rent twice → game over (the bank takes
  the firehouse; final cutscene: Janine answering phones for the Ghost
  Smashers). Debt warnings give runway to recover.
- **City Panic maxed:** mayor shuts you down / National Guard takes over →
  game over. Panic is recoverable until it isn't.
- **Containment breach undefended:** lose stored ghosts (PKE Surge spike) —
  not instant game over, but a campaign wound.
- **Buster loss (permadeath locked: rare/story-only):** death only from
  Class VII encounters, crossed-stream catastrophe, or scripted story beats
  — never from a random slime. More common: long injury, possession scar
  (trait), quitting from morale/fatigue, or being poached by the Ghost
  Smashers (IDW rivals — Ron Alexander's team that *atomizes* ghosts; their
  ghosts reconstitute later, angrier — a great recurring complication).
- **Routine squad wipe (adopted v0.4):** all deployed busters incapacitated
  is *not* death — permadeath stays rare/story-only. Consequences: capture
  fails, client refuses payment, equipment abandoned/damaged, injuries need
  recovery, Janine organizes retrieval, campaign continues. Knowledge from
  the wipe follows Janine's debrief rules (§5.3).
- **Ironman option:** see §9.1, "Ain't Afraid" mode.
- **Difficulty:** Rookie / Buster / Egon (numbers + ghost AI aggression +
  economy tightness). Difficulty changes economy pressure more than ghost HP.

### 9.1 "Ain't Afraid" Mode (Ironman — Steve's feature, Dec 17, 2026)

Optional campaign toggle chosen at New Game (can be switched OFF mid-run,
never switched on retroactively — no take-backs means no take-backs):

- **Autosave after every action:** every move, stream, trap deploy/spring,
  end-of-round, hire, research pick, and invoice choice writes the single
  campaign save immediately (localStorage). Closing the tab mid-round
  resumes exactly there.
- **No manual saves, no save slots, no reload-to-undo.** One save file,
  overwritten constantly. A bad crossed-stream call is canon now.
- **Permadeath stays rare/story-only** even here — Ain't Afraid is about
  living with decisions (damage bills, failed captures, slimed recruits),
  not random death. Story deaths, however, are permanent and un-reloadable.
- **Badge of honor:** Ain't Afraid campaigns show a 🚫👻 badge on the
  firehouse screen and a special line on the final invoice ("Paid in full.
  No take-backs."). Finishing the ~40-job campaign in Ain't Afraid unlocks
  a golden trap skin and Janine's respect.
- **Normal mode** keeps manual save slots + phase autosaves for relaxed
  play. Both modes share all other systems.
- **Failure produces information (adopted v0.3, ruled v0.4):** even here,
  witnessed behaviors enter Tobin's Guide, and a total wipe yields Janine's
  reconstructed hypothesis (§5.3) — unconfirmed, unlocks nothing, once per
  behavior. Ain't Afraid punishes bad decisions, not inability to predict an
  undisclosed mechanic — costly mistakes, never unknowable ones.
- **No intelligence carryover (adopted v0.4):** if the campaign ends
  (bankruptcy, city panic, other game-over), no mechanical research or Guide
  progress carries into a fresh Ain't Afraid campaign — deliberate failure
  must never become a progression strategy. A postmortem report preserves the
  failed campaign's story; the player remembers, the new save doesn't.

---

## 10. Mission Types

1. **Standard Bust** — clear the haunting, trap all ghosts. The bread & butter.
2. **Investigation** — PKE-scanning, no packs allowed (Peck rules / fragile
   museum); identify the ghost and its anchor, then return equipped. Two-part jobs.
3. **Possession Call** — exorcise civilians/objects with slime; don't hurt the host.
4. **Anchored Haunting** — Class IV with a story; research or improvise the
   weakness; brute force is slow and expensive.
5. **Swarm / Repeater** — waves of Class I–II; hold the room, protect the client.
6. **Escort / Protection** — keep a client, artifact, or the Ecto-1 intact.
7. **Containment Breach** — defend the firehouse; your captured ghosts, round two.
8. **Rival Job** — Ghost Smashers on site; race to capture properly before
   they atomize (and doom) the ghost.
9. **Story Missions** — library, Sedgewick ballroom, courtroom (Scoleri
   Brothers), museum (Vigo), subway/mood-slime river, 55 Central Park West
   rooftop (finale-tier).
10. **Random Events** — Slimer in the fridge, haunted taxi, Central Park
    jogger ghost, Broadway Phantom, ghost shark at the aquarium. Comedy with teeth.

Maps are hand-built interiors with procedural ghost placement/traits, so jobs
replay differently. Landmark maps (NYPL stacks, Sedgewick, Shandor building)
are bespoke.

**Repetition & the variation system (adopted v0.6, Sessions V–VI):** the
next milestone is proving existing mechanics generate interesting
decisions *repeatedly* — twenty excellent mechanics can still exhaust,
and a 40-job campaign is repetition with escalation. Stop treating each
fun prototype as proof the next mechanic deserves building. The variation
system: **four room templates × three objective types × compatible
behavior archetypes**, recombined so jobs differ in the tactical decisions
they demand. **Different tactical decisions matter more than different
scenery** — Steve's Ledger notes (stale by Job 3 on one recolored room)
are the evidence. New traits (Mimic first, §5.2) stay deferred until
repetition is proven; combination missions (§5.2) and variation carry the
proof.

**Prototype mission — "The Fridge Incident" (adopted v0.3):** the Animator
proof-of-thesis, built small in the web lab without derailing Fo's Sedgewick
slice. A normal commercial-kitchen fridge → PKE pulse → rattle (telegraph) →
door opens, milk falls → slides one tile, "ANIMATOR TRAIT OBSERVED" → charge
telegraph → player chooses **OVERLOAD** (fast, invoice damage scaled to the
job fee — roughly a third to a half, stinging without ending the business)
or **CONTROLLED STREAM** (one full round, vulnerable, fridge survives, $0
damage) → ghost expelled either way → wrangle-drag-trap finish. The first
sixty seconds must teach observation, the moving battlefield, and the priced
choice. That's the thesis made playable.

---

**Prototype mission — "The Wallflower" (adopted v0.4):** the Vapor
proof-of-thesis, web lab, June + Theo in a records office (partition wall with
one doorway, two filing cabinets). Scripted first violation: the translucent
Phantom drifts through cabinet and wall — "VAPOR TRAIT OBSERVED" — then
manifestation telegraphs price the choice: reposition (actions/space) vs.
Stream Ready intercept (pack heat/time). No invisibility; predetermined phase
routes; a decaying swift-resolution bonus keeps pure patience from being
free; pack recharge billed per heat. Playtested Dec 17, 2026: Steve loved it,
no notes, "that took a little strategy" — first response was a grin, "Ruh
roh," and hiding Theo behind a bookcase (Patient Hunt instinct; no wall-shot
attempt). The Fridge proved the environment can become the enemy; The
Wallflower proves it can stop being your friend.

**Prototype mission — "The Grandfather Clause" (adopted v0.5):** the
Anchored proof-of-thesis, web lab, June + Theo in Mrs. Halloran's living
room ($1,000 fee; she asked twice to be careful with her belongings, and
pays a preservation bonus, not a swift bonus). The antique grandfather
clock is never highlighted, outlined, or marked; the Guardian reveals it by
deterministic interposition when a buster approaches, investigate/scan
identifies the anchor, and the priced choice is destroy (immediate
severance, $250 damage, satisfaction crash, reputation damaged) vs.
preserve (controlled severance, partner assist/distract or risky solo,
+$200, clock and client intact). Rebound fired only on the attack-first
path; anchored trap/drag attempts refuse honestly. Playtested Dec 17, 2026:
Steve called it fun with a neat twist — "Gotta protect the clock too!" —
a fun inversion/evolution of the Fridge. Debrief ("What made you think the
clock mattered?"): it was her husband's clock, *and* he could totally tell
the ghost was protecting it, especially when he got close — Co-Writer's
success criterion met, behavior and emotion both landing. He preserved the
clock, Rebound happened, and he finished by concentrating on the clock
with one buster while the other pulled the ghost into the trap. (Janine
deducting a Christmas bonus for a destroyed clock stays a joke, not a
mechanic.) The trilogy framing: **The Fridge Incident — the environment
attacks you. The Wallflower — the environment cannot protect you. The
Grandfather Clause — defeating the enemy requires understanding what
matters to it.**

**Prototype mission — "The Last Delivery" (adopted v0.6, Sessions V–VII):**
the first combination proof, web lab, June + Theo in Delgado's Bakery
(new layout — display counter, shelves, oven, café tables), $1,100 fee,
Rosa Delgado's four-generation delivery cart possessed by a Class II
Animator with the Anchored trait. The cart charges on telegraphed lanes
but cannot leave its anchoring radius around its home spot: weapon and
prison in one object. Destroy (Overload, heirloom damage, satisfaction
crash), preserve (bait to the radius edge, controlled severance), and
manipulate (proton-push into bad ground) all verified completable;
Possession Disruption fitted from the start at preserved effectiveness
(whole turn, range 3, line of sight, +2 heat, completes only after the
cart's charge if the buster is still standing). The radius was never
explained up front; playtest question: "Did you realize the cart couldn't
follow you everywhere?" Built, playtested, and hosted at Steve's approval
(Appendix B). Playtested Dec 17, 2026: Steve found it fun and preserved
the cart, but the honest answer to the playtest question is **no** — he
saw "STRAIN" pop up without understanding the cart was tethered/stuck
until the anchor point was explained afterward, and solved it with the
Ledger routine (surround the ghost, PKE bonuses, Possession Disruption).
**The interaction is not yet proven:** the reveal fired without teaching
(§3.7), and research solved positioning as well as possession (§6.2).
**Session VII ruling (adopted, not yet built):** don't nerf the equipment,
don't inflate the damage. (1) The cart must **physically recoil** when it
hits its boundary — overshoot, tether snapping taut, yanked back toward
its anchor — so the motion teaches and the label only confirms. (2) Its
**starting position must force a meaningful tactical decision** before the
squad can establish a safe pin-and-disrupt formation; reaching the
formation becomes the problem the radius was always supposed to create.
(3) **One focused revision, one expert retest, then move forward** — no
third pass. Steve now knows the trick, so the retest is an expert test
(does the recoil read as a leash? does the opening make him decide
something?), not a discovery test. (Janine has been notionally informed
of the workplace safety issue involving an antique delivery cart, two
nuclear accelerators, and an extremely competent Steve; insurance update
pending. Duncan is off probation.)

## 11. Campaign Arc — ~40 Jobs, EPIC (locked)

**Campaign length locked Dec 17, 2026: ~40 jobs.** Three acts below are
sized to that. Endless/Franchise mode unlocks after the finale.

**Act I — "We're Ready to Believe You" (Jobs 1–10).** **Job 1: the original
four** take the Sedgewick-style ballroom job (Class V free-roamer, $5,000
fee, damage-bill comedy) — the only mission where Peter/Ray/Egon/Winston are
playable. From Job 2 they mentor and the player hires recruits. Library
tutorial beat (Class IV Librarian — you *don't* catch her; you run,
canon-style, and the game teaches humility) lands early in Act I.
Reputation grows; PKE Surge quietly ticks.

**Act II — "Business Is Booming" (Jobs 11–25).** City contract, Peck and
PCOC arrive, Ghost Smashers debut and steal your headlines (their atomized
ghosts start reconstituting). Mood slime appears under the city; boroughs
diverge; containment nears capacity. Vigo stirs in the museum; Samhain
claims Halloween. Research pays off: weaknesses, slime tech, Super Slammer.

**Act III — "Spook Central" (Jobs 26–40).** The Surge has a source: Shandor
architecture drinking PKE from every bust you've ever made — *your success
built the antenna*. Containment breach. Peck shutdown or mayor's last
contract. Finale at 55 Central Park West: multi-phase Class VII encounter
where trapping isn't enough — cross the streams *on purpose*, with every
system you've built (bonds, research, gear, reputation) cashed in at once.
Epilogue invoice: the city pays. Janine gets a raise. Probably.

New Game+ / endless "Franchise Mode": keep busting procedurally with rising
Surge, or open a second firehouse (Chicago, per IDW) as a prestige reset.

---

## 12. Controls, Platform, Art

### 12.1 Platform
Single-file HTML5 game (like Zombie Smash), phone-first, PC-friendly,
hosted on GitHub Pages for Home Screen play. LocalStorage saves: normal mode = manual save slots + autosave; **"Ain't
Afraid" mode = single autosave, no manual saves (§9.1)**. No accounts, no
server, no cost.

### 12.2 Controls
- **Phone:** tap buster → tap highlighted tile (move) / tap ghost (stream) /
  tap trap tile; big action buttons (Stream, Trap, Spring, Scan, Overwatch,
  End Turn); pinch/scroll on big maps; long-press = inspect (Tobin's entry).
- **PC:** mouse identical + keyboard (Tab cycle busters, 1–6 actions,
  Space end turn, Esc cancel). Hover shows hit/drag preview and damage risk.
- **Readability:** stream range/LOS preview, drag-direction arrows on
  wrangled ghosts, trap radius ring, damage-tally ticker. The game must
  always answer "what happens if I tap this?"

### 12.3 Art Direction
EC Comics × bold mobile cartoon, continuing the Zombie Smash hybrid:
chunky ink outlines, crosshatch shadows, halftone skies, sickly greens and
proton orange/blue. Painted backdrop rooms + sprite busters/ghosts with
procedural animation (bob, rock, squash, stream wobble). **Map view locked:
slight isometric** for room charm, grid logic underneath. UI: firehouse-red + ecto-green, invoice screens styled as
paperwork, Tobin's entries as aged book pages.

### 12.4 Audio
Synthesized: pack hum, stream crackle, trap whine-and-slam, PKE chirps,
slime splat, cash register on payday. Original jingle, beep-beep spirit.
Mute button always. No copyrighted music.

---

## 13. Build Roadmap (phases, each playable)

- **Phase 0 — Prototype (DONE Dec 17):** Proton & Trap one-room slice.
- **Phase 1 — Vertical Slice (locked as first build step, Dec 17, 2026):**
  3-mission mini-campaign (Job 1: original four, hotel ballroom; Jobs 2–3:
  hired recruits with mentors, library + apartment), slight-isometric grid,
  firehouse screen (fees, research/weakness unlock, hire screen), invoice +
  property-damage tally, city PKE meter, normal save + "Ain't Afraid"
  autosave mode. *Goal: prove the loop end-to-end.*
- **Phase 2 — Tactical Depth:** cover, overwatch, possession, slime,
  scanning/weaknesses, loadouts, and ghost traits in adopted scope order —
  **Animator** (The Fridge Incident — built, playtested, hosted), then
  **Vapor** (The Wallflower — built, playtested, hosted), then **Anchored**
  (The Grandfather Clause — built, playtested, hosted). All three
  scope-order prototypes are done. The Five-Job Ledger economy test is
  built and playtested (§8.4; not hosted) and the first combination
  prototype, The Last Delivery, is built, playtested, and hosted (§10).
  Next design-lab steps (adopted v0.6): **one focused Last Delivery
  revision** (physical recoil + starting-position decision, Session VII)
  and **one expert retest**, then the **variation system** (four room
  templates × three objective types × archetypes, §10) to prove
  repetition; economy retests model expert play (§8.4). Mimic/The Wrong
  Chair remains the next new trait, deferred until repetition is proven;
  Disguised/Deceiver/Haunter otherwise still deferred (§5.2). Alongside:
  Fo's actual 3D Sedgewick version (starting 8pm Dec 17, 2026; her
  first-level spec unchanged — original four, slight isometric,
  wrangle-drag-trap, invoice, pony), with Session V presentation tests
  queued for the real slice (§3.7). Fairness
  contract, complexity budget, and tactical event log (§3.6) apply from the
  first trait onward.
- **Phase 3 — City & Economy:** borough map, PKE Surge, payroll/debt,
  Peck events, containment capacity, recruit pool, bonds/fatigue.
- **Phase 4 — Campaign:** 30–40 jobs, story beats, boss encounters,
  Ghost Smashers, finale, NG+/Franchise mode.
- **Phase 5 — Polish:** painted rooms, sprite animation pass, audio,
  balance, difficulty modes, GitHub Pages release to Steve's Home Screen.

Each phase ships to Steve for playtesting before the next begins. Balance
numbers in this doc are starting points, tuned by feel.

---

## 14. Steve's Locked Decisions (Dec 17, 2026) — all questions resolved

1. **Squad:** ✅ First mission = original four as playable heroes; every
   mission after, they are mentors for new recruits (player hires).
2. **Era:** ✅ Timeless.
3. **Permadeath:** ✅ Rare/story-only.
4. **Map view:** ✅ Slight isometric.
5. **Campaign length:** ✅ ~40 jobs. EPICCCCCCC. (Endless/Franchise after.)
6. **Name:** ✅ Temp title "Ghostbusters: Paranormal Tactics."
7. **First build step:** ✅ Phase 1 vertical slice as specced.
8. **NEW — "Ain't Afraid" mode:** ✅ Steve's Ironman mode (§9.1): autosaves
   after every round/choice, no manual saves, optional way to play.
9. **NEW (v0.3) — Co-Writer Court package:** ✅ Steve adopted "Ghosts Don't
   Respect the Grid" as integrated above: two-sentence thesis (§1),
   Classification/Traits/Behavior (§5), six-point fairness contract +
   complexity budget + event log (§3.6), Animator → Vapor → Anchored scope
   (§5.2), failure-produces-information (§5.3), The Fridge Incident
   prototype (§10).

---

10. **NEW (v0.4) — Co-Writer Court Session III:** ✅ Steve adopted "The
    Phantom, the Debrief, and the Price of Knowing" as integrated above:
    Vapor phasing/manifestation + pack heat (§3.1, §5.2), Janine's debrief
    knowledge levels (§5.3), routine-wipe consequences and no cross-campaign
    intelligence (§9, §9.1), research showcase tech (§6.2), six behavior
    archetypes (§5), The Wallflower prototype (§10).
11. **NEW (v0.5) — Co-Writer Court Session IV:** ✅ Steve adopted "The
    Things We Leave Behind" as integrated above: finalized Anchored rules —
    Guardian interposition, investigate-first play, controlled severance
    with starting equipment, destroy-vs-preserve priced in client emotion,
    Rebound only as an avoidable fallback (§5, §5.2) — Phase-Lock
    resistance tiers + anti-stunlock (§6.2), Stalker contextual support
    display + hesitation tell (§5), Five-Job Ledger test + varied client
    incentives (§8.4), The Grandfather Clause prototype (§10). Fo's
    Sedgewick first-level spec unchanged.
12. **NEW (v0.6) — Co-Writer Court Sessions V+VI+VII:** ✅ Steve adopted
    "The Business of Busting Ghosts," the Final Closing Statement, and the
    cart ruling as integrated above: expert-player governing principle
    (§1), presentation-readability doctrine + STRAIN lesson (§3.7),
    combination missions Animator+Anchored (§5.2), Mimic/The Wrong Chair
    deferred design (§5.2), Possession Disruption preserved effectiveness
    (§6.2), Five-Job Ledger built/tested with Pass A/Pass B verdicts
    (§8.4), repetition/variation system (§10), The Last Delivery record +
    one focused revision / one expert retest (§10, §13). Fo's Sedgewick
    first-level spec unchanged; her `sedgewick.html` was the prototype
    slightly bigger, actual 3D version starting 8pm Dec 17, 2026,
    presentation tests queued for the real slice.

## Appendix A — Sources Consulted (Dec 17, 2026)

- Ghostbusters Wiki — Paranormal Database / CDI classification system:
  https://ghostbusters.fandom.com/wiki/Ghostbusters_Wiki:Paranormal_Database
- GBFans Wiki — Tobin's Spirit Guide (seven-class system, description tags):
  https://www.gbfans.com/wiki/tobins-spirit-guide
- Ghostbusters Wiki — Animated Classifications:
  https://ghostbusters.fandom.com/wiki/Animated_Classifications
- Ghostbusters: The Video Game (2009) PC manual (equipment: Blast Stream,
  Boson Darts, Shock Blast, Stasis Stream, Slime Blower/Tether, Meson
  Collider, PKE signals): http://ecx.images-amazon.com/images/I/A1hlSEZw97S.pdf
- GoNintendo — The Gadgets and Gear of the Ghostbusters:
  https://gonintendo.com/archives/74034-the-gadgets-and-gear-of-the-ghostbusters
- Reactor — Ghostbusters: The Video Game review (wrangle/trap loop, scanning):
  https://reactormag.com/review-lemgghostbusters-the-video-gamelemg/
- WorthPlaying — Ghostbusters: The Video Game preview (corporeal/incorporeal,
  slam meter): https://worthplaying.com/article/2009/5/25/previews/61954-ps3x360pc-preview-ghostbusters-the-video-game/
- Destructoid — Ghostbusters review (upgrades, PKE weaknesses):
  https://www.destructoid.com/review-ghostbusters/
- Ghostbusters Wiki — Ghost Smashers (IDW rivals, atomized ghosts reconstitute):
  https://ghostbusters.fandom.com/wiki/Ghost_Smashers_(IDW)
- Ghostbusters Wiki — IDW Ghostbusters #13 (Super Slammer Muon Trap, Phantom):
  https://ghostbusters.fandom.com/wiki/IDW_Publishing_Comics-_Ghostbusters_13
- RALI — The secret money messages hidden in Ghostbusters ($5,000 Sedgewick
  fee, 19% third mortgage): https://ralionline.com/newsinsights/the-secret-money-messages-hidden-in-ghostbusters/
- Untapped New York — Ghostbusters NYC locations (NYPL, 55 CPW Shandor,
  Hook & Ladder 8, 14 N. Moore St):
  https://www.untappedcities.com/ghostbusters-1984-nyc-filming-locations/
- FilmSite — Ghostbusters (1984) synopsis (library, Sedgewick, Shandor):
  https://www.filmsite.org/ghostbusters.html
- XCOM structure (squad AP, base/research, doom clock, bonds, fatigue):
  from design knowledge of XCOM: Enemy Unknown / XCOM 2.

## Appendix B — Prototype Reference

Proton & Trap prototype (Dec 17, 2026):
`workspace/proactivity/2026-12-17-ghost-tactics-prototype/proton-and-trap-prototype.html`
— 11×8 grid, 3 busters, 2 AP, move 4/AP, stream range 5 + LOS, 25 stamina
drain + 1-tile drag, crossed-stream bonus, trap deploy/spring at ≤50,
ghost AI + slime, stamina regen. This doc's tactical layer (§3) is that
loop, grown up. Web-lab prototypes: The Fridge Incident (Animator) —
https://bunksteve.github.io/paranormal-tactics/fridge-incident.html;
The Wallflower (Vapor) —
https://bunksteve.github.io/paranormal-tactics/wallflower.html;
The Grandfather Clause (Anchored) —
https://bunksteve.github.io/paranormal-tactics/grandfather-clause.html
(commit 3bfc778); The Last Delivery (Animator+Anchored combination) —
https://bunksteve.github.io/paranormal-tactics/last-delivery.html
(commit 047687a). The Five-Job Ledger (economy test, §8.4) is built and
playtested but **not hosted** — local file
`workspace/your_files/five-job-ledger/five-job-ledger.html`, staged copy
awaiting Steve's word. Fo's `sedgewick.html` in the same repo is the
prototype slightly bigger, not the fancy slice; her actual 3D version
starts 8pm Dec 17, 2026.

## Appendix C — Co-Writer Court (Dec 17, 2026)

"Ghosts Don't Respect the Grid" was proposed by Co-Writer (Microsoft
Copilot), critiqued by Duncan, revised by Co-Writer in response, and adopted
by Steve into v0.3. Session III ("The Phantom, the Debrief, and the Price of
Knowing") followed The Fridge Incident playtest and was adopted into v0.4
after The Wallflower playtest. Session IV ("The Things We Leave Behind")
followed, and was adopted into v0.5 after The Grandfather Clause playtest.
Session V ("The Business of Busting Ghosts") ruled the Five-Job Ledger,
deferred Mimic, specced the first combination, and set the presentation
doctrine; Session VI (Final Closing Statement) reframed the Ledger verdict
as mastery and ordered The Last Delivery; Session VII ruled on the cart
(recoil, starting position, one revision, one retest; Duncan off
probation). Sessions V+VI+VII were adopted together into v0.6. Working
papers live beside this doc:
`co-pilot-proposal-assessment.md`, `duncan-pushbacks-for-co-writer.txt`,
`co-writer-response-synthesis.md`, `duncan-reply-to-co-writer-round2.txt`,
`co-writer-session-iii-synthesis.md`, `duncan-reply-to-co-writer-round3.txt`,
`co-writer-session-iv-synthesis.md`, `duncan-reply-to-co-writer-round4.txt`,
`co-writer-session-v-synthesis.md`, `duncan-reply-to-co-writer-round5.txt`,
`co-writer-session-vi-synthesis.md`, `duncan-reply-to-co-writer-round6.txt`,
`co-writer-session-vii-synthesis.md`. Thesis, final form: **GHOSTS CHEAT.
SCIENCE CHEATS BACK. AND SOMEBODY HAS TO PAY FOR THE REFRIGERATOR. AND
JANINE HAS TO MAKE PAYROLL ON FRIDAY. AND THE CART NEEDS TO ACTUALLY LOOK
LIKE IT'S ON A LEASH.**

*— Duncan, Dec 17, 2026. Who ya gonna call, fren?*
