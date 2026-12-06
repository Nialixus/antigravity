---
trigger: always_on
description: Language-agnostic code quality standards
---

# Code Quality

## Structure
- **DRY**: never duplicate logic. Search for an existing helper before writing one. If something appears twice, extract it into a shared function, widget, or extension.
- **No boilerplate**: no empty classes, pass-through wrappers, unused params, placeholder comments, dead code, or abstractions with one implementation. Prefer code generation and built-ins over hand-written repetition.
- **Modular**: one responsibility per file, class, and function. Features are self-contained and expose a public barrel/`__init__` only.
- **YAGNI**: build only what the task needs. No speculative configuration, flags, or extension points.
- **File size**: target ≤400 lines, hard cap 600 (generated files exempt). Split by responsibility before exceeding the cap.
- **Function size**: ≤40 lines, ≤4 parameters (group more into a typed object), nesting ≤3 levels. Prefer early returns over deep nesting.

## Correctness
- **Types**: explicit and strict. No `dynamic`/`Any`/untyped maps across boundaries.
- **Immutability**: immutable by default (`final`/`const`, frozen models).
- **Errors**: typed failures. No empty `catch`. Never swallow exceptions. Handle every failure path the user can hit (loading, empty, error, offline).
- **Layers**: dependencies point inward only (View → Controller → Repository). Inject dependencies, avoid global singletons and hidden state.
- **No magic values**: strings, colors, sizes, durations, and URLs go in tokens, constants, config, or l10n.
- **Pure where possible**: keep business logic free of UI/HTTP/DB so it's testable.

## Naming & comments
- Names describe intent. Booleans start with `is/has/can/should`. No abbreviations, no `data`/`temp`/`util` names.
- Comments explain *why*, never *what*. Doc comments are one line, public APIs only. Delete commented-out code.
- No TODOs without a ticket or owner.

## Dependencies
- Check whether the SDK or an existing package already solves it before adding one.
- State why a new dependency is needed. Don't add one for a 10-line helper.

## Testing
- New controllers, repositories, and services get unit tests. Fix bugs with a failing test first.
- Test behavior, not implementation. One reason to fail per test. Mock only boundaries (network, DB, clock).
- Never delete or weaken a test to make it pass.

## Performance
- Don't optimize prematurely, but avoid the obvious: N+1 queries, unbounded lists, work in hot paths/`build()`, missing pagination, missing `dispose`/close.
