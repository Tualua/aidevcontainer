#!/usr/bin/env bash
. "$(dirname "$0")/common.sh"

devel="${DEVEL:-false}"
pkgs=()
if [ "${COMPUTE:-true}" = true ]; then
    pkgs+=(intel-opencl-icd libze-intel-gpu1 libze1 ocl-icd-libopencl1)
    [ "$devel" = true ] && pkgs+=(libze-dev opencl-headers ocl-icd-opencl-dev)
fi
if [ "${MEDIA:-true}" = true ]; then
    pkgs+=(intel-media-va-driver-non-free libva-drm2 vainfo libvpl2 libmfx-gen1.2)
    [ "$devel" = true ] && pkgs+=(libva-dev libdrm-dev libvpl-dev)
fi
if [ "${VULKAN:-false}" = true ]; then
    pkgs+=(libvulkan1 mesa-vulkan-drivers vulkan-tools)
    [ "$devel" = true ] && pkgs+=(libvulkan-dev glslc glslang-tools spirv-tools)
fi
[ "${TOOLS:-true}" = true ] && pkgs+=(clinfo intel-gpu-tools)
[ ${#pkgs[@]} -gt 0 ] && apt_install "${pkgs[@]}"

# SYCL: Intel oneAPI DPC++ из репозитория Intel (ключ сверяется по отпечатку)
v="${SYCL:-none}"
if [ "$v" != none ]; then
    fpr=E9BF0AFC46D6E8B7DA5882F1BAC6F0C353D04109   # Intel Software Products signing key
    key=/usr/share/keyrings/intel-oneapi.gpg
    apt_install gnupg
    curl -fsSL https://apt.repos.intel.com/intel-gpg-keys/GPG-PUB-KEY-INTEL-SW-PRODUCTS.PUB | gpg --dearmor > "$key"
    gpg --show-keys --with-colons "$key" | grep -q "^fpr:*:$fpr:" \
        || { echo "intel-gpu: в ключе Intel нет отпечатка $fpr" >&2; exit 1; }
    echo "deb [signed-by=$key] https://apt.repos.intel.com/oneapi all main" > /etc/apt/sources.list.d/intel-oneapi.list
    apt-get update
    pkg=intel-oneapi-compiler-dpcpp-cpp; [ "$v" != latest ] && pkg="$pkg-$v"
    apt_install "$pkg" intel-ocloc
    # Без setvars.sh: команды в PATH, библиотеки (sycl, umf, hwloc из tcm, tbb для CPU OpenCL) в ld.so.cache.
    # CPU OpenCL ICD (/etc/OpenCL/vendors/intel64.icd) регистрирует сам пакет.
    r=/opt/intel/oneapi
    for b in icpx icx sycl-ls; do ln -sf "$r/compiler/latest/bin/$b" "/usr/local/bin/$b"; done
    printf '%s\n' "$r/compiler/latest/lib" "$r/umf/latest/lib" "$r/tcm/latest/lib" "$r/tbb/latest/lib" \
        > /etc/ld.so.conf.d/zz-intel-oneapi.conf
    ldconfig 2>/dev/null
    icpx --version | head -n1
fi
apt_cleanup

getent group render >/dev/null || groupadd -r render
usermod -aG video,render "$REMOTE_USER"
install -m 0755 "$(dirname "$0")/aidev-device-groups" /usr/local/bin/aidev-device-groups
