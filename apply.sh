#!/usr/bin/env bash
# Apply or revert the Herdr patch on every installed @deepseek-harness-tui/dsh-tui 0.20.2.
# Usage: ./apply.sh [--revert] [package-dir ...]
# Without package dirs it patches the npm-global install and every ~/.dsh/profiles/*/node_modules copy.
set -euo pipefail

PATCH="$(cd "$(dirname "$0")" && pwd)/patches/herdr-native-support.patch"
VERSION=0.20.2
revert=0
if [ "${1:-}" = "--revert" ]; then revert=1; shift; fi

dirs=("$@")
if [ ${#dirs[@]} -eq 0 ]; then
  if root="$(npm root -g 2>/dev/null)" && [ -d "$root/@deepseek-harness-tui/dsh-tui" ]; then
    dirs+=("$root/@deepseek-harness-tui/dsh-tui")
  fi
  for d in "$HOME"/.dsh/profiles/*/node_modules/@deepseek-harness-tui/dsh-tui; do
    [ -d "$d" ] && dirs+=("$d")
  done
fi
[ ${#dirs[@]} -gt 0 ] || { echo "no dsh-tui install found" >&2; exit 1; }

status=0
for d in "${dirs[@]}"; do
  v="$(node -p "require('$d/package.json').version")"
  if [ "$v" != "$VERSION" ]; then
    echo "skip   $d (version $v, patch is for $VERSION)"; status=1; continue
  fi
  # Detect state with a forward dry run: -N makes patch fail on an already-applied patch
  # instead of prompting (a bare -R dry run on a stock tree prompts and then succeeds).
  if patch -p1 -N -s --dry-run -d "$d" < "$PATCH" >/dev/null 2>&1; then
    state=stock
  elif patch -p1 -R -s -f --dry-run -d "$d" < "$PATCH" >/dev/null 2>&1 \
       && ! patch -p1 -N -s --dry-run -d "$d" < "$PATCH" >/dev/null 2>&1; then
    state=patched
  else
    state=unknown
  fi
  case "$state:$revert" in
    stock:0)   patch -p1 -N -s -d "$d" < "$PATCH"; echo "patch  $d" ;;
    stock:1)   echo "skip   $d (patch not applied)"; status=1 ;;
    patched:0) echo "ok     $d (already patched)" ;;
    patched:1) patch -p1 -R -s -d "$d" < "$PATCH"; echo "revert $d" ;;
    *)         echo "FAIL   $d (files differ from stock $VERSION)" >&2; status=1 ;;
  esac
done
exit $status
