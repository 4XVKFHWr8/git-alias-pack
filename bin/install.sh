#!/usr/bin/env bash
# Append a single [include] stanza pointing at git/aliases.gitconfig.
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
target=${GIT_CONFIG_TARGET:-$HOME/.gitconfig}
fragment=$root/git/aliases.gitconfig
guard=$root/bin/git-guard.sh
apply=0

usage() {
  printf 'usage: %s [--dry-run] [--apply] [--target PATH]\n' "${0##*/}"
}

while (($#)); do
  case $1 in
    --dry-run) apply=0; shift ;;
    --apply) apply=1; shift ;;
    --target) target=${2:?--target needs a path}; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -f $fragment ]] || { printf 'missing fragment: %s\n' "$fragment" >&2; exit 2; }
[[ -x $guard ]] || { printf 'guard not executable: %s\n' "$guard" >&2; exit 2; }

include_line="	path = $fragment"
printf 'target: %s\n' "$target"
printf 'include.path = %s\n' "$fragment"
printf 'guard: %s\n' "$guard"

if grep -Fqx -- "$include_line" "$target" 2>/dev/null; then
  printf 'status: unchanged\n'
  exit 0
fi

if ((apply == 0)); then
  printf 'status: pending (rerun with --apply)\n'
  exit 0
fi

{
  printf '\n[include]\n'
  printf '%s\n' "$include_line"
} >>"$target"

printf 'status: updated\n'
