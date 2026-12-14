#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
for t in meson ninja cmake nasm ccache gdb xxd clang clang++ clang-tidy clang-format clangd ld.lld cppcheck include-what-you-use gcovr lcov; do
    check "$t" which "$t"
done
check "clang = distro default" bash -c '[ "$(readlink -f "$(command -v clang)")" = "$(readlink -f /usr/bin/clang)" ]'
check "meson+ninja build (gcc)" bash -c 'd=$(mktemp -d) && cd "$d" && printf "project(\x27t\x27,\x27c\x27)\nexecutable(\x27t\x27,\x27t.c\x27)\n" > meson.build \
    && echo "int main(void){return 0;}" > t.c && meson setup b >/dev/null && ninja -C b >/dev/null && ./b/t'
check "clang asan" bash -c 'd=$(mktemp -d) && echo "int main(void){return 0;}" > "$d/a.c" && clang -fsanitize=address,undefined "$d/a.c" -o "$d/a" && "$d/a"'
check "no extra clang-format (default)" bash -c '[ "$(readlink -f "$(command -v clang-format)")" != /opt/uv-tools* ]'
reportResults
