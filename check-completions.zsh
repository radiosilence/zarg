#!/usr/bin/env zsh
# Checks scripts that use zarg: each must parse, print its help, and emit
# completions that the shells they are for accept. test.zsh covers zarg itself.
#
# Usage: zsh check-completions.zsh <script>...
set -o pipefail

(( $# )) || { print -ru2 -- 'usage: check-completions.zsh <script>...'; exit 2 }

# The scripts inherit this checkout's zarg, whichever one the shell has loaded.
fpath=(${0:A:h}/functions $fpath)
export FPATH

local -i failures=0
local f name

_fail() { print -ru2 -- "  FAIL  $1"; (( failures++ )) }

for f in "$@"; do
  [[ -f $f && -x $f ]] || continue
  grep -q '^zarg_go' "$f" 2>/dev/null || continue
  name=${f:t}

  zsh -n "$f"                 || _fail "$name: syntax"
  "$f" --help    >/dev/null   || _fail "$name: --help"
  "$f" --version >/dev/null   || _fail "$name: --version"

  "$f" --completions zsh  2>/dev/null | zsh  -n /dev/stdin 2>/dev/null || _fail "$name: zsh completion"
  "$f" --completions bash 2>/dev/null | bash -n /dev/stdin 2>/dev/null || _fail "$name: bash completion"
  if command -v fish >/dev/null 2>&1; then
    "$f" --completions fish 2>/dev/null | fish -n /dev/stdin 2>/dev/null || _fail "$name: fish completion"
  else
    "$f" --completions fish >/dev/null 2>&1 || _fail "$name: fish completion"
  fi

  # An unknown shell must be refused rather than silently emitting zsh.
  "$f" --completions tcsh >/dev/null 2>&1 && _fail "$name: accepted an unknown shell"
done

if (( failures )); then
  print -ru2 -- "$failures completion check(s) failed"
  exit 1
fi
print -r -- "completions OK"
