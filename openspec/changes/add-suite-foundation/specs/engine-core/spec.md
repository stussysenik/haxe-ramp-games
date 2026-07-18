# engine-core Specification

## ADDED Requirements

### Requirement: Fixed-timestep session stepping
The engine SHALL advance simulations exclusively through a pure step function
`step(state, input) -> {state, events}` at a fixed 1/60-second timestep,
returning a new immutable state plus emitted events, never mutating input
state in place.

#### Scenario: Step purity
- **WHEN** `step` is called twice with the same state value and the same input frame
- **THEN** both calls return equal states and equal event lists, and the original state value is unchanged

### Requirement: Seeded deterministic randomness
The engine SHALL provide a seeded RNG (`engine.Rng`) carried through sim
state, and sim code SHALL have no other randomness source (no `Math.random()`,
no wall-clock).

#### Scenario: Same seed, same sequence
- **WHEN** two `Rng` instances are created with the same seed and each draws N values
- **THEN** the two sequences are identical

### Requirement: Input frames and replay tapes
The engine SHALL model per-tick player input as a serializable `InputFrame`
and SHALL record sessions as replay tapes (seed + ordered input frames) that
can be re-run through `step`.

#### Scenario: Tape round-trip
- **WHEN** a session is recorded to a tape, the tape is serialized and deserialized, and the tape is replayed from the same seed
- **THEN** the replayed final state is bit-identical to the original session's final state

### Requirement: Determinism property test
The engine test suite SHALL include a property test that generates a random
seed and a random input tape, runs the session twice, and asserts bit-identical
final states; this test SHALL run as part of `check`.

#### Scenario: Determinism regression is caught
- **WHEN** a change introduces nondeterminism (e.g., unseeded randomness or iteration-order dependence) into engine or sim code
- **THEN** the determinism property test fails and `check` exits non-zero
