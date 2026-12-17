# 74-rootfs-cyclonedds.sh — CycloneDDS runtime lib (libddsc.so.0) for video_hub, built from source.
#
# WHAT:  fetch_verify Eclipse CycloneDDS's release source ($CYCLONEDDS_URL/_SHA256 in version.env),
#        cross-build libddsc against the rootfs' own libc (sysroot) and install it as
#        /usr/lib/aarch64-linux-gnu/libddsc.so.0 with its LICENSE and NOTICE.md; ldconfig.
# WHY:   video_hub_pc4 links libddsc.so.0 (the Unitree stack uses CycloneDDS for its DDS topics),
#        and neither the base install, the video_hub .upk nor NVIDIA's rootfs ships it. Version and
#        options match the build in unitree_sdk2/thirdparty that Unitree's binaries target: 0.10.2
#        without shared memory, SSL or security (same exported symbols).
#
# Sourced by apply_patches() with version.env, $DOWNLOADS $LFT $SUDO + log/ok/die/need and the
# _lib verbs (fetch_verify) in scope.

_rfs="$LFT/rootfs"
need cmake; need make
command -v aarch64-linux-gnu-gcc >/dev/null || die "missing aarch64-linux-gnu-gcc (gcc-aarch64-linux-gnu)"
_tb="$DOWNLOADS/cyclonedds-$(basename "$CYCLONEDDS_URL")"
fetch_verify "$CYCLONEDDS_URL" "$CYCLONEDDS_SHA256" "$_tb"
_build="$(mktemp -d)"  # kept with its logs when a step below fails
tar xzf "$_tb" -C "$_build"
_srcdir="$(echo "$_build"/cyclonedds-*)"
# The rootfs links some libs absolutely (libpthread.so -> /lib/...), which would resolve on the
# build host: link against copies of those links that point into the rootfs
_links="$_build/sysroot-links"; mkdir -p "$_links"
for _l in "$_rfs"/usr/lib/aarch64-linux-gnu/*.so; do
    _t="$(readlink "$_l")" || continue
    case "$_t" in /*) ln -s "$_rfs$_t" "$_links/${_l##*/}" ;; esac
done
log "building CycloneDDS $(basename "$_srcdir") against the rootfs' libc"
cmake -S "$_srcdir" -B "$_build/build" -G "Unix Makefiles" \
    -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 \
    -DCMAKE_C_COMPILER=aarch64-linux-gnu-gcc -DCMAKE_SYSROOT="$_rfs" \
    -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY \
    -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
    -DCMAKE_EXE_LINKER_FLAGS="-L$_links" -DCMAKE_SHARED_LINKER_FLAGS="-L$_links" \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_SKIP_RPATH=ON -DENABLE_SHM=OFF -DENABLE_SSL=OFF -DENABLE_SECURITY=OFF \
    -DBUILD_IDLC=OFF -DBUILD_DDSPERF=OFF -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF \
    >"$_build/cmake.log" 2>&1 || die "CycloneDDS configure failed, see $_build/cmake.log"
cmake --build "$_build/build" -j"$(nproc)" --target ddsc >"$_build/build.log" 2>&1 ||
    die "CycloneDDS build failed, see $_build/build.log"
$SUDO install -D -m0644 "$_build/build/lib/libddsc.so.0" "$_rfs/usr/lib/aarch64-linux-gnu/libddsc.so.0"
for _n in LICENSE NOTICE.md; do
    $SUDO install -D -m0644 "$_srcdir/$_n" "$_rfs/usr/share/doc/cyclonedds/$_n"
done
$SUDO ldconfig -r "$_rfs"
rm -rf "$_build"
ok "CycloneDDS lib installed (libddsc.so.0)"
