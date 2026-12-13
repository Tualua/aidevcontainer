#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "actionlint" actionlint --version
check "gosec" gosec --version
check "govulncheck" govulncheck -version
check "reuse" reuse --version
check "actionlint finds error" bash -c 'd=$(mktemp -d) && mkdir -p "$d/.github/workflows" && printf "on: push\njobs:\n  a:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo \${{ github.nope }}\n" > "$d/.github/workflows/w.yml" && cd "$d" && ! actionlint >/dev/null 2>&1'
check "gosec scans" bash -c 'd=$(mktemp -d) && cd "$d" && printf "module t\n\ngo 1.22\n" > go.mod && printf "package main\nfunc main(){}\n" > m.go && gosec -quiet ./...'
check "reuse lint on empty repo fails" bash -c 'd=$(mktemp -d) && cd "$d" && echo x > a.txt && ! reuse lint >/dev/null 2>&1'
check "binaries not in HOME" bash -c '[ "$(readlink -f "$(command -v reuse)")" != "${HOME}"* ]'
reportResults
