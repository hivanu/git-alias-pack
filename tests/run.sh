#!/usr/bin/env bash
# Syntax, lint and behaviour checks for the alias pack.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
FAILS=0
ZERO=0000000000000000000000000000000000000000
OLD=1111111111111111111111111111111111111111
NEW=2222222222222222222222222222222222222222

ok() { printf 'ok - %s\n' "$1"; }
bad() {
	printf 'not ok - %s\n' "$1"
	FAILS=$((FAILS + 1))
}

for script in "$ROOT"/bin/*; do
	if bash -n "$script"; then
		ok "syntax $(basename "$script")"
	else
		bad "syntax $(basename "$script")"
	fi
done

if command -v shellcheck >/dev/null 2>&1; then
	for script in "$ROOT"/bin/*; do
		if shellcheck -S error "$script"; then
			ok "shellcheck $(basename "$script")"
		else
			bad "shellcheck $(basename "$script")"
		fi
	done
else
	ok "shellcheck not installed, skipped"
fi

if python3 - "$ROOT/config/guard.toml" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as handle:
    data = tomllib.load(handle)
guard = data["guard"]
assert guard["mode"] in {"warn", "block", "off"}
assert isinstance(guard["protectedBranches"], str)
PY
then
	ok "guard.toml parses"
else
	bad "guard.toml parses"
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
git -C "$WORK" init -q

write_config() {
	printf '[guard]\nmode = "%s"\nprotectedBranches = "main"\n' "$1" >"$WORK/$1.toml"
	printf '%s' "$WORK/$1.toml"
}

run_guard() {
	local config="$1"
	printf 'refs/heads/main %s refs/heads/main %s\n' "$NEW" "$OLD" |
		(cd "$WORK" && GUARD_CONFIG="$config" "$ROOT/bin/git-guard")
}

BLOCK=$(write_config block)
if run_guard "$BLOCK" 2>/dev/null; then
	bad "block mode rejects rewrite"
else
	ok "block mode rejects rewrite"
fi

WARN=$(write_config warn)
if run_guard "$WARN" 2>/dev/null; then
	ok "warn mode allows rewrite"
else
	bad "warn mode allows rewrite"
fi

OFF=$(write_config off)
if printf 'refs/heads/main %s refs/heads/main %s\n' "$NEW" "$OLD" |
	(cd "$WORK" && GUARD_CONFIG="$OFF" "$ROOT/bin/git-guard"); then
	ok "off mode is silent"
else
	bad "off mode is silent"
fi

BAD=$(write_config loose)
if printf 'refs/heads/main %s refs/heads/main %s\n' "$NEW" "$OLD" |
	(cd "$WORK" && GUARD_CONFIG="$BAD" "$ROOT/bin/git-guard") 2>/dev/null; then
	bad "unknown mode is rejected"
else
	ok "unknown mode is rejected"
fi

if printf 'refs/heads/topic %s refs/heads/topic %s\n' "$NEW" "$OLD" |
	(cd "$WORK" && GUARD_CONFIG="$BLOCK" "$ROOT/bin/git-guard"); then
	ok "unprotected branch passes"
else
	bad "unprotected branch passes"
fi

if printf 'refs/heads/main %s refs/heads/main %s\n' "$NEW" "$ZERO" |
	(cd "$WORK" && GUARD_CONFIG="$BLOCK" "$ROOT/bin/git-guard"); then
	ok "new branch passes"
else
	bad "new branch passes"
fi

if [ "$FAILS" -gt 0 ]; then
	printf '\n%s check(s) failed\n' "$FAILS" >&2
	exit 1
fi
printf '\nall checks passed\n'
