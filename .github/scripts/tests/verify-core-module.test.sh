#!/usr/bin/env bash
# Tests for verify-core-module.sh and lib/core-module.awk. Runs offline:
# fixtures/core-module holds `go version -m` output for each case, a
# miniature hub, and stand-ins for helm, crane and go that serve its charts and
# images.
#
# Usage:
#   bash .github/scripts/tests/verify-core-module.test.sh
#
# Requires: yq (mikefarah, v4+), git, tar, awk.

set -euo pipefail

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$(cd "${TEST_DIR}/.." && pwd)"
FIXTURES="${TEST_DIR}/fixtures/core-module"

WORK=$(mktemp -d "${TMPDIR:-/tmp}/verify-core-module-test.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

failures=0
pass() { printf 'ok    %s\n' "$1"; }
fail() {
  printf 'FAIL  %s\n' "$1"
  failures=$((failures + 1))
}

# expect NAME EXPECTED ACTUAL
expect() {
  if [[ "$2" == "$3" ]]; then
    pass "$1"
  else
    fail "$1"
    printf '      expected: %s\n      actual:   %s\n' "$2" "$3"
  fi
}

# expect_line NAME FILE TEXT / expect_no_line NAME FILE TEXT
expect_line() {
  if grep -qF -- "$3" "$2"; then pass "$1"; else fail "$1"; printf '      missing: %s\n' "$3"; fi
}
expect_no_line() {
  if grep -qF -- "$3" "$2"; then fail "$1"; printf '      unexpected: %s\n' "$3"; else pass "$1"; fi
}

# count FILE TEXT: lines of FILE containing TEXT.
count() { grep -cF -- "$2" "$1" || true; }

# check NAME ROOT [ARGS...]: run the check against the hub at ROOT, writing its
# output to $WORK/NAME.out and the tool calls to $WORK/NAME.calls. Prints the
# exit status.
check() {
  local name=$1 root=$2 rc=0
  shift 2
  : > "$WORK/$name.calls"
  HUB_ROOT_DIR="$root" \
    HELM="${FIXTURES}/fake-helm" \
    CRANE="${FIXTURES}/fake-crane" \
    GO="${FIXTURES}/fake-go" \
    FAKE_LOG="$WORK/$name.calls" \
    bash "${SCRIPTS_DIR}/verify-core-module.sh" "$@" > "$WORK/$name.out" 2>&1 || rc=$?
  echo "$rc"
}

HUB="${FIXTURES}/hub"
ALPHA="extensions/providers/alpha/formula.yaml"
BETA="extensions/providers/beta/formula.yaml"
GAMMA="extensions/plugins/gamma/formula.yaml"

# --- go version -m parsing --------------------------------------------------
# One binary per case: links nothing, only the split modules, only core,
# core and api/v2, core through a replace directive, core as a replacement,
# and module paths that only share a prefix with core.
if diff -u "${FIXTURES}/go-version-m.expected" \
    <(awk -f "${SCRIPTS_DIR}/lib/core-module.awk" "${FIXTURES}/go-version-m.txt") \
    > "$WORK/classify.diff"; then
  pass "classify: every case of go-version-m.txt"
else
  fail "classify: every case of go-version-m.txt"
  sed 's/^/      /' "$WORK/classify.diff"
fi

status_of() {
  awk -f "${SCRIPTS_DIR}/lib/core-module.awk" "${FIXTURES}/go-version-m.txt" \
    | awk -F'\t' -v b="$1" '$2 == b { print $1 }'
}
expect "classify: links nothing is ok" ok "$(status_of /usr/local/bin/operator)"
expect "classify: links only the split modules is ok" ok "$(status_of /new-only)"
expect "classify: links only core is core" core "$(status_of /core-only)"
expect "classify: links core and api/v2 is mixed" mixed "$(status_of /mixed)"
expect "classify: core replaced by a local checkout is core" core "$(status_of /replaced)"
expect "classify: core replacing another module is core" core "$(status_of /replacing)"
expect "classify: the v1 module and core/v2/tools are not core" ok "$(status_of /prefix)"

expect "classify: strips the given prefix" \
  "core	/bin/x	go1.27.5	v2.0.0	-	-" \
  "$(printf '/tmp/rootfs/bin/x: go1.27.5\n\tdep\tgithub.com/openeverest/openeverest/v2\tv2.0.0\th1:x\n' \
      | awk -v strip=/tmp/rootfs -f "${SCRIPTS_DIR}/lib/core-module.awk")"

# --- one formula ------------------------------------------------------------
rc=$(check alpha "$HUB" "$HUB/$ALPHA")
out="$WORK/alpha.out"
expect "alpha: a binary linking only core passes" 0 "$rc"
expect_line "alpha: warns about the binary linking core" "$out" \
  "::warning file=${ALPHA},title=Links the OpenEverest core module::alpha [stable] oci://example.com/charts/alpha:1.0.0, image example.com/alpha:1.0, binary /manager links the OpenEverest core module github.com/openeverest/openeverest/v2 v2.0.0-alpha.2; run provider-sdk migrate, which the catalog requires right after OpenEverest 2.0.0-rc.1. OpenEverest modules linked alongside it: github.com/openeverest/monitoring-pmm/api@v0.0.0-20261110082751-22ff528eb0dc, github.com/openeverest/provider-percona-server-mongodb@(devel)."
expect_line "alpha: names a replaced core with its replacement" "$out" \
  "binary /usr/local/bin/helper links the OpenEverest core module github.com/openeverest/openeverest/v2 v2.0.0-alpha.2 => ../openeverest (devel);"
expect_no_line "alpha: no finding for a binary linking nothing" "$out" "binary /usr/local/bin/operator"
expect_no_line "alpha: no finding for a binary linking only the split modules" "$out" "binary /new-only"
expect_no_line "alpha: no finding for prefix-sharing modules" "$out" "binary /opt/prefix"
expect_no_line "alpha: no error" "$out" "::error"
expect_line "alpha: warns about an image that cannot be exported" "$out" \
  "::warning file=${ALPHA}::alpha [stable] oci://example.com/charts/alpha:1.0.0: image example.com/missing:1.0 could not be exported for linux/amd64; it was not checked for the OpenEverest core module."
expect "alpha: exports each image once, initContainers included, CRDs skipped" \
  "crane export --platform linux/amd64 example.com/alpha:1.0 -
crane export --platform linux/amd64 example.com/missing:1.0 -
crane export --platform linux/amd64 example.com/new:1.0 -
crane export --platform linux/amd64 example.com/operator:1.0 -" \
  "$(grep '^crane ' "$WORK/alpha.calls")"
expect "alpha: renders with the formula's release name and namespace" \
  "helm template provider-alpha oci://example.com/charts/alpha --version 1.0.0 --namespace everest-system" \
  "$(grep '^helm ' "$WORK/alpha.calls")"
expect_line "alpha: summary" "$out" \
  "Rendered 1 chart(s) (skipped 0); exported 3 image(s) (skipped 1); read 5 Go binary(ies)."

rc=$(ENFORCE_LEAF_CORE=true check alpha-enforced "$HUB" "$HUB/$ALPHA")
out="$WORK/alpha-enforced.out"
expect "enforced: a binary linking only core fails" 1 "$rc"
expect_line "enforced: reports it as an error" "$out" \
  "::error file=${ALPHA},title=Links the OpenEverest core module::alpha [stable] oci://example.com/charts/alpha:1.0.0, image example.com/alpha:1.0, binary /manager links"
expect_line "enforced: counts both binaries linking core" "$out" \
  "::error::2 binary(ies) fail the OpenEverest core module check."

# --- every formula ----------------------------------------------------------
rc=$(check all "$HUB")
out="$WORK/all.out"
expect "all: a mixed build fails without enforcement" 1 "$rc"
expect_line "all: reports the mixed build as an error" "$out" \
  "::error file=${BETA},title=Mixed OpenEverest core build::beta [stable] oci://example.com/charts/beta:2.0.0, image example.com/mixed:1.0, binary /mixed links both github.com/openeverest/openeverest/v2 v2.0.0-alpha.2 and github.com/openeverest/openeverest/api/v2 v2.0.0, and fails at startup with \"Double registration\" of the CRD Go types. Run provider-sdk migrate to drop the core module. OpenEverest modules linked alongside it: github.com/openeverest/monitoring-pmm/api@v0.1.0, github.com/openeverest/openeverest/provider-runtime/v2@v2.0.0, github.com/openeverest/provider-sdk@v0.5.0."
expect_line "all: names core linked as a replacement" "$out" \
  "binary /replacing links the OpenEverest core module github.com/openeverest/openeverest/v2 v2.0.0-alpha.1 (replacing github.com/acme/openeverest-fork/v2 v2.0.0);"
expect_line "all: says when no other OpenEverest module is linked" "$out" \
  "binary /replacing links the OpenEverest core module github.com/openeverest/openeverest/v2 v2.0.0-alpha.1 (replacing github.com/acme/openeverest-fork/v2 v2.0.0); run provider-sdk migrate, which the catalog requires right after OpenEverest 2.0.0-rc.1. It links no other OpenEverest module, so its own go.mod most likely requires core."
expect_line "all: reports a shared image for every formula using it" "$out" \
  "::warning file=${BETA},title=Links the OpenEverest core module::beta [stable] oci://example.com/charts/beta:2.0.0, image example.com/alpha:1.0, binary /manager links"
expect "all: exports a shared image once" 1 "$(count "$WORK/all.calls" "example.com/alpha:1.0")"
expect "all: tries a missing image once" 1 "$(count "$WORK/all.calls" "example.com/missing:1.0")"
expect_line "all: warns about a chart that does not render" "$out" \
  "::warning file=${GAMMA}::gamma [stable] oci://example.com/charts/gamma:0.1.0 does not render with its default values; its images were not checked for the OpenEverest core module."
expect_line "all: skips an extension without a chart" "$out" "skip   delta (no chart artifact)"
expect_line "all: summary" "$out" \
  "Rendered 2 chart(s) (skipped 1); exported 4 image(s) (skipped 1); read 7 Go binary(ies)."
expect_line "all: counts the mixed build only, without enforcement" "$out" \
  "::error::1 binary(ies) fail the OpenEverest core module check."

# --- --changed-since --------------------------------------------------------
REPO="$WORK/repo"
cp -R "$HUB" "$REPO"
mkdir -p "$REPO/.github/scripts"
echo '# stand-in' > "$REPO/.github/scripts/verify-core-module.sh"
git_repo() { git -C "$REPO" -c user.name=test -c user.email=test@example.com "$@"; }
git_repo init -q
git_repo add -A
git_repo commit -qm initial
echo '# bumped' >> "$REPO/$ALPHA"
echo '# notes' > "$REPO/extensions/providers/beta/README.md"
git_repo commit -qam 'bump alpha'
git_repo add -A
git_repo commit -qm 'beta readme'

rc=$(check changed "$REPO" --changed-since HEAD~2)
expect "changed: passes" 0 "$rc"
expect "changed: renders only the changed formula" \
  "helm template provider-alpha oci://example.com/charts/alpha --version 1.0.0 --namespace everest-system" \
  "$(grep '^helm ' "$WORK/changed.calls")"

rc=$(check readme "$REPO" --changed-since HEAD~1)
expect "readme: a change outside formula.yaml checks nothing" 0 "$rc"
expect_line "readme: says so" "$WORK/readme.out" "No extension formula to check."

git_repo rm -q "$BETA"
git_repo commit -qm 'remove beta'
rc=$(check removed "$REPO" --changed-since HEAD~1)
expect "removed: a deleted formula checks nothing" 0 "$rc"
expect_line "removed: says so" "$WORK/removed.out" "No extension formula to check."

echo '# changed' >> "$REPO/.github/scripts/verify-core-module.sh"
git_repo commit -qam 'change the check'
rc=$(check self "$REPO" --changed-since HEAD~1)
expect "self: passes, beta being removed" 0 "$rc"
expect_line "self: checks every extension" "$WORK/self.out" "This check changed: checking every extension."
expect "self: renders every chart" 2 "$(count "$WORK/self.calls" "helm template")"

echo
if (( failures > 0 )); then
  echo "$failures test(s) failed."
  exit 1
fi
echo "All tests passed."
