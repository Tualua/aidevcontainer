#!/usr/bin/env bash
. "$(dirname "$0")/common.sh"

devel="${DEVEL:-false}"
neo="${NEO:-distro}"
lz="${LEVELZERO:-distro}"
debs=/tmp/intel-gpu-debs
mkdir -p "$debs"

# gh_debs REPO TAG JQ-REGEX — .deb-ассеты релиза в $debs, sha256 из digest ассета (GitHub API)
gh_debs() {
    local json; json="$(curl -fsSL "https://api.github.com/repos/$1/releases/tags/$2")"
    jq -r --arg re "$3" '.assets[] | select(.name | test($re)) | "\(.browser_download_url) \(.name) \(.digest // "")"' <<<"$json" \
        | while read -r url name dg; do
            [ -n "$dg" ] || { echo "intel-gpu: нет sha256 для $name в GitHub API" >&2; exit 1; }
            fetch "$url" "$debs/$name" "${dg#sha256:}"
        done
}
need_amd64() { [ "$ARCH" = amd64 ] || { echo "intel-gpu: $1 из релизов Intel есть только для amd64" >&2; exit 1; }; }

pkgs=()
if [ "${COMPUTE:-true}" = true ]; then
    pkgs+=(ocl-icd-libopencl1)
    [ "$neo" = distro ] && pkgs+=(intel-opencl-icd libze-intel-gpu1)
    [ "$lz" = distro ] && pkgs+=(libze1)
    [ "$devel" = true ] && pkgs+=(opencl-headers ocl-icd-opencl-dev)
    [ "$devel" = true ] && [ "$lz" = distro ] && pkgs+=(libze-dev)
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

# NEO (compute-runtime) + gmmlib + IGC той версии, что указана в описании релиза NEO
if [ "$neo" != distro ]; then
    need_amd64 NEO
    [ "$neo" = latest ] && neo="$(gh_latest_tag intel/compute-runtime)"
    gh_debs intel/compute-runtime "$neo" '^(intel-opencl-icd|libze-intel-gpu1|intel-ocloc|libigdgmm12)_[^-]*(-[0-9]+)?_amd64\.deb$'
    igc="$(curl -fsSL "https://api.github.com/repos/intel/compute-runtime/releases/tags/$neo" | jq -r .body \
        | grep -oE 'intel-graphics-compiler/releases/download/[^/]+/' | head -n1 | cut -d/ -f4)"
    [ -n "$igc" ] || { echo "intel-gpu: в описании релиза NEO $neo нет ссылки на IGC" >&2; exit 1; }
    gh_debs intel/intel-graphics-compiler "$igc" '^intel-igc-(core|opencl)-2_.*_amd64\.deb$'
fi

# Загрузчик Level Zero: сборка под самую новую Ubuntu из релиза (u24.04 и т.п.)
if [ "$lz" != distro ]; then
    need_amd64 "Level Zero"
    [ "$lz" = latest ] && lz="$(gh_latest_tag oneapi-src/level-zero)"
    lz="v${lz#v}"
    json="$(curl -fsSL "https://api.github.com/repos/oneapi-src/level-zero/releases/tags/$lz")"
    for p in libze1 $([ "$devel" = true ] && echo libze-dev); do
        name="$(jq -r --arg p "$p" '[.assets[].name | select(test("^" + $p + "_.*\\+u[0-9.]+_amd64\\.deb$"))] | sort | last // ""' <<<"$json")"
        [ -n "$name" ] || { echo "intel-gpu: нет $p в релизе level-zero $lz" >&2; exit 1; }
        re="${name//./\\.}"; re="${re//+/\\+}"
        gh_debs oneapi-src/level-zero "$lz" "^$re\$"
    done
fi

if compgen -G "$debs/*.deb" >/dev/null; then pkgs+=("$debs"/*.deb); fi
[ ${#pkgs[@]} -gt 0 ] && apt_install "${pkgs[@]}"
rm -rf "$debs"
ldconfig   # IGC из релиза ставится в /usr/local/lib без триггера ldconfig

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
    # ocloc для AOT: из NEO-релиза, если он выбран, иначе пакет Ubuntu
    if command -v ocloc >/dev/null; then apt_install "$pkg"; else apt_install "$pkg" intel-ocloc; fi
    # Без setvars.sh: compiler/latest/bin в PATH через containerEnv (не симлинками: meson ищет libsycl
    # в <каталог icpx>/../lib), библиотеки (sycl, umf, hwloc из tcm, tbb для CPU OpenCL) в ld.so.cache.
    # CPU OpenCL ICD (/etc/OpenCL/vendors/intel64.icd) регистрирует сам пакет.
    r=/opt/intel/oneapi
    printf '%s\n' "$r/compiler/latest/lib" "$r/umf/latest/lib" "$r/tcm/latest/lib" "$r/tbb/latest/lib" \
        > /etc/ld.so.conf.d/zz-intel-oneapi.conf
    ldconfig 2>/dev/null
    # icx/icpx ищут GCC по префиксу gcc из PATH; при gcc в /usr/local/bin (feature cpp, gcc: 13)
    # это /usr/local/lib/gcc, которого нет (crtbeginS.o, <atomic> not found). Явный каталог текущего gcc.
    if command -v gcc >/dev/null; then
        gdir="$(dirname "$(gcc -print-libgcc-file-name)")"
        for b in icx icpx; do echo "--gcc-install-dir=$gdir" > "$r/compiler/latest/bin/$b.cfg"; done
        echo "intel-gpu: icx/icpx --gcc-install-dir=$gdir"
    fi
    "$r/compiler/latest/bin/icpx" --version | head -n1
fi
apt_cleanup
command -v ocloc >/dev/null && echo "intel-gpu: ocloc $(ocloc query OCL_DRIVER_VERSION 2>/dev/null | tail -n1)"

getent group render >/dev/null || groupadd -r render
usermod -aG video,render "$REMOTE_USER"
install -m 0755 "$(dirname "$0")/aidev-device-groups" /usr/local/bin/aidev-device-groups
