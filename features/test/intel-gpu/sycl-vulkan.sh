#!/usr/bin/env bash
set -e
source dev-container-features-test-lib
check "icpx in PATH (containerEnv)" bash -c '[ "$(command -v icpx)" = /opt/intel/oneapi/compiler/latest/bin/icpx ]'
check "icpx 2026.1" bash -c 'icpx --version | grep -q "Compiler 2026\.1"'
check "ocloc" which ocloc
# без GPU: SYCL на CPU-устройстве OpenCL (libintelocl + tbb из ld.so.cache, без setvars.sh)
check "sycl-ls cpu" bash -c 'sycl-ls | grep -q "opencl:cpu"'
check "sycl hello on cpu" bash -c 'd=$(mktemp -d) && cat > "$d/h.cpp" <<CPP
#include <sycl/sycl.hpp>
int main(){ sycl::queue q{sycl::cpu_selector_v}; int *a = sycl::malloc_shared<int>(4, q);
  q.parallel_for(4, [=](sycl::id<1> i){ a[i] = i * 2; }).wait(); return a[3] == 6 ? 0 : 1; }
CPP
icpx -fsycl "$d/h.cpp" -o "$d/h" && "$d/h"'
check "vulkaninfo (lavapipe)" bash -c 'vulkaninfo --summary 2>/dev/null | grep -qi "llvmpipe\|deviceName"'
check "glslc" bash -c 'd=$(mktemp -d) && printf "#version 450\nlayout(local_size_x=1) in;\nvoid main(){}\n" > "$d/s.comp" && glslc "$d/s.comp" -o "$d/s.spv" && spirv-val "$d/s.spv"'
check "pkg-config devel" pkg-config --exists vulkan libva libva-drm libdrm vpl level-zero OpenCL
reportResults
