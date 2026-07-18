# SPEC — FISSION Pocket Games

**Repo:** `stussysenik/ramp-skate-game` · **Studio brand:** fission-ai
**North star:** when the Olympic summer hits (LA, July 2028), a suite of pocket
sports games lives on your phone's home screen — installable web apps, each a
60–120 second one-thumb session that feels better than anything its size.

This is a *game-development* spec, not just a repo spec: it fixes the product
pillars, the full game roster, and a numeric UX/game-feel contract, alongside the
usual engineering areas (commands, structure, style, testing, boundaries).

---

## Assumptions

1. **2D, portrait-first, one-thumb** arcade sports — every game playable with a
   single touch/click/key; gamepad and keyboard are first-class on desktop.
2. **HaxeFlixel** (Lime/OpenFL) is the framework; **HTML5 is the ship target**,
   HashLink is the native dev loop. One Haxe codebase = the cross-platform story.
3. **PWA distribution** — no app stores. The hub installs to the home screen,
   works offline, and launches every game.
4. **Haptics via the web platform**: Vibration API on Android/Chrome, gamepad
   rumble where available. iOS Safari has no vibration API — haptics degrade
   silently there and must never carry information alone.
5. No backend, no accounts, no IAP, no ads. Persistence is local. Addictiveness
   comes from mastery loops, never dark patterns.
6. Placeholder art until a dedicated art pass; feel and readability come first.

→ Correct any of these before Milestone 1; they are load-bearing.

---

## 1. Objective & Product Pillars

**Build the FISSION suite: Olympic-flavored pocket sports games on one shared,
deterministic simulation engine — small enough to load in seconds, deep enough
to chase personal bests for months.**

Four pillars, in priority order — ties break upward:

1. **Feel first.** Input→response under 50 ms, juice on every state change,
   nothing ships that feels mushy. The skater/ball/runner is the UI.
2. **Ten seconds to fun.** Cold URL to gameplay in under 3 s; the first 10 s of
   play teach the core verb by doing, not by reading.
3. **Mastery is the economy.** Score chases, PB ghosts, medals and streaks —
   depth from skill ceilings (pump timing, clean landings, heat streaks), never
   from paywalls or timers.
4. **One engine, many sports.** Every game is a thin shell over shared sims;
   the suite feels like one athlete in different arenas.

**Suite-level acceptance criteria:**

- Every roster game: playable loop (attract → play → score → 1-tap restart) on
  HTML5, ≥60 fps on a mid-range phone, ≤5 MB initial payload per game.
- Hub PWA: installable, offline-capable, hub→playing in ≤2 taps.
- Sims are deterministic (seed + input tape ⇒ bit-identical state); ghosts and
  replays fall out of this for free in every game.
- The UX contract in §4 is met *measurably* — its numbers are test/review gates,
  not aspirations.

## 2. The Suite (Roster)

Shared verbs across the suite: **hold to charge, release to commit, tap to
adjust mid-air**. Every game maps its sport onto that grammar.

| Game | Sport | Core loop (one session) | Skill ceiling | Phase |
|---|---|---|---|---|
| **RAMP** | Skate vert | Pump for speed → air → rotate/grab → land clean → chain a 2-min score run | Pump timing, rotation commitment, landing windows | Flagship |
| **HOOPS** | Basketball | Hold to arc, release at the sweet spot → swish streaks ignite *heat* (multiplier + fire trail) → moving spots, shot clock | Arc reading under pressure, heat preservation | Core |
| **STREET** | Skate street | Endless procedural line — ollie gaps, grind ledges, manual between tricks to keep the chain alive | Chain management, risk/bank decisions | Core |
| **SPRINT** | 100 m dash | Reaction start (false start = DQ) → alternating-rhythm sprint → lean at the line | Start reaction, rhythm purity under fatigue | Core |
| **PARK** | Skate park | Place ramps/rails from a palette → skate your own line → share layout seed | Line design; creates content for RAMP's sim | Second wave |
| **AIR** | BMX freestyle | RAMP's sim retuned: bike physics, spins + bar/tail whips | Trick vocabulary variety | Stretch |

