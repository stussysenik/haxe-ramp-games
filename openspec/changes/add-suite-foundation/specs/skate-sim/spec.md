# skate-sim Specification

## ADDED Requirements

### Requirement: Skater state machine
The skate sim SHALL model the skater as a closed enum state machine —
`Grounded | Airborne | Grinding | Bailed` — with all transitions produced by
`step`, matched exhaustively, and impossible combinations unrepresentable.

#### Scenario: Landing inside the window
- **WHEN** an `Airborne` skater reaches the ramp surface with rotation within the landing window
- **THEN** the next state is `Grounded`, retained speed reflects landing cleanness, and a success event is emitted

#### Scenario: Landing outside the window
- **WHEN** an `Airborne` skater reaches the surface with rotation outside the landing window
- **THEN** the next state is `Bailed`, the active combo is lost, and a failure event is emitted

### Requirement: Pump and ramp physics
The sim SHALL implement gravity, ramp-transition traversal, and pump input
that adds speed only when timed within the transition zone, with all tuning
values (gravity, pump gain, friction, windows) defined as plain data.

#### Scenario: Well-timed pump gains speed
- **WHEN** a `Grounded` skater inputs pump while inside a transition zone
- **THEN** speed increases by the tuned pump gain

#### Scenario: Mistimed pump gains nothing
- **WHEN** a `Grounded` skater inputs pump on flat ground outside any transition zone
- **THEN** speed is unchanged

### Requirement: Trick and combo scoring
The sim SHALL score airborne rotations and grabs per a data-driven trick
table, chain consecutive clean tricks into a combo multiplier, and emit
scoring events; a bail SHALL reset the active combo to zero banked value.

#### Scenario: Chained tricks multiply
- **WHEN** a skater lands two clean tricks without bailing between them
- **THEN** the second trick's score is multiplied by the incremented combo multiplier and both are added to the session score

#### Scenario: Bail forfeits unbanked combo
- **WHEN** a skater bails mid-combo
- **THEN** the unbanked combo value is discarded and the session score retains only previously banked points

### Requirement: Deterministic sessions
The skate sim SHALL satisfy the engine determinism property: identical seed
and input tape SHALL produce a bit-identical final session state, covered by
the property test in `check`.

#### Scenario: Replayed run reproduces score
- **WHEN** a recorded skate session tape is replayed from its seed
- **THEN** the final score, state, and emitted event sequence are identical to the original run
