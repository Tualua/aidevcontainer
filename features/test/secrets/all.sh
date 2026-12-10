#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "sops" sops --version --disable-version-check
check "age" age --version
check "bao" bao version
check "vault" vault version
check "bao completion" test -s /etc/bash_completion.d/bao
reportResults
