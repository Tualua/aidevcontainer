#!/usr/bin/env bash
. "$(dirname "$0")/common.sh"

# sops
v="${SOPS:-latest}"
if [ "$v" != none ]; then
    [ "$v" = latest ] && v="$(gh_latest_tag getsops/sops)"
    v="v${v#v}"; f="sops-${v}.linux.${ARCH}"
    base="https://github.com/getsops/sops/releases/download/${v}"
    fetch "$base/$f" /usr/local/bin/sops "$(sha_from "$base/sops-${v}.checksums.txt" "$f")"
    chmod 0755 /usr/local/bin/sops
    sops --version --disable-version-check
fi

# age: файла с суммами upstream не публикует, sha256 берётся из digest ассета (GitHub API)
v="${AGE:-latest}"
if [ "$v" != none ]; then
    [ "$v" = latest ] && v="$(gh_latest_tag FiloSottile/age)"
    v="v${v#v}"; f="age-${v}-linux-${ARCH}.tar.gz"
    sha="$(curl -fsSL "https://api.github.com/repos/FiloSottile/age/releases/tags/${v}" \
        | jq -r --arg f "$f" '.assets[] | select(.name == $f) | .digest // "" | sub("^sha256:"; "")')"
    [ -n "$sha" ] || { echo "secrets: нет sha256 для $f в GitHub API" >&2; exit 1; }
    fetch "https://github.com/FiloSottile/age/releases/download/${v}/$f" "/tmp/$f" "$sha"
    tar -C /usr/local/bin --strip-components=1 -xzf "/tmp/$f" age/age age/age-keygen && rm "/tmp/$f"
    age --version
fi

# OpenBao CLI
v="${OPENBAO:-none}"
if [ "$v" != none ]; then
    [ "$v" = latest ] && v="$(gh_latest_tag openbao/openbao)"
    v="${v#v}"; f="openbao_${v}_linux_${ARCH}.tar.gz"
    base="https://github.com/openbao/openbao/releases/download/v${v}"
    fetch "$base/$f" "/tmp/$f" "$(sha_from "$base/checksums.txt" "$f")"
    tar -C /usr/local/bin -xzf "/tmp/$f" bao && rm "/tmp/$f"
    echo 'complete -C /usr/local/bin/bao bao' > /etc/bash_completion.d/bao
    bao version
fi

# HashiCorp Vault CLI
v="${VAULT:-none}"
if [ "$v" != none ]; then
    [ "$v" = latest ] && v="$(curl -fsSL https://checkpoint-api.hashicorp.com/v1/check/vault | jq -r .current_version)"
    v="${v#v}"; f="vault_${v}_linux_${ARCH}.zip"
    base="https://releases.hashicorp.com/vault/${v}"
    fetch "$base/$f" "/tmp/$f" "$(sha_from "$base/vault_${v}_SHA256SUMS" "$f")"
    unzip -o -q "/tmp/$f" vault -d /usr/local/bin && rm "/tmp/$f"
    echo 'complete -C /usr/local/bin/vault vault' > /etc/bash_completion.d/vault
    vault version
fi
