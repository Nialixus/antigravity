#!/usr/bin/env bash
# Installs the Antigravity rule files into the global rules folder (default) or a project.
#   ./install.sh                  # global, all rules
#   ./install.sh -l flutter       # global, only Flutter rules (flutter|python, repeatable)
#   ./install.sh -p .             # ./.agents/rules + ARCHITECTURE.md
set -euo pipefail

source_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
languages=()
project=""

while getopts "l:p:" option; do
  case "$option" in
    l) languages+=("$OPTARG") ;;
    p) project="$OPTARG" ;;
    *) echo "Usage: $0 [-l flutter|python]... [-p project_dir]" >&2; exit 1 ;;
  esac
done
[ ${#languages[@]} -eq 0 ] && languages=(flutter python)

rules=(00-security.md 01-code-quality.md 02-workflow-context.md)
for language in "${languages[@]}"; do
  [ -f "$source_dir/$language.md" ] || { echo "Unknown language: $language" >&2; exit 1; }
  rules+=("$language.md")
done

target_dir="${project:+$project/.agents/rules}"
target_dir="${target_dir:-$HOME/.gemini/config/rules}"

mkdir -p "$target_dir"
for rule in "${rules[@]}"; do
  cp -f "$source_dir/$rule" "$target_dir/"
  echo "Installed $rule -> $target_dir"
done

if [ -n "$project" ] && [ ! -f "$project/ARCHITECTURE.md" ]; then
  cp "$source_dir/ARCHITECTURE.template.md" "$project/ARCHITECTURE.md"
  echo "Created $project/ARCHITECTURE.md (fill it in)"
fi
