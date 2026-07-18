# progress-tracking Specification

## ADDED Requirements

### Requirement: Session results and personal bests
The progress package SHALL record each completed session's score and named
feats per game, and SHALL maintain the per-game personal best including the
replay tape of the PB run (the ghost).

#### Scenario: New personal best stores the ghost
- **WHEN** a session finishes with a score above the stored PB for that game
- **THEN** the PB score and that session's replay tape replace the previous ones

#### Scenario: Lower score preserves PB
- **WHEN** a session finishes below the stored PB
- **THEN** the PB score and ghost tape are unchanged and the session is still recorded

### Requirement: Medal ladder
The progress package SHALL evaluate each session score against per-game
thresholds for bronze, silver, gold, and fission medals, and SHALL keep the
highest medal earned per game.

#### Scenario: Medal awarded at threshold
- **WHEN** a session score meets or exceeds a medal threshold higher than the currently held medal
- **THEN** the held medal upgrades to that tier and a medal event is emitted

### Requirement: Versioned persistent saves
The progress package SHALL persist all progress locally in a versioned format
starting at `v1`, SHALL load any prior supported version via migration, and a
save round-trip SHALL preserve all data.

#### Scenario: Round-trip is lossless
- **WHEN** progress state is serialized and deserialized
- **THEN** the loaded state equals the original state

#### Scenario: Corrupt save fails safe
- **WHEN** the stored payload is unreadable or has an unknown version
- **THEN** loading yields fresh default progress without crashing, and the corrupt payload is not silently overwritten until the next successful save
