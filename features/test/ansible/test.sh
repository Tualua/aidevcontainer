#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "ansible-playbook" ansible-playbook --version
check "molecule" molecule --version
check "molecule docker driver" bash -c 'molecule drivers | grep -qw docker'
check "ansible-lint" ansible-lint --version
check "yamllint" yamllint --version
check "ansible-lint без WARNING о PATH" bash -c "! ansible-lint --version 2>&1 | grep -q \"PATH altered\""
# molecule и ansible-lint работают в том же окружении, что и ansible-playbook
check "one env" bash -c '[ "$(dirname "$(readlink -f "$(command -v molecule)")")" = "$(dirname "$(readlink -f "$(command -v ansible-playbook)")")" ]'
check "one env lint" bash -c '[ "$(dirname "$(readlink -f "$(command -v ansible-lint)")")" = "$(dirname "$(readlink -f "$(command -v ansible-playbook)")")" ]'
reportResults
