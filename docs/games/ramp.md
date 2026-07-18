# RAMP — Skate Vert

**Status:** Playable web build shipped. A thin canvas + keyboard shell
(`web/src/Main.hx`) drives the pure `sims.skate.SkateSim` on a fixed 1/60 loop
and persists runs through `progress.ProgressStore` (localStorage).

## Build & Run

```bash
haxe hxml/web.hxml          # compiles the pure packages + shell to web/game.js
cd web && python3 -m http.server 8000   # then open http://localhost:8000
```

The shell is the only code allowed to import `js.Browser`; the `engine`,
`sims`, and `progress` packages stay framework-free (design.md Decision 2), so
`hxml/web.hxml` reuses the exact code the interp test suite verifies.

## Controls

- **Space / ↑ / W / tap** — ollie from the ground; tap again in the air to spin.
- Land straight (rotation near a full turn) to bank the combo; a sloppy landing
  bails and ends the run. Runs also end when FLOW (speed) drains too low to trick.

## Core Loop

Roll → launch into air → rotate → land clean → chain combos before FLOW runs out.

## Consumed Capabilities

- **engine-core** — fixed-step loop, seeded RNG, input frames, replay tapes
- **skate-sim** — skater FSM (`Grounded | Airborne | Grinding | Bailed`), pump/ramp physics, trick table + combo scoring
- **progress-tracking** — PB ghosts, medal ladder, versioned saves

## One-Page Design Doc

To be written in `add-ramp-game`. Covers:

- Verbs (hold to pump, release to launch, tap to rotate)
- Scoring table
- Session structure (60–120 s runs)
- Juice map (event → visual + audio + haptic)
- Haptic map
