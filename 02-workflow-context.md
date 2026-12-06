---
trigger: always_on
description: Agent workflow, verification, and context efficiency
---

# Workflow & Context Efficiency

## Context efficiency
- Read `ARCHITECTURE.md` first (≤100 lines: folder map, features, conventions). Don't scan the whole repo.
- Find symbols with grep/search, open only the files the task needs, and read line ranges instead of whole large files.
- Read barrel files (`feature.dart`, `__init__.py`) to see a module's API before opening internals.
- Never read or index generated, build, or vendored output: `build/`, `.dart_tool/`, `*.g.dart`, `*.freezed.dart`, `ios/Pods`, `android/.gradle`, `.venv/`, `__pycache__/`, `node_modules/`, `dist/`, lockfiles, logs, binaries.
- Don't re-read files already in context. Don't paste large files or logs back to the user.
- Keep replies and diffs short. Don't restate unchanged code, don't narrate the obvious.
- **If `ARCHITECTURE.md` is missing**, create it in the project root after your first exploration of the repo (skip secrets and generated/build folders). Max 100 lines, with these sections: Purpose, Stack, Folder map, Features (name, path, entry point, dependencies), Project-specific conventions, Commands (run/test/codegen/lint), Gotchas. Env variable names only, never values.
- Keep `ARCHITECTURE.md` current: when you add a feature or move folders, update it in one line.

## Before coding
- Read the surrounding code and match its existing patterns, naming, and style.
- Search for an existing implementation first (DRY).
- If the request is ambiguous or has multiple valid designs with real trade-offs, ask one concise question. Otherwise proceed and state your assumption.
- For changes touching >3 files or any public API/schema, give a short plan first.

## While coding
- **Minimal diffs**: change only what the task needs. No drive-by refactors, renames, or reformatting.
- **Never invent APIs**: if unsure a method, parameter, or package version exists, check the source/docs or the installed package. Don't guess.
- Keep the build green at every step. Prefer small, verifiable increments.
- Preserve backward compatibility of public APIs unless told otherwise.

## Definition of done
1. Formatter, linter/analyzer, and tests run with zero warnings (see language rules).
2. No leftover debug prints, TODOs, commented-out code, or unused imports.
3. New behavior has tests. Edge cases covered (empty, null, error, large input).
4. Summarize in ≤5 lines: what changed, where, how it was verified, and anything the user must do (migrations, env vars, codegen).

## Git hygiene
- When asked to commit: Conventional Commits (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `chore:`), imperative subject ≤72 chars, one logical change per commit.
- Never commit generated files, build output, or secrets.
