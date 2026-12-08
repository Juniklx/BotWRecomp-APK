#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# This exact engine revision already includes all five Android patches.
if [ "$(git -C "$ROOT/engine" rev-parse HEAD)" = "72dfa52bfd465ca9457f50857ed88aba40151ced" ]; then
  echo "Pinned V1 engine already includes Android patches."
  exit 0
fi
for p in "$ROOT"/patches/*.patch; do
  [ -f "$p.applied" ] && continue
  if git -C "$ROOT/engine" apply --check "$p" 2>/dev/null; then
    git -C "$ROOT/engine" apply "$p" && touch "$p.applied"
  else
    echo "patch $(basename "$p"): already applied or does not apply (skipping)"; touch "$p.applied"
  fi
done
