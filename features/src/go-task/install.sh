#!/usr/bin/env bash
. "$(dirname "$0")/common.sh"

v="${VERSION:-latest}"
[ "$v" = latest ] && v="$(gh_latest_tag go-task/task)"
v="v${v#v}"
f="task_linux_${ARCH}.tar.gz"
base="https://github.com/go-task/task/releases/download/${v}"
fetch "$base/$f" "/tmp/$f" "$(sha_from "$base/task_checksums.txt" "$f")"
tar -C /usr/local/bin -xzf "/tmp/$f" task && rm "/tmp/$f"

bash_completion task task --completion bash
install -d /usr/local/share/zsh/site-functions      # в fpath zsh Ubuntu по умолчанию
task --completion zsh > /usr/local/share/zsh/site-functions/_task

task --version
