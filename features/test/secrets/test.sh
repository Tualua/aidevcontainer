#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "sops" sops --version --disable-version-check
check "age" age --version
check "age-keygen" age-keygen --version
check "age roundtrip" bash -c 'd=$(mktemp -d) && age-keygen -o "$d/k" 2>/dev/null && echo secret-ok | age -r "$(age-keygen -y "$d/k")" | age -d -i "$d/k" | grep -q secret-ok'
check "sops age roundtrip" bash -c 'd=$(mktemp -d) && age-keygen -o "$d/k" 2>/dev/null && printf "pw: secret-ok\n" > "$d/s.yaml" && SOPS_AGE_KEY_FILE="$d/k" sops -e -i --age "$(age-keygen -y "$d/k")" "$d/s.yaml" && grep -q ENC "$d/s.yaml" && SOPS_AGE_KEY_FILE="$d/k" sops -d "$d/s.yaml" | grep -q secret-ok'
check "no bao by default" bash -c '! command -v bao'
check "no vault by default" bash -c '! command -v vault'
reportResults
