#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Acceptance harness for the PlayOS memory map.
# Fails (non-zero) on a broken invariant; warns on something worth a look.
# Run from anywhere: paths are resolved relative to this script.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

fail=0
warn=0
err()  { printf 'FAIL  %s\n' "$*"; fail=$((fail + 1)); }
wrn()  { printf 'warn  %s\n' "$*"; warn=$((warn + 1)); }
ok()   { printf '  ok  %s\n' "$*"; }

echo "== headers (scope + last-verified) =="
shopt -s nullglob
docs_raw=(*.md RECIPES/*.md MODULES/*.md MODULES/*/index.md MODULES/*/*.md GOTCHAS/*.md MATURITY/*.md)
# dedupe (MODULES/*/index.md is also matched by MODULES/*/*.md)
declare -A _seen=(); docs=()
for _f in "${docs_raw[@]}"; do
  [ -n "${_seen[$_f]:-}" ] && continue
  _seen[$_f]=1; docs+=("$_f")
done
unset _seen
for f in "${docs[@]}"; do
  case "$f" in
    PLAN.md) continue ;;   # work-in-progress file, removed when the restructure closes
  esac
  head8="$(head -8 "$f")"
  # reference docs declare a **scope**; recipes a **trigger**; module pages a **module**
  printf '%s\n' "$head8" | grep -qE '\*\*(scope|trigger|module)\*\*' || err "$f: no **scope**/**trigger**/**module** in header"
  printf '%s\n' "$head8" | grep -qE '\*\*last-verified\*\* [0-9]{4}-[0-9]{2}-[0-9]{2}' \
                                                              || err "$f: no **last-verified** YYYY-MM-DD in header"
done
[ "$fail" -eq 0 ] && ok "${#docs[@]} files carry a header"

echo "== relative links resolve =="
for f in "${docs[@]}"; do
  dir="$(dirname "$f")"
  while IFS= read -r target; do
    case "$target" in
      http*|mailto:*|'') continue ;;
    esac
    t="${target%%#*}"                     # drop the anchor
    [ -z "$t" ] && continue                # pure in-page anchor
    [ -e "$dir/$t" ] || err "$f: dead link -> $target"
  done < <(grep -oE '\]\([^)]+\)' "$f" 2>/dev/null | sed 's/^](//; s/)$//' | tr -d '<>')
done
ok "link scan complete"

echo "== STATUS.md shape =="
rows=$(grep -c '^| [0-9]' STATUS.md 2>/dev/null || echo 0)
[ "$rows" -ge 5 ] || err "STATUS.md: expected a sprint table with >=5 rows, found $rows"
grep -q '^## Parked checks' STATUS.md || err "STATUS.md: missing '## Parked checks'"
grep -q '^## Pins vs HEAD'  STATUS.md || err "STATUS.md: missing '## Pins vs HEAD'"
ok "STATUS.md has $rows sprint rows"

echo "== recipes have the six fields =="
for f in RECIPES/[0-9]*.md; do
  for field in '\*\*trigger\*\*' '\*\*Preconditions\*\*' '\*\*Steps' '\*\*Success signal\*\*' '\*\*Known failures\*\*' '\*\*Evidence\*\*'; do
    grep -qE "$field" "$f" || err "$f: missing field $field"
  done
done
ok "$(ls RECIPES/[0-9]*.md | wc -l) recipes checked"

echo "== gotcha IDs =="
gfile=08-gotchas.md
shopt -s nullglob
gfiles=(GOTCHAS/*.md)
if [ "${#gfiles[@]}" -eq 0 ]; then
  gfiles=("$gfile")   # legacy single-file layout
fi
ids=$(grep -hoE '^## G-[0-9]{3}' "${gfiles[@]}" 2>/dev/null | sed 's/^## //' | sort)
count=$(printf '%s\n' "$ids" | grep -c '^G-' || true)
if [ "$count" -eq 0 ]; then
  wrn "08-gotchas.md: no G-### headings yet"
else
  dupes=$(printf '%s\n' "$ids" | uniq -d)
  [ -z "$dupes" ] || err "gotchas: duplicate IDs: $dupes"
  expected=$(printf 'G-%03d\n' $(seq 1 "$count"))
  [ "$ids" = "$expected" ] || err "gotchas: IDs not contiguous from G-001 (found $count entries)"
  indexed=$(grep -cE '^\| G-[0-9]{3} ' "$gfile" || true)
  [ "$indexed" -eq "$count" ] || err "08-gotchas.md: $count entries but $indexed index rows"
  # every index row must point at a page that actually holds that entry
  while IFS= read -r row; do
    id=$(printf '%s' "$row" | grep -oE '^\| G-[0-9]{3}' | sed 's/^| //')
    link=$(printf '%s' "$row" | grep -oE '\]\([^)]+' | sed 's/^](//' | head -1)
    [ -z "$link" ] && continue
    target=${link%%#*}
    case "$target" in http*|'') continue ;; esac
    if [ -e "$target" ] && [ "$target" != "$gfile" ]; then
      grep -qE "^## $id( |$)" "$target" || err "08-gotchas.md: $id links to $target but no entry there"
    elif [ "$target" = "$gfile" ]; then
      grep -qE "^## $id( |$)" "$gfile" || err "08-gotchas.md: $id links to $gfile but no entry there"
    fi
  done < <(grep -E '^\| G-[0-9]{3} ' "$gfile")
  ok "$count gotcha entries, all indexed"
fi

echo "== token budget (bytes / 4) =="
for f in "${docs[@]}"; do
  bytes=$(wc -c < "$f")
  tok=$((bytes / 4))
  if [ "$tok" -gt 14000 ]; then
    err "$f: ~${tok} tokens exceeds the 14k cap"
  elif [ "$tok" -gt 10000 ] && [ "$f" != "08-gotchas.md" ] && [ "$f" != "05-sprint-status.md" ] \
       && ! printf '%s' "$f" | grep -qE '^MODULES/shell/maturity-phase[0-9]+\.md$'; then
    # 08-gotchas/05-sprint-status and the parallel-owned shell maturity write-ups are
    # detailed reference/log pages that are never on the default agent path; the 14k
    # hard cap above still applies to them.
    wrn "$f: ~${tok} tokens (heavy; is it on a default path?)"
  fi
  # declared cost must be within 2x of the real one
  declared=$(head -8 "$f" | grep -oE 'cost\*\* ~?[0-9.]+k' | grep -oE '[0-9.]+' | head -1)
  if [ -n "${declared:-}" ]; then
    d=$(awk -v v="$declared" 'BEGIN{printf "%d", v*1000}')
    if [ "$tok" -gt $((d * 2)) ] || [ "$tok" -lt $((d / 2)) ]; then
      wrn "$f: declares ~${declared}k but measures ~${tok}"
    fi
  fi
done
ok "budget scan complete"

echo
printf 'result: %d failure(s), %d warning(s)\n' "$fail" "$warn"
[ "$fail" -eq 0 ] || exit 1
