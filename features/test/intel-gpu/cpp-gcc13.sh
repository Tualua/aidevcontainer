#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
o=/opt/intel/oneapi/compiler/latest
check "icpx from PATH, not a symlink" bash -c "[ \"\$(command -v icpx)\" = $o/bin/icpx ] && [ ! -e /usr/local/bin/icpx ]"
check "libsycl next to icpx (meson: <bin>/../lib)" bash -c 'ls "$(dirname "$(command -v icpx)")"/../lib/libsycl.so'
check "icx.cfg -> gcc 13" grep -qx -- "--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/13" $o/bin/icx.cfg
check "icpx.cfg -> gcc 13" grep -qx -- "--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/13" $o/bin/icpx.cfg
check "gcc 13 still default" bash -c 'gcc -dumpversion | grep -q "^13"'
check "clang 19 not shadowed by oneAPI" bash -c 'clang --version | grep -q "version 19\."'
check "lld not shadowed by oneAPI" bash -c 'case "$(command -v ld.lld)" in /opt/intel/*) exit 1;; esac'
check "run-clang-tidy from LLVM, not oneAPI" bash -c 'case "$(command -v run-clang-tidy)" in /opt/intel/*) exit 1;; esac'
check "icx C with stdatomic" bash -c 'd=$(mktemp -d) && printf "#include <stdatomic.h>\nint main(void){atomic_int a=1;return atomic_load(&a)-1;}\n" > "$d/a.c" && icx "$d/a.c" -o "$d/a" && "$d/a"'
check "icpx uses libstdc++ 13" bash -c 'icpx -v -x c++ -E /dev/null 2>&1 | grep -q "include/c++/13"'
check "sycl hello on cpu (gcc 13)" bash -c 'd=$(mktemp -d) && cat > "$d/h.cpp" <<CPP
#include <atomic>
#include <sycl/sycl.hpp>
int main(){ std::atomic<int> z{0}; sycl::queue q{sycl::cpu_selector_v}; int *a = sycl::malloc_shared<int>(4, q);
  q.parallel_for(4, [=](sycl::id<1> i){ a[i] = i * 2; }).wait(); return a[3] == 6 ? z.load() : 1; }
CPP
icpx -fsycl "$d/h.cpp" -o "$d/h" && "$d/h"'
check "icpx + lld" bash -c 'd=$(mktemp -d) && echo "int main(){}" > "$d/m.cpp" && icpx -fuse-ld=lld "$d/m.cpp" -o "$d/m" && "$d/m"'
echo "oneAPI bin: $(ls $o/bin | tr '\n' ' ')"
reportResults
