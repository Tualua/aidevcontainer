#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "task" task --version
check "zsh completion" test -s /usr/local/share/zsh/site-functions/_task
check "bash completion" test -s /etc/bash_completion.d/task
check "taskfile run" bash -c 'd=$(mktemp -d) && printf "version: \"3\"\ntasks:\n  hi:\n    cmds: [echo task-ok]\n" > "$d/Taskfile.yml" && task -d "$d" hi | grep -q task-ok'
check "zsh fpath" zsh -c '(( ${fpath[(Ie)/usr/local/share/zsh/site-functions]} ))'
reportResults
