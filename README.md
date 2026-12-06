# Antigravity Agent Rules: Modular MVC Standard

> Production-ready agent rules, security policies, and Modular MVC architecture templates for Google Antigravity & Gemini agents in Flutter/Dart and Python (FastAPI).

Modeled after the Modular MVC architecture established in [Nialixus/flutter_reqres](https://github.com/Nialixus/flutter_reqres).

---

## 📚 Rule Files

Rules are split into small, focused files so only relevant context is loaded.

| File | Trigger | Purpose |
| --- | --- | --- |
| `00-security.md` | always on | Security, secrets, destructive-operation safeguards |
| `01-code-quality.md` | always on | Language-agnostic code quality standards |
| `02-workflow-context.md` | always on | Agent workflow, verification, context efficiency |
| `flutter.md` | glob: `**/*.dart`, `pubspec.yaml`, `analysis_options.yaml` | Flutter/Dart Modular MVC standards |
| `python.md` | glob: `**/*.py`, `pyproject.toml` | FastAPI + SQLModel + Pydantic v2 standards |
| `ARCHITECTURE.template.md` | template | Copy to your project root as `ARCHITECTURE.md` (≤100 lines) |

---

## 🚀 Setup

Antigravity automatically discovers and loads rules from markdown files inside `rules/` directories. Use the install script (recommended) or copy the files manually.

### Quick install

```bash
./install.sh                 # global (~/.gemini/config/rules), all rules
./install.sh -l flutter      # global, Flutter only (flutter | python)
./install.sh -p .            # per-project: .agents/rules + ARCHITECTURE.md
```

```powershell
./install.ps1                      # global, all rules
./install.ps1 -Languages flutter   # global, Flutter only
./install.ps1 -Project .           # per-project
```

Re-run the script any time to update the installed rules.

---
### Manual: Global (all projects)

```bash
mkdir -p ~/.gemini/config/rules
cp 00-security.md 01-code-quality.md 02-workflow-context.md flutter.md python.md ~/.gemini/config/rules/
```

_(Or symlink them locally)_:

```bash
for f in 00-security.md 01-code-quality.md 02-workflow-context.md flutter.md python.md; do
  ln -s "$(pwd)/$f" ~/.gemini/config/rules/$f
done
```

---

### Manual: Repository (per-project / team)

```bash
mkdir -p .agents/rules
cp 00-security.md 01-code-quality.md 02-workflow-context.md flutter.md python.md .agents/rules/
cp ARCHITECTURE.template.md ARCHITECTURE.md   # then fill it in
```

> **Note**: The agent reads `ARCHITECTURE.md` first to avoid scanning the whole repo, so keep it short and current.

---

