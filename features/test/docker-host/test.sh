#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "docker cli" docker --version
check "buildx" docker buildx version
check "compose" docker compose version
check "device-groups" test -x /usr/local/bin/aidev-device-groups
reportResults
