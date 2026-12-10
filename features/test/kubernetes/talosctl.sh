#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "kubectl" kubectl version --client
check "talosctl" talosctl version --client --short
check "talosctl completion" test -s /etc/bash_completion.d/talosctl
reportResults
