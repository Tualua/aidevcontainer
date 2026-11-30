#!/usr/bin/env bash
. "$(dirname "$0")/common.sh"

# Только клиент: демон — на хосте, сокет пробрасывает проект (mounts в devcontainer.json).
# Репозиторий Docker: в Ubuntu docker.io отстаёт, а buildx/compose там — отдельные старые пакеты.
. /etc/os-release
apt_install ca-certificates curl gnupg
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
# Отпечаток ключа Docker Release (CE deb) — защита от подмены ключа при загрузке
gpg --show-keys --with-colons /etc/apt/keyrings/docker.gpg 2>/dev/null \
    | grep -q '^fpr:::::::::9DC858229FC7DD38854AE2D88D81803C0EBFCD88:' \
    || { echo "docker-host: неожиданный ключ репозитория Docker" >&2; exit 1; }
echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu ${VERSION_CODENAME} stable" \
    > /etc/apt/sources.list.d/docker.list
apt-get update

pkgs=(docker-ce-cli)
[ "${BUILDX:-true}" = true ]  && pkgs+=(docker-buildx-plugin)
[ "${COMPOSE:-true}" = true ] && pkgs+=(docker-compose-plugin)
apt_install "${pkgs[@]}"
apt_cleanup

# Группа сокета: GID docker на хосте заранее неизвестен — aidev-device-groups на старте
# создаёт группу с GID /var/run/docker.sock и добавляет в неё пользователя.
install -m 0755 "$(dirname "$0")/aidev-device-groups" /usr/local/bin/aidev-device-groups
true
