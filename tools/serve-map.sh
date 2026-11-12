#!/usr/bin/env bash
# Stage the memory map for MkDocs and serve it.
#
#   tools/serve-map.sh                 serve at 127.0.0.1:8765 (default)
#   tools/serve-map.sh 0.0.0.0:8000    serve on another address
#   tools/serve-map.sh build           stage + static build into site/
#
# MkDocs requires docs_dir to be a child of the config's directory, and refuses "." or a
# site_dir inside the docs. So the pages are staged (copied) into .mkdocs-docs/, which is
# gitignored. The root *.md files remain the single source of truth — edit them, then re-run
# this script. A copy rather than a symlink tree is deliberate: MkDocs does not walk
# symlinked directories, and a copy cannot half-resolve.
set -euo pipefail
cd "$(dirname "$0")/.." || exit 1

stage=.mkdocs-docs
rm -rf "$stage"
mkdir -p "$stage"
cp -- *.md "$stage"/
cp -r RECIPES MODULES "$stage"/
# mkdocs.yml is not a page; index.md is the site's front door and is staged with the rest.

echo "staged $(ls -1 "$stage"/*.md | wc -l) pages + RECIPES/ into $stage/"

case "${1:-serve}" in
  build)
    exec mkdocs build
    ;;
  *)
    addr=${1:-127.0.0.1:8765}
    # mkdocs serve watches the staged copy, not the originals. Keep the copy in sync so an
    # edit to the root *.md shows up in the browser without restarting the server.
    ( while sleep 2; do
        cp -- *.md "$stage"/ 2>/dev/null
        cp -r RECIPES MODULES "$stage"/ 2>/dev/null
      done ) &
    sync_pid=$!
    trap 'kill "$sync_pid" 2>/dev/null' EXIT INT TERM
    mkdocs serve --dev-addr "$addr"
    ;;
esac
