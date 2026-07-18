# suite-tooling Specification

## ADDED Requirements

### Requirement: Reproducible monorepo build environment
The repository SHALL pin every haxelib dependency with an exact version in
`hxml/deps.hxml`, and a clean checkout SHALL reach a green `check` with only
the Haxe toolchain plus `haxelib install hxml/deps.hxml`.

#### Scenario: Clean-machine setup
- **WHEN** a contributor clones the repo and runs `haxelib install hxml/deps.hxml` followed by `check`
- **THEN** all dependencies resolve to the pinned versions and `check` exits 0 without further setup

### Requirement: Single verification command
The repository SHALL provide a `check` command that runs the formatter gate,
the lint gate, and the aggregate unit-test suite (`haxe test.hxml`, interp
target), and SHALL exit non-zero if any gate fails.

#### Scenario: Gate failure surfaces
- **WHEN** any file violates formatting, a checkstyle rule fires, or a unit test fails
- **THEN** `check` exits non-zero and reports which gate failed

#### Scenario: All gates green
- **WHEN** formatting, lint, and all unit tests pass
- **THEN** `check` exits 0

### Requirement: CI enforces check on every push
CI SHALL run `check` on every push and pull request, and merging SHALL be
blocked while `check` is red.

#### Scenario: Red build blocks merge
- **WHEN** a pushed commit causes any `check` gate to fail in CI
- **THEN** the CI run is marked failed and the branch is not mergeable

### Requirement: Pure packages compile without framework classpath
Each pure package (`engine`, `sims`, `progress`) SHALL have its own
`test.hxml` whose classpath contains no game framework (flixel/lime/openfl),
so any framework import in pure code fails compilation.

#### Scenario: Framework import is rejected structurally
- **WHEN** a source file under `packages/sims` adds `import flixel.FlxSprite` and `haxe packages/sims/test.hxml` runs
- **THEN** compilation fails with an unresolved-type error
