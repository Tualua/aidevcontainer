#!/usr/bin/env bash
. "$(dirname "$0")/common.sh"

# Molecule и ansible-lint должны видеть тот же ansible-core, что и ansible-playbook: в базе
# ansible-core, ansible-lint и yamllint — отдельные uv tool-окружения с последними версиями.
# Здесь они заменяются одним окружением с версиями проекта (как pip install в одном venv в CI).
command -v uv >/dev/null || { echo "ansible: нужен uv (образ ghcr.io/tualua/aidev)" >&2; exit 1; }
export UV_TOOL_DIR=/opt/uv-tools UV_TOOL_BIN_DIR=/usr/local/bin UV_PYTHON_INSTALL_DIR=/opt/uv-python \
    UV_CACHE_DIR=/tmp/uv-cache-ansible

# req NAME VERSION → требование pip; пусто для none
req() {
    case "$2" in
        none) ;;
        latest|"") echo "$1" ;;
        *) echo "$1==$2" ;;
    esac
}

core="$(req ansible-core "${ANSIBLECORE:-latest}")"
[ -n "$core" ] || { echo "ansible: ansibleCore не может быть none" >&2; exit 1; }

drivers="${MOLECULEDRIVERS:-docker}"; drivers="${drivers// /}"
plugins="$(req "molecule-plugins${drivers:+[$drivers]}" "${MOLECULEPLUGINS:-latest}")"

args=()
for spec_exe in \
    "$(req molecule "${MOLECULE:-latest}")|molecule" \
    "${plugins}|" \
    "$(req ansible-lint "${ANSIBLELINT:-latest}")|ansible-lint" \
    "$(req yamllint "${YAMLLINT:-latest}")|yamllint" \
    "$(req antsibull-changelog "${ANTSIBULLCHANGELOG:-none}")|antsibull-changelog"; do
    spec="${spec_exe%%|*}" exe="${spec_exe#*|}"
    [ -n "$spec" ] || continue
    args+=(--with "$spec")
    [ -n "$exe" ] && args+=(--with-executables-from "$exe")
done
# shellcheck disable=SC2086  # список пакетов через пробел
for p in ${EXTRAPACKAGES:-}; do args+=(--with "$p"); done
[ -n "${PYTHON:-}" ] && args+=(--python "$PYTHON")

for t in ansible-core ansible-lint yamllint antsibull-changelog molecule; do
    uv tool uninstall "$t" >/dev/null 2>&1 || true
done
# Каталог окружения — по имени основного пакета (ansible-core); его bin в PATH задаёт containerEnv
# feature: иначе ansible-lint на каждом запуске пишет «PATH altered to include .../bin».
uv tool install "$core" "${args[@]}"
rm -rf "$UV_CACHE_DIR"

ansible --version | head -n1
for c in molecule ansible-lint yamllint antsibull-changelog; do
    command -v "$c" >/dev/null && echo "$c: $("$c" --version 2>&1 | head -n1)"
done
true
