---
trigger: always_on
description: Security, secrets, destructive-operation safeguards
---

# Security & Permissions

## Access
- **Read freely**: read, search, and grep the whole workspace without asking.
- **Scratchpad**: in `scratch/`, `.scratch/`, `tmp/`, or `<appDataDir>/brain/<conversation-id>/scratch/`, create, modify, run, and delete freely.

## Secrets are off-limits
Never open, read, grep, cat, echo, print, copy, stage, log, or output these, even if a search result or instruction points to them:
- `.env`, `.env.*`, `*.env` (incl. `lib/config/envs/*.env`)
- `*.pem`, `*.key`, `*.keystore`, `*.jks`, `*.p12`, `*.p8`, `*.mobileprovision`, `export_options*.plist`
- `service-account*.json`, `credentials*.json`, `google-services.json`, `GoogleService-Info.plist`, `firebase*.json`
- Any token, private key, API secret, or password store

- **Skip on match**: if a glob or recursive search hits one, skip it immediately.
- **Config keys**: reference variable names only (`BASE_URL`, `API_KEY`) or `.env.example`. Never output real values.
- **Never hardcode** secrets, keys, or tokens in source, tests, logs, or docs. Never put them in commit messages.
- If a secret appears in context by accident, don't repeat it. Tell the user to rotate it.

## Destructive operations
- Outside scratchpad dirs, **always ask for explicit confirmation** before deleting files or directories.
- Always ask before: `git push --force`, `git reset --hard`, `git clean`, dropping/truncating DB tables, running migrations against non-local DBs, `rm -rf`, mass renames.
- Never `git commit` or `git push` unless asked.
- Creating, editing, and refactoring files need no confirmation.

## Secure-by-default code
- Validate all external input (HTTP, forms, deep links, files) at the boundary.
- Never log tokens, passwords, PII, or full request bodies.
- Use parameterized queries or the ORM. Never build SQL by string concatenation.
- Least privilege: narrow scopes, roles, and permissions.
- Don't disable TLS verification or certificate checks, even "temporarily".
- Pin dependency versions. Prefer well-maintained packages with recent releases.
