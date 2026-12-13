#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "clang 19" bash -c 'clang --version | grep -q "version 19\."'
check "clang-tidy 19" bash -c 'clang-tidy --version | grep -q "version 19\."'
check "clangd 19" bash -c 'clangd --version | grep -q "version 19\."'
check "gcc 13" bash -c 'gcc -dumpversion | grep -q "^13"'
check "g++ 13" bash -c 'g++ -dumpversion | grep -q "^13"'
check "cc -> gcc 13" bash -c 'cc -dumpversion | grep -q "^13"'
check "no cppcheck (tools=false)" bash -c '! command -v cppcheck'
check "clang 19 asan" bash -c 'd=$(mktemp -d) && echo "int main(void){return 0;}" > "$d/a.c" && clang -fsanitize=address "$d/a.c" -o "$d/a" && "$d/a"'
reportResults
