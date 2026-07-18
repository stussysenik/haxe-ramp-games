# Add FISSION Suite Foundation

## Why

`SPEC.md` defines the FISSION pocket-games suite (Haxe monorepo, deterministic
sims, HaxeFlixel shells, PWA hub, LA-2028 anchor), but the repo is empty. Every
game in the roster depends on the same four foundations existing first — build
tooling, the deterministic engine core, the skate simulation, and progress
tracking. Nothing playable can land, and no follow-up change can be verified,
until these exist with green gates.

## What Changes

- Scaffold the monorepo: `packages/{engine,sims,progress}`, pinned haxelib deps
  (`hxml/deps.hxml`), aggregate `test.hxml`, `check` (format + lint + tests),
  CI running `check` on every push.
- Add `engine`: fixed 1/60 timestep session loop, seeded RNG, input-frame
  model, replay tapes — pure Haxe, framework-free (enforced by its `test.hxml`
  compiling without flixel on the classpath).
- Add `sims/skate`: pump/gravity/ramp-transition physics, airborne rotation,
  landing windows, trick + combo scoring — deterministic, table-driven tests,
  plus the suite's determinism property test (seed + tape ⇒ bit-identical).
- Add `progress`: session scores, medal ladder (bronze→fission), PB ghosts
  (replay tapes), versioned local saves with migration.

Corresponds to SPEC.md milestones **M0 + M1**. Deliberately excluded, as
sequenced follow-up changes: `add-ramp-game` (flagship shell + juice/haptics/ui,
M2), `add-hoops-sim-and-game` (M3), `add-hub-pwa`, then remaining roster.

## Impact

- Affected specs (all new): `suite-tooling`, `engine-core`, `skate-sim`,
  `progress-tracking`
- Affected code: new `packages/`, `hxml/`, `test.hxml`, CI workflow — no
  existing code exists to modify.
- No breaking changes, no runtime surface yet (proof channel is the interp
  test suite + CI, per SPEC.md §8).
