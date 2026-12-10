#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "terraform" terraform version
check "tofu" tofu version
check "packer" packer version
check "packer completion" test -s /etc/bash_completion.d/packer
reportResults