Each game gets a one-page design doc in `docs/games/<name>.md` (verbs, scoring
table, session structure, juice map, haptic map) before its build starts — that
doc is the per-game spec; this file governs the suite.

**Scoring DNA (shared):** every game produces a single session score plus named
sub-feats ("Clean landing ×12", "Max heat 8"), feeds the same medal thresholds
(bronze/silver/gold/**fission** — the near-perfect tier), and records a PB ghost.

## 3. Shared Platform (the software behind the games)

Pure-Haxe, framework-free packages (unit-testable in seconds, no browser):

- `engine` — fixed-step loop (1/60 s), seeded RNG, deterministic session core,
  input-frame model, replay tapes.
- `sims` — one module per sport (`skate`, `hoops`, `sprint`), all built on
  `engine`. Zero rendering imports, enforced by the build.
- `progress` — scores, medals, streaks, unlocks, PB ghosts; local persistence
  with versioned, migratable saves.

Framework-facing packages (flixel/browser allowed):

- `juice` — the feedback bus: game events → authored visual + audio + haptic
  responses (tweens, hitstop, shake, particles, SFX layers) with global
  reduced-motion and volume governors.
- `haptics` — vocabulary of §4.3 over Vibration API + Gamepad actuators, with
  capability detection and a user toggle. Fails silent, never throws.
- `ui` — the FISSION design system: type scale, color tokens (colorblind-safe
  scoring palette), buttons, HUD widgets, score/medal screens, transitions.
- `hub` — the launcher PWA: roster grid, per-game PBs/medals, install prompt,
  service worker, offline shell.

Games in `games/<name>/` are thin shells: read input → `Session.step` → render
state → forward emitted events to `juice`. A game adding logic outside its sim
is a spec violation.

## 4. The UX & Game-Feel Contract

This section is the "fully solved" interaction layer. Numbers are gates:
a build that misses them is red, same as a failing test.

### 4.1 Interaction model

- One primary verb per game, operable by: one thumb (touch), one key
  (Space/click), one button (gamepad A). Secondary taps only ever *modify*
  (rotate, adjust) — never required to survive the first session.
- Input latency budget: **< 50 ms** touch-to-visible-response. Input buffer:
  **100 ms** (early inputs queue, never drop). Coyote time: **80 ms** on every
  edge/lip. Same-frame input reads — no queued event-loop lag.
- Attract mode: every game idles into a self-playing demo (a recorded ghost)
  behind the start prompt — the game teaches itself before the first tap.

### 4.2 Feedback taxonomy — nothing happens silently

Every sim-state transition emits a named event; `juice` maps each to an
authored **visual + audio + haptic** triple. No unauthored transitions.

| Event class | Visual | Audio | Haptic |
|---|---|---|---|
| Anticipation (charge/crouch) | Squash, aim ghost | Rising tone | — |
| Commit (jump/release/ollie) | Stretch, dust puff | Snap | `tick` |
| Success (clean land / swish) | Flash + particles, score pop | Layered hit, pitch rises with combo | `land` |
| Big success (PB, gold, max heat) | Hitstop 40–80 ms → burst, slow-mo 150 ms | Stinger | `heavy` |
| Failure (bail/brick/false start) | Tumble ragdoll-lite, desaturate 300 ms | Thud + record-scratch-class cue | `buzz` |
| Meta (medal, unlock, streak) | Medal slam, streak flame tick-up | Fanfare tier | `pattern` |

Juice budgets (feel, not noise): screenshake ≤ 6 px and ≤ 200 ms, hitstop only
on big-success/failure, everything obeys `prefers-reduced-motion` plus an
in-suite toggle (motion off ⇒ shake/hitstop/slow-mo replaced by pure flashes).

### 4.3 Haptics vocabulary (fixed, suite-wide)

`tick` 10 ms · `land` 25 ms · `heavy` 60 ms · `buzz` 40-30-40 pattern ·
`pattern` authored per meta event (≤ 400 ms total). Rules: haptics **garnish,
never information** (every haptic has a visual twin — iOS parity), global
toggle in `progress` settings, hard silence during attract/menus.

### 4.4 Navigation & session math

- Cold URL → playing: **< 3 s** on mid-range mobile (perf budget, CI-checked).
- Hub → playing: ≤ 2 taps. Death/score → retry: **1 tap, 0 loads** (session
  resets in-place; no scene reload).
- Session length by design: 60–120 s. Score screen shows score, best feat,
  PB delta, medal progress — and the retry button is the biggest target.
- Menu depth never exceeds 2. Settings (audio/haptics/motion/palette) live on
  one screen, reachable from hub and pause alike.

### 4.5 Retention — addictive, not extractive

- **PB ghosts everywhere**: you always race/skate/shoot against your best self.
- **Medal ladder** per game (bronze→fission) + suite-wide medal case in the hub.
- **Daily challenge**: one shared seed per day per game (deterministic sims make
  this one line); streak counter for consecutive days with any medal.
- **Unlocks by mastery only**: boards/balls/liveries and new stages unlock via
  medals and feats. Zero currencies, zero timers, zero ads, zero FOMO ("missed"
  daily streaks pause, never punish).

### 4.6 Accessibility (gates, not extras)

Reduced-motion mode (4.2) · haptics toggle (4.3) · colorblind-safe scoring
palette with a deuteranopia-checked alternate · every timing window (buffer,
coyote, sweet spots) widened ~40 % in **Assist mode** (scores still count,
marked with an assist glyph — playable ≠ punished) · full keyboard operability
and visible focus in all menus.

## 5. Commands

All from repo root; tests need only the Haxe compiler (interp target):

```bash
haxelib install hxml/deps.hxml            # pinned deps (flixel, utest, formatter, checkstyle)

# verify — the default proof channel (seconds, no browser)
haxe test.hxml                             # every package's unit tests
haxe packages/sims/test.hxml               # sims alone — must compile w/o flixel classpath
haxelib run formatter -s . --check
haxelib run checkstyle -s packages -s games

# run (human play; feel-tuning sessions)
lime test games/ramp html5                 # or: hoops | street | sprint | park | hub
lime test games/ramp hl                    # fast native dev loop

# ship
lime build games/ramp html5 -release       # per game
./scripts/build-suite.sh                   # all games + hub PWA bundle → dist/
```

`check` = format + lint + `haxe test.hxml`. CI runs `check`, release-builds
every game, and enforces the §4.4 payload/TTI budgets (Lighthouse CI against
the built hub). Nothing merges red.

## 6. Project Structure

```
haxe-ramp-games/
├── SPEC.md                    # this file — suite law
├── docs/games/<name>.md       # one-page design doc per game (pre-build gate)
├── test.hxml · hxml/deps.hxml
├── packages/
│   ├── engine/                # pure Haxe: loop, RNG, input frames, replay
│   ├── sims/                  #   └ skate/ hoops/ sprint/ — deterministic, render-free
│   ├── progress/              # pure Haxe: scores, medals, streaks, saves (versioned)
│   ├── juice/                 # flixel: feedback bus — events → visual+audio+haptic
│   ├── haptics/               # web: vibration/gamepad vocabulary, capability-gated
│   └── ui/                    # flixel: FISSION design system + HUD/score screens
├── games/
│   ├── ramp/ hoops/ street/ sprint/ park/ air/    # thin shells: input→step→render
│   └── (each: src/, assets/, project.xml, test/)
├── hub/                       # launcher PWA: roster, medal case, service worker
└── scripts/build-suite.sh
```

**Load-bearing rule:** `engine`/`sims`/`progress` import no framework — their
`test.hxml` compiles without flixel on the classpath, so the boundary is
enforced by the build. Games depend on packages; packages never on games.

## 7. Code Style

- **DOP / immutability:** sim state is immutable data; `step(state, input)`
  returns new state + emitted events. UI = f(state). No hidden state in objects.
- **FSM everywhere:** athlete modes are enum ADTs (`Grounded | Airborne |
  Grinding | Bailed`; `Charging | Released | Scored | Bricked`), matched
  exhaustively — impossible states unrepresentable.
- **Determinism is law:** fixed 1/60 timestep; only seeded `engine.Rng` in sim
  code; no wall-clock in sims; no float `==`.
- Haxe idioms: `lowercase.paths` modules, `PascalCase` types; no `Dynamic` in
  pure packages, no `untyped` anywhere. `formatter` + `checkstyle` are hard
  gates (the suite's oxlint-equivalent).
- Surgical diffs: atomic batches target <100 LOC; bigger means decompose.

## 8. Testing Strategy & Quality Bars

- **utest on interp** is the default proof channel — red/green in seconds.
  Browser/E2E verification is opt-in, in dedicated human sessions.
- Priority order:
  1. Sim physics per sport: pump gain, arc/sweet-spot windows, rhythm/fatigue
     curves, landing/grind windows — table-driven cases.
  2. Scoring/medal/streak rules, including daily-seed derivation.
  3. **Determinism property test per sim:** random seed + random tape, run
     twice ⇒ bit-identical state; replay tape ⇒ same assert. This guards
     ghosts and daily challenges suite-wide.
  4. `progress` save round-trips + version migration.
  5. Juice/haptics mapping tables: every declared sim event has an authored
     response (a completeness test over the event enum — no silent events).
- Red/green discipline: bugs land with a failing repro first; sim behavior
  lands test-first.
- **Perf bars (CI):** ≤5 MB initial payload/game · <3 s TTI mid-range mobile ·
  60 fps target (frame budget audited in feel sessions).
- **Not unit-tested:** feel, tuning, art, audio mix — human play-tested per
  milestone against the §4 contract as a checklist.

## 9. Boundaries

**Always**
- Keep `engine`/`sims`/`progress` framework-free; run their `test.hxml` after
  touching them.
- Route every sim-visible random through seeded `Rng`; keep timestep fixed.
- Author all three feedback channels when adding a sim event (or explicitly
  mark the haptic `—`); update the game's `docs/games/` page in the same change.
- Run `check` before any handoff; pin every haxelib version.

**Ask first**
- New haxelib dependency; framework or target changes.
- Roster changes (adding/cutting a game); anything networked or account-based.
- Changing scoring/medal thresholds already covered by green tests.
- Binary assets > 500 KB; any relaxation of §4 numeric gates.

**Never**
- Rendering/framework imports inside pure packages; per-game forks of a sim.
- `Math.random()` or wall-clock inside sims; in-place state mutation.
- Dark patterns: currencies, timers, ads, punitive streaks, pay-anything.
- Haptics as sole feedback channel; motion effects that ignore reduced-motion.
- "It compiles" as done — milestones close only with `check` green and the §4
  checklist passed in a play session.

---

## Milestones

- **M0 — Skeleton:** monorepo + pinned deps + CI running `check` on compiling
  empty packages; hub shell installs as a PWA. *(Proof: CI green, installable.)*
  **Status: ✓ Done** (add-suite-foundation)
- **M1 — Engine + skate sim:** fixed-step core, RNG, replay tapes, skate
  physics + determinism property test green. *(Proof: interp tests exit 0.)*
  **Status: ✓ Done** (add-suite-foundation)
- **M2 — RAMP shippable:** flagship playable loop with full §4 contract —
  juice bus, haptics, score/medal screen, PB ghost, 1-tap retry.
  *(Proof: release build + contract checklist play session.)*
- **M3 — HOOPS:** basketball sim (arc, sweet spot, heat), same contract; daily
  challenge system lands suite-wide here. *(Proof: determinism + heat tests.)*
- **M4 — STREET + SPRINT:** two more sims on the same engine; hub medal case
  live. *(Proof: suite build ≤ budgets, all sims deterministic.)*
- **M5 — PARK (+ AIR if the suite is healthy):** builder loop, layout seeds;
  BMX retune of skate sim. *(Proof: layout round-trip tests + play session.)*
- **M6 — Olympic polish pass:** art/audio pass, assist-mode audit, Lighthouse
  budgets locked, suite bundle shipped. *(Deadline anchor: LA 2028, July.)*
