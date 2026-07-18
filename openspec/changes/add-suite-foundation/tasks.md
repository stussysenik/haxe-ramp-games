# Tasks — add-suite-foundation

## 1. Monorepo skeleton (suite-tooling)
- [x] 1.1 Create `packages/{engine,sims,progress}` layout, `hxml/deps.hxml` with pinned versions (haxe, utest, formatter, checkstyle), aggregate `test.hxml`
- [x] 1.2 Add `check` script (formatter --check → checkstyle → `haxe test.hxml`) and per-pure-package `test.hxml` files with framework-free classpaths
- [x] 1.3 Add CI workflow running `check` on push/PR; verify a deliberate lint break turns CI red, then green (validates the gate itself)

## 2. Engine core (engine-core) — test-first
- [x] 2.1 `Rng`: seeded PRNG + tests (same seed ⇒ same sequence; distribution smoke)
- [x] 2.2 `InputFrame` + replay tape record/serialize/replay + round-trip tests
- [x] 2.3 Fixed-step `Session.step` contract (immutable state in/out, events) + purity tests
- [x] 2.4 Determinism property test harness (random seed + tape, run twice, bit-identical) wired into `test.hxml`

## 3. Skate sim (skate-sim) — test-first, tuning as data
- [x] 3.1 Skater FSM (`Grounded|Airborne|Grinding|Bailed`) + transition tests, landing-window success/failure cases
- [x] 3.2 Ramp/pump physics (gravity, transitions, pump gain, friction) — table-driven tests from tuning data
- [x] 3.3 Trick table + combo scoring + bail-forfeit rules + tests
- [x] 3.4 Hook skate sim into the determinism property test; full tape ⇒ identical score/events

## 4. Progress (progress-tracking)
- [x] 4.1 Session results, PB + ghost-tape storage + tests (new PB replaces, lower preserves)
- [x] 4.2 Medal ladder evaluation (bronze→fission) + tests
- [x] 4.3 `v1` save serialization, migration entry point, corrupt-save fail-safe + round-trip tests

## 5. Close-out
- [x] 5.1 `check` green locally and in CI; determinism test passing across engine + skate sim
- [x] 5.2 Update `SPEC.md` milestone table (M0/M1 → done); write `docs/games/ramp.md` stub referencing skate-sim capability for the follow-up `add-ramp-game` change
