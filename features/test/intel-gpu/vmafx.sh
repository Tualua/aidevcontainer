#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "ocloc = NEO 26.35.39758.10" bash -c '[ "$(ocloc query OCL_DRIVER_VERSION 2>/dev/null | tail -n1)" = 26.35.39758.10 ]'
check "intel-opencl-icd from NEO" bash -c 'dpkg-query -W -f "\${Version}" intel-opencl-icd | grep -q "^26\.35\.39758\.10"'
check "libze-intel-gpu1 from NEO" bash -c 'dpkg-query -W -f "\${Version}" libze-intel-gpu1 | grep -q "^26\.35\.39758\.10"'
check "IGC 2.41.5" bash -c 'dpkg-query -W -f "\${Version}\\n" intel-igc-core-2 intel-igc-opencl-2 | grep -c "^2\.41\.5" | grep -q 2'
check "gmmlib 22.10.0" bash -c 'dpkg-query -W -f "\${Version}" libigdgmm12 | grep -q "^22\.10\.0"'
check "libigc in ld.so.cache" bash -c 'ldconfig -p | grep -q "libigc.so.2 "'
check "no Ubuntu libigc2" bash -c '! dpkg-query -W -f "\${Status}" libigc2 2>/dev/null | grep -q "install ok"'
check "Level Zero loader 1.34.0" bash -c 'dpkg-query -W -f "\${Version}" libze1 | grep -q "^1\.34\.0"'
check "level-zero.pc 1.34.0" bash -c 'pkg-config --modversion level-zero | grep -q "^1\.34\.0"'
check "icpx 2026.1" bash -c 'icpx --version | grep -q "Compiler 2026\.1"'
check "sycl hello on cpu" bash -c 'd=$(mktemp -d) && cat > "$d/h.cpp" <<CPP
#include <sycl/sycl.hpp>
int main(){ sycl::queue q{sycl::cpu_selector_v}; int *a = sycl::malloc_shared<int>(4, q);
  q.parallel_for(4, [=](sycl::id<1> i){ a[i] = i * 2; }).wait(); return a[3] == 6 ? 0 : 1; }
CPP
icpx -fsycl "$d/h.cpp" -o "$d/h" && "$d/h"'
check "ocloc AOT compiles OpenCL kernel" bash -c 'd=$(mktemp -d) && echo "kernel void k(global int *a){ a[get_global_id(0)] = 1; }" > "$d/k.cl" && cd "$d" && ocloc compile -file k.cl -device dg2 -q >/dev/null 2>&1 && ls "$d" | grep -q "\.bin$"'
check "vulkaninfo (lavapipe)" bash -c 'vulkaninfo --summary 2>/dev/null | grep -qi "llvmpipe\|deviceName"'
reportResults
