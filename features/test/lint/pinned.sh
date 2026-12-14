#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "actionlint 1.7.12" bash -c 'actionlint --version | grep -q "^1\.7\.12"'
check "gosec pseudo-version (go install)" bash -c 'go version -m "$(command -v gosec)" | grep -q "v2\.29\.1-0\.20260914113419-9e8e5d91f2f3"'
check "reuse 6.2.0" bash -c 'reuse --version | grep -q "6\.2\.0"'
check "no govulncheck" bash -c '! command -v govulncheck'
check "shfmt 3.13.1" bash -c '[ "$(shfmt --version)" = v3.13.1 ]'
reportResults
