#!/usr/bin/env bash
# Run `g1_custom_jetpack.sh -j <ver> init|clean ...` as root in an Ubuntu container, so
# building needs no sudo on the host. flash/backup/restore/status need the USB device and an NFS
# server and run on the host.
#
# NVIDIA's tools need root: apply_binaries creates device nodes and real ownership in the rootfs,
# and the chroot steps bind-mount /proc, /sys and /dev into it. The container is not privileged:
# on top of Docker's default capabilities (MKNOD, CHOWN, SYS_CHROOT, ...) it only gets
# CAP_SYS_ADMIN for those bind mounts. That guards against accidents, not against a malicious BSP.
# bsp/ stays owned by root (the rootfs needs real ownership); remove it with `clean`.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
usage="usage: container.sh -j <ver> init|clean [args] — other commands run on the host"
cmd="" jp="${G1_JP:-}" next_is_jp=false
for arg in "$@"; do
    if $next_is_jp; then jp="$arg"; next_is_jp=false; continue; fi
    case "$arg" in
        -j|--jetpack) next_is_jp=true ;;
        -j=*|--jetpack=*) jp="${arg#*=}" ;;
        -*) ;;
        *) [ -n "$cmd" ] || cmd="$arg" ;;
    esac
done
! $next_is_jp || { echo "-j/--jetpack needs a version" >&2; exit 1; }
case "$cmd" in
    init|clean) ;;
    *) echo "$usage" >&2; exit 1 ;;
esac
[ -n "$jp" ] || { echo "$usage (the JetPack picks the container's Ubuntu release)" >&2; exit 1; }
version_env="$HERE/versions/$jp/version.env"
[ -f "$version_env" ] || { echo "unknown JetPack '$jp': $version_env is missing" >&2; exit 1; }
l4t_ver="$(sed -n 's/^L4T_VER="\(.*\)".*/\1/p' "$version_env")"
# The BSP rootfs's Ubuntu release, which NVIDIA also supports as the host for that L4T major
case "${l4t_ver%%.*}" in
    35) ubuntu=20.04 ;;
    36) ubuntu=22.04 ;;
    39) ubuntu=24.04 ;;
    *) echo "no Ubuntu release known for L4T '$l4t_ver' ($version_env): add it to container.sh" >&2; exit 1 ;;
esac

# The chroot runs aarch64 binaries through the host kernel's binfmt handler, which only works
# inside the container if the handler's interpreter is preloaded (F flag). NVIDIA's QEMU
# workaround in apply_binaries then needs that interpreter's version, not the image's.
host_qemu=() downloads_of_run=""
if [ "$cmd" = init ]; then
    downloads_of_run="downloads/$jp"
    binfmt=/proc/sys/fs/binfmt_misc/qemu-aarch64
    if ! { grep -qx enabled "$binfmt" 2>/dev/null && grep -qE '^flags:.*F' "$binfmt"; }; then
        echo "$binfmt must be enabled with the F flag: install the host's qemu-user-static package" >&2
        exit 1
    fi
    interpreter="$(sed -n 's/^interpreter //p' "$binfmt")"
    qemu_version="$("$interpreter" --version | sed -n 's/^qemu-aarch64 version \([^ ]*\).*/\1/p')" || true
    [ -n "$qemu_version" ] || { echo "cannot read the QEMU version from '$interpreter --version' ($binfmt)" >&2; exit 1; }
    host_qemu=(-e "HOST_QEMU_VERSION=$qemu_version")
fi

# The tools of NVIDIA's tools/l4t_flash_prerequisites.sh that init checks for or uses, plus the
# patches'
image="g1-jetpack-build:$ubuntu"
docker build -q -t "$image" - >/dev/null <<DOCKERFILE
FROM docker.io/library/ubuntu:$ubuntu
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        abootimg binutils bzip2 ca-certificates cpio cpp device-tree-compiler dosfstools \
        e2fsprogs file gdisk iproute2 kmod lbzip2 libxml2-utils lz4 mount nfs-kernel-server \
        openssl parted perl python-is-python3 python3 python3-yaml qemu-user-static \
        rsync sudo unzip util-linux uuid-runtime wget xmlstarlet xxd zlib1g zstd \
    && rm -rf /var/lib/apt/lists/*
DOCKERFILE

# shellcheck disable=SC2016  # expanded by the container's bash
inner='
set -euo pipefail
# init downloads as root; hand the downloads of the selected version back to the host user
cleanup() {
    [ -n "$DOWNLOADS_OF_RUN" ] || return 0
    [ ! -d downloads ] || chown "$HOST_UID:$HOST_GID" downloads
    [ ! -d "$DOWNLOADS_OF_RUN" ] || chown -hR "$HOST_UID:$HOST_GID" "$DOWNLOADS_OF_RUN"
}
trap cleanup EXIT
# As PID 1, bash only handles signals between commands: run the build in the background and
# forward INT/TERM to the whole process group, so the build tools stop and the EXIT trap runs on
# Ctrl-C and docker stop too. The handler ignores the TERM it sends to itself. A background job
# reads /dev/null unless stdin is passed explicitly (clean asks for confirmation).
stop() { trap "" INT TERM; kill -TERM 0 2>/dev/null || true; wait "$child" || true; exit "$1"; }
child=""
trap "stop 130" INT
trap "stop 143" TERM
exec 3<&0
./g1_custom_jetpack.sh "$@" <&3 3<&- &
child=$!
exec 3<&-
wait "$child"
'

# A host-side rebuild (flash after versions/ changed) recreates bsp/<ver> without sudo
[ "$cmd" != init ] || mkdir -p "$HERE/bsp"
tty=(); [ -t 0 ] && [ -t 1 ] && tty=(-t)
# Docker's default AppArmor profile denies mount even with CAP_SYS_ADMIN
apparmor=(); [ "$(cat /sys/module/apparmor/parameters/enabled 2>/dev/null)" = Y ] && apparmor=(--security-opt apparmor=unconfined)
exec docker run --rm -i "${tty[@]}" "${apparmor[@]}" "${host_qemu[@]}" \
    --cap-add SYS_ADMIN \
    --security-opt label=disable \
    -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" -e G1_NO_HOST_INSTALL=1 -e G1_JP \
    -e DOWNLOADS_OF_RUN="$downloads_of_run" \
    -e USER=root \
    -v "$HERE:$HERE" -w "$HERE" \
    "$image" bash -c "$inner" bash "$@"
