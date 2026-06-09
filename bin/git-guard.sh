#!/usr/bin/env bash
# Pre-push guard: refuse non-fast-forward updates to protected refs.
set -euo pipefail

protected=${GIT_GUARD_PROTECTED:-^refs/heads/(main|master|release/.*)$}
allow=${GIT_GUARD_ALLOW_FORCE:-0}
zero=0000000000000000000000000000000000000000

note() { printf 'git-guard: %s\n' "$*" >&2; }

is_protected() {
  local ref=$1
  [[ $ref =~ $protected ]]
}

is_creation() {
  [[ $1 == "$zero" ]]
}

is_forced() {
  local local_sha=$1 remote_sha=$2
  if git merge-base --is-ancestor "$remote_sha" "$local_sha" 2>/dev/null; then
    return 1
  fi
  return 0
}

check_line() {
  local local_ref local_sha remote_ref remote_sha
  read -r local_ref local_sha remote_ref remote_sha <<<"$1"
  if [[ -z ${remote_sha:-} ]]; then
    note "malformed hook input: $1"
    return 2
  fi
  if is_creation "$remote_sha"; then
    return 0
  fi
  if ! is_protected "$remote_ref"; then
    return 0
  fi
  if ! is_forced "$local_sha" "$remote_sha"; then
    return 0
  fi
  if [[ $allow == 1 ]]; then
    note "allowed forced update to $remote_ref (override set)"
    return 0
  fi
  note "refused forced update to $remote_ref"
  note "set GIT_GUARD_ALLOW_FORCE=1 to override for a single push"
  return 1
}

main() {
  local status=0 line rc
  while IFS= read -r line; do
    [[ -z $line ]] && continue
    rc=0
    check_line "$line" || rc=$?
    if ((rc == 2)); then
      return 2
    fi
    if ((rc == 1)); then
      status=1
    fi
  done
  return "$status"
}

main "$@"
