#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Stage the memory map for MkDocs and serve it.
#
#   tools/serve-map.sh                 serve at 127.0.0.1:8765 (default)
#   tools/serve-map.sh 0.0.0.0:8000    serve on another address
#   tools/serve-map.sh build           stage + static build into site/
#
# MkDocs requires docs_dir to be a child of the config's directory, and refuses "." or a
# site_dir inside the docs. So the pages are staged (copied) into .mkdocs-docs/, which is
# gitignored. The root *.md files remain the single source of truth.
#
# The copy is content-compared and mtime-preserving: an unconditional `cp` rewrites every
# file on every pass, which `mkdocs serve` sees as a change and rebuilds for, forever.
set -euo pipefail
cd "$(dirname "$0")/.." || exit 1

stage=.mkdocs-docs

sync_one() {
    local src=$1 dst=$stage/$1
    mkdir -p "$(dirname "$dst")"
    cmp -s "$src" "$dst" || cp -p "$src" "$dst"
}

sync_stage() {
    local f
    for f in *.md; do
        sync_one "$f"
    done
    while IFS= read -r f; do
        sync_one "$f"
    done < <(find RECIPES MODULES GOTCHAS MATURITY -type f -name '*.md' 2>/dev/null)
    if [ -d assets ]; then
        while IFS= read -r f; do
            sync_one "$f"
        done < <(find assets -type f)
    fi
}

rm -rf "$stage"
mkdir -p "$stage"
sync_stage
echo "staged $(find "$stage" -type f -name '*.md' | wc -l) pages into $stage/"

case "${1:-serve}" in
  build)
    exec mkdocs build
    ;;
  *)
    addr=${1:-127.0.0.1:8765}
    # mkdocs serve watches the staged copy, not the originals. Keep it in sync so an edit
    # shows up in the browser without restarting the server — but only touch files whose
    # content actually changed, or every pass is a rebuild.
    ( while sleep 2; do sync_stage; done ) &
    sync_pid=$!
    trap 'kill "$sync_pid" 2>/dev/null' EXIT INT TERM
    mkdocs serve --dev-addr "$addr"
    ;;
esac
