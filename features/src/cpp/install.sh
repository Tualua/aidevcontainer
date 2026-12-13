#!/usr/bin/env bash
. "$(dirname "$0")/common.sh"

# Версия по умолчанию — та, на которую указывает метапакет Ubuntu (clang → clang-21, gcc → gcc-15)
distro_ver() { apt-cache depends "$1" | sed -n "s/^ *Depends: $1-\([0-9][0-9]*\)\$/\1/p" | head -n1; }

pkgs=(build-essential meson ninja-build cmake nasm ccache gdb xxd pkg-config)
[ "${TOOLS:-true}" = true ] && pkgs+=(cppcheck iwyu gcovr lcov)
apt_install "${pkgs[@]}"

llvm="${LLVM:-default}"
if [ "$llvm" != none ]; then
    [ "$llvm" = default ] && llvm="$(distro_ver clang)"
    [ -n "$llvm" ] || { echo "cpp: не удалось определить версию clang Ubuntu" >&2; exit 1; }
    apt_install "clang-$llvm" "clang-tidy-$llvm" "clang-format-$llvm" "clangd-$llvm" "lld-$llvm" \
        "llvm-$llvm" "libclang-rt-$llvm-dev"
    # имена без суффикса — в /usr/local/bin (раньше /usr/bin в PATH), пакеты Ubuntu не трогаем
    for t in clang clang++ clang-tidy clang-format clangd clang-apply-replacements run-clang-tidy \
             ld.lld lld llvm-ar llvm-nm llvm-ranlib llvm-objdump llvm-symbolizer llvm-cov llvm-profdata; do
        [ -e "/usr/lib/llvm-$llvm/bin/$t" ] && ln -sf "/usr/lib/llvm-$llvm/bin/$t" "/usr/local/bin/$t"
    done
    clang --version | head -n1
fi

gcc="${GCC:-default}"
if [ "$gcc" != default ]; then
    apt_install "gcc-$gcc" "g++-$gcc"
    for t in gcc g++ cpp gcc-ar gcc-nm gcc-ranlib gcov gcov-dump gcov-tool; do
        [ -e "/usr/bin/$t-$gcc" ] && ln -sf "/usr/bin/$t-$gcc" "/usr/local/bin/$t"
    done
    ln -sf "/usr/bin/g++-$gcc" /usr/local/bin/c++
    ln -sf "/usr/bin/gcc-$gcc" /usr/local/bin/cc
fi
apt_cleanup
gcc --version | head -n1
meson --version
