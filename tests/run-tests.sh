#!/usr/bin/env bash
# Checks for the alias fragment, the schema, and the push guard.
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
failures=0

ok() { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s\n' "$1"; failures=$((failures + 1)); }

for script in "$root"/bin/*.sh "$root"/tests/*.sh; do
  name=${script#"$root"/}
  if bash -n "$script"; then ok "syntax $name"; else bad "syntax $name"; fi
done

if python3 - "$root/schemas/aliases.schema.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    doc = json.load(handle)
assert doc["type"] == "object"
assert doc["properties"]["version"]["const"] == 1
print("schema ok")
PY
then ok "schema parses"; else bad "schema parses"; fi

stub_dir=$(mktemp -d)
cleanup() { rm -rf "$stub_dir"; }
trap cleanup EXIT

cat >"$stub_dir/git" <<'STUB'
#!/usr/bin/env bash
if [[ $1 == merge-base && $2 == --is-ancestor ]]; then
  exit "${STUB_ANCESTOR_EXIT:-0}"
fi
exit 0
STUB
chmod +x "$stub_dir/git"

zero=0000000000000000000000000000000000000000
guard=$root/bin/git-guard.sh

run_guard() {
  local input=$1 ancestor=$2 extra=${3:-}
  local status=0
  printf '%s\n' "$input" | PATH="$stub_dir:$PATH" STUB_ANCESTOR_EXIT="$ancestor" \
    GIT_GUARD_ALLOW_FORCE="$extra" "$guard" >/dev/null 2>&1 || status=$?
  printf '%s' "$status"
}

result=$(run_guard "refs/heads/main aaa refs/heads/main $zero" 1)
[[ $result == 0 ]] && ok "new branch allowed" || bad "new branch allowed"

result=$(run_guard "refs/heads/main bbb refs/heads/main aaa" 0)
[[ $result == 0 ]] && ok "fast-forward allowed" || bad "fast-forward allowed"

result=$(run_guard "refs/heads/main aaa refs/heads/main bbb" 1)
[[ $result == 1 ]] && ok "forced update refused" || bad "forced update refused"

result=$(run_guard "refs/heads/main aaa refs/heads/main bbb" 1 1)
[[ $result == 0 ]] && ok "override allows once" || bad "override allows once"

result=$(run_guard "refs/heads/topic aaa refs/heads/topic bbb" 1)
[[ $result == 0 ]] && ok "unprotected ref allowed" || bad "unprotected ref allowed"

result=$(run_guard "refs/heads/main aaa" 0)
[[ $result == 2 ]] && ok "malformed input rejected" || bad "malformed input rejected"

if ((failures > 0)); then
  printf '\n%d check(s) failed\n' "$failures" >&2
  exit 1
fi

printf '\nall checks passed\n'
