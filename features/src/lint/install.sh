#!/usr/bin/env bash
. "$(dirname "$0")/common.sh"

go="$(command -v go || echo /usr/local/go/bin/go)"
# go_install MODULE/CMD VERSION — сборка в /usr/local/bin, кэши во временных каталогах
go_install() {
    [ -x "$go" ] || { echo "lint: для $1@$2 нужен Go (образ ghcr.io/tualua/aidev)" >&2; exit 1; }
    GOBIN=/usr/local/bin GOPATH=/tmp/lint-gopath GOCACHE=/tmp/lint-gocache GOFLAGS=-modcacherw \
        "$go" install "$1@$2"
    rm -rf /tmp/lint-gopath /tmp/lint-gocache
}
is_release() { [[ "$1" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]]; }

# gh_tool REPO NAME VERSION MODULE — релиз GoReleaser (NAME_V_linux_ARCH.tar.gz + NAME_V_checksums.txt) или go install
gh_tool() {
    local repo="$1" name="$2" v="$3" mod="$4"
    [ "$v" = none ] && return 0
    [ "$v" = latest ] && v="$(gh_latest_tag "$repo")"
    if is_release "$v"; then
        v="${v#v}"; local f="${name}_${v}_linux_${ARCH}.tar.gz"
        local base="https://github.com/$repo/releases/download/v$v"
        fetch "$base/$f" "/tmp/$f" "$(sha_from "$base/${name}_${v}_checksums.txt" "$f")"
        tar -C /usr/local/bin -xzf "/tmp/$f" "$name" && rm "/tmp/$f"
    else
        go_install "$mod" "$v"
    fi
}

gh_tool rhysd/actionlint actionlint "${ACTIONLINT:-latest}" github.com/rhysd/actionlint/cmd/actionlint
gh_tool securego/gosec  gosec      "${GOSEC:-latest}"      github.com/securego/gosec/v2/cmd/gosec

v="${GOVULNCHECK:-latest}"
if [ "$v" != none ]; then
    [ "$v" = latest ] || v="v${v#v}"
    go_install golang.org/x/vuln/cmd/govulncheck "$v"
fi

v="${REUSE:-latest}"
if [ "$v" != none ]; then
    command -v uv >/dev/null || { echo "lint: для reuse нужен uv (образ ghcr.io/tualua/aidev)" >&2; exit 1; }
    export UV_TOOL_DIR=/opt/uv-tools UV_TOOL_BIN_DIR=/usr/local/bin UV_PYTHON_INSTALL_DIR=/opt/uv-python \
        UV_CACHE_DIR=/tmp/uv-cache-lint
    spec=reuse; [ "$v" != latest ] && spec="reuse==$v"
    uv tool install --force "$spec"
    rm -rf "$UV_CACHE_DIR"
fi

for t in actionlint gosec govulncheck reuse; do
    command -v "$t" >/dev/null && echo "lint: $t $("$t" --version 2>&1 | head -n1)"
done
true
