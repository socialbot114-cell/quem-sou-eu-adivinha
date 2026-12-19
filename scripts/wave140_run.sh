#!/bin/bash
# Refaz a onda 1.4.0 a partir do catálogo publicado na 1.3.1 (commit 88f1bba).
set -euo pipefail
cd "$(dirname "$0")/.."
for f in iosApp/Resources/KnowledgeBase/knowledge.json docs/content/character-sources.json docs/content/jerv-character-review-final.json; do
  git show 88f1bba:"$f" > "$f"
done
python3 scripts/wave140_build.py assemble
python3 scripts/wave140_build.py apply
python3 scripts/build_character_expansion.py > /dev/null
python3 scripts/validate_content.py
