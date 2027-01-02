#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Per-file cost of the memory map, measured in bytes and estimated tokens (bytes / 4).
# Copy the numbers into AGENTS.md §3 when they move; check-map.sh warns on drift.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

printf '%-26s %8s %8s %6s\n' FILE BYTES '~TOKENS' LINES
total=0
for f in AGENTS.md README.md CONTRIBUTING.md STATUS.md STATUS-ARCHIVE*.md INTENTS.md ADRS.md ONBOARDING.md \
         RECIPES/README.md RECIPES/[0-9]*.md \
         GOTCHAS/*.md MATURITY/*.md MODULES/sdk/*.md \
         0*-*.md 10-build-system.md; do
  [ -e "$f" ] || continue
  bytes=$(wc -c < "$f")
  tok=$((bytes / 4))
  total=$((total + tok))
  printf '%-26s %8d %8d %6d\n' "$f" "$bytes" "$tok" "$(wc -l < "$f")"
done
printf '%-26s %8s %8d\n' TOTAL '' "$total"
echo
echo "default agent path (the 2-read budget): AGENTS.md + target file"
echo "human onboarding path: README + ONBOARDING + 01 + 02 + 03 + STATUS + ADRS"
