# Design — Suite Foundation

## Context

SPEC.md commits the suite to "one engine, many sports": six games sharing one
deterministic simulation core, verified cheaply (utest on interp, seconds, no
browser). This change lays the layer everything else stands on, so the two
decisions that are expensive to reverse get made here.

## Decision 1 — Determinism as a structural property, not a convention

Sims advance only via `step(state: SimState, input: InputFrame): StepResult`
(new state + emitted events) on a fixed 1/60 timestep, with all randomness from
a seeded `engine.Rng` passed through state. No wall-clock, no `Math.random()`,
no in-place mutation.

**Why:** PB ghosts, attract-mode demos, daily shared-seed challenges, and the
strongest test in the suite (run a random tape twice ⇒ bit-identical state) all
fall out of this one property for free, in every current and future game.

**Alternative considered:** flixel-native update loops with ad-hoc state —
faster to start, but replay/ghosts/dailies would each need bespoke machinery
per game, and logic would only be provable in a browser. Rejected.

## Decision 2 — Framework-free purity enforced by the build

`engine`, `sims`, and `progress` compile via their own `test.hxml` files that
put **only** pure packages on the classpath. A stray `import flixel...` fails
compilation, not review.

**Why:** the boundary survives contributors and agents alike; conventions
don't. It also keeps the proof channel on the interp target (red/green in
seconds), matching the project's verify-cheap-first mandate.

## Decision 3 — Skate sim first, shaped for reuse

Skate is the flagship's sim (RAMP) and the substrate for three more roster
entries (STREET, PARK, AIR retune). Its state machine is a closed enum ADT —
`Grounded | Airborne | Grinding | Bailed` — matched exhaustively, with tuning
(gravity, pump gain, landing windows) as plain data so AIR can retune without
forking code.

## Risks / Trade-offs

- **Float determinism across targets:** interp vs HL vs JS can differ in float
  edge cases. Mitigation: determinism property test runs in CI on the ship
  target's numerics assumptions; no float `==`; if drift appears, move sim
  numerics to fixed-point — an isolated change because all math lives in
  `engine`/`sims`.
- **Foundation-only change ships nothing playable.** Accepted: M2
  (`add-ramp-game`) is the very next change and consumes every capability here;
  keeping this change code-verifiable end-to-end is what keeps M2 small.

## Migration

None — greenfield. Save format versioning starts at `v1` in this change so
`progress` never needs a retrofit.
