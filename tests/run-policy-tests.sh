#!/usr/bin/env bash
# =============================================================================
# tests/run-policy-tests.sh
# Proves the OPA policy gate in both directions. Needs Conftest only: no Azure
# credentials and no Terraform.
#
#   tests/fixtures/compliant/*.json     every file must PASS
#   tests/fixtures/noncompliant/*.json  every file must FAIL, checked one by one
#
# A noncompliant fixture counts as failing only when Conftest reports at least
# one policy violation (a "FAIL" line). Conftest also exits 1 on a broken JSON
# file or a policy that does not compile, so the exit code alone is not enough.
#
# Exit code: 0 when every fixture behaves as expected, 1 otherwise.
# =============================================================================
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

POLICY_DIR="policies"
NAMESPACE="crossborder.storage"
COMPLIANT_DIR="tests/fixtures/compliant"
NONCOMPLIANT_DIR="tests/fixtures/noncompliant"

if ! command -v conftest >/dev/null 2>&1; then
  echo "ERROR: conftest is not installed. See https://www.conftest.dev/install/"
  exit 1
fi

echo "Using $(conftest --version | head -n 1)"

problems=0

run_conftest() {
  conftest test "$1" --policy "$POLICY_DIR" --namespace "$NAMESPACE" --no-color 2>&1
}

count_violations() {
  grep -c '^FAIL' <<<"$1" || true
}

# Indents Conftest's own output under the fixture it belongs to.
indent() {
  sed 's/^/             /'
}

shopt -s nullglob
compliant=("$COMPLIANT_DIR"/*.json)
noncompliant=("$NONCOMPLIANT_DIR"/*.json)
shopt -u nullglob

# An empty folder would make this script pass without testing anything.
if [ "${#compliant[@]}" -eq 0 ]; then
  echo "ERROR: no fixtures found in $COMPLIANT_DIR"
  exit 1
fi
if [ "${#noncompliant[@]}" -eq 0 ]; then
  echo "ERROR: no fixtures found in $NONCOMPLIANT_DIR"
  exit 1
fi

echo
echo "Compliant fixtures (each must pass):"
for fixture in "${compliant[@]}"; do
  output="$(run_conftest "$fixture")"
  status=$?
  if [ "$status" -eq 0 ]; then
    echo "  ok       $fixture"
  else
    echo "  PROBLEM  $fixture was rejected but must pass:"
    indent <<<"$output"
    problems=$((problems + 1))
  fi
done

echo
echo "Noncompliant fixtures (each must fail with at least one violation):"
for fixture in "${noncompliant[@]}"; do
  output="$(run_conftest "$fixture")"
  status=$?
  violations="$(count_violations "$output")"
  if [ "$status" -ne 0 ] && [ "$violations" -gt 0 ]; then
    echo "  ok       $fixture ($violations violation(s))"
  elif [ "$status" -eq 0 ]; then
    echo "  PROBLEM  $fixture passed but must fail: no rule caught it"
    problems=$((problems + 1))
  else
    echo "  PROBLEM  $fixture: Conftest stopped with an error instead of a policy violation:"
    indent <<<"$output"
    problems=$((problems + 1))
  fi
done

echo
if [ "$problems" -gt 0 ]; then
  echo "FAILED: $problems fixture(s) did not behave as expected."
  exit 1
fi

echo "PASSED: ${#compliant[@]} compliant and ${#noncompliant[@]} noncompliant fixture(s) behaved as expected."
