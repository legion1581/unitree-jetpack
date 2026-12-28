# 50-rootfs-wifi-bt.sh — RTL8852BU WiFi + Bluetooth.
#
# WHAT:  builds 8852bu.ko from misc/ (1.19.14 source + 7.2's kernel-6.8 patch) against the BSP's
#        kernel headers (cross, aarch64-linux-gnu-gcc 13 like NVIDIA's kernel) into
#        /lib/modules/<KVER>/updates/dkms; installs the BT firmware of the rootfs' own
#        linux-firmware (rtl_bt/rtl8852bu_*.bin.zst) under the names NVIDIA's btrtlusb requests
#        (rtl8852bu_fw, rtl8852bu_config); adds the modprobe/modules-load overlay; depmod.
# WHY:   the onboard combo needs the out-of-tree 8852bu (WiFi); NVIDIA's btrtlusb drives BT.
# TODO:  switch to mainline rtw89 (rtw8852bu.c, Linux 6.17+, e.g. Ubuntu 26.04's 7.0; its firmware
#        rtw89/rtw8852b_fw*.bin is in linux-firmware) once the Jetson kernel is that new; then this
#        build and the overlay go away.
#
# Sourced by apply_patches() with $VDIR $LFT $BSP_PARENT $HERE $KVER $SUDO + helpers in scope.

_rfs="$LFT/rootfs"
_cc=aarch64-linux-gnu-gcc-13
command -v "$_cc" >/dev/null || _cc=aarch64-linux-gnu-gcc
[ "$("$_cc" -dumpversion 2>/dev/null | cut -d. -f1)" = 13 ] ||
    die "8852bu.ko needs aarch64-linux-gnu-gcc 13 (NVIDIA's kernel compiler, package gcc-13-aarch64-linux-gnu), not '$("$_cc" -dumpversion 2>/dev/null)'"
command -v aarch64-linux-gnu-strip >/dev/null || die "missing aarch64-linux-gnu-strip (binutils-aarch64-linux-gnu)"
need unzip; need patch; need make; need zstd
_build="$(mktemp -d)"  # kept with its build.log when a step below fails
unzip -q "$HERE/misc/5.1.6-6.2.2/rtl8852bu-1.19.14-src.zip" -d "$_build"
patch -s -d "$_build/rtl8852bu-1.19.14" -p1 < "$HERE/misc/7.2/rtl8852bu-1.19.14-kernel-6.8.patch"
tar xjf "$LFT/kernel/kernel_headers.tbz2" -C "$_build" --wildcards 'linux-headers-*-linux_x86_64/*'
_ksrc="$_build/linux-headers-$KVER-linux_x86_64/3rdparty/canonical/linux-noble"
[ -f "$_ksrc/Module.symvers" ] || die "no kernel headers for $KVER in kernel_headers.tbz2"
log "building 8852bu.ko against $KVER"
make -C "$_build/rtl8852bu-1.19.14" -j"$(nproc)" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC="$_cc" \
    KSRC="$_ksrc" KVER="$KVER" USER_EXTRA_CFLAGS=-Wno-error modules >"$_build/build.log" 2>&1 ||
    die "8852bu.ko build failed, see $_build/build.log"
aarch64-linux-gnu-strip --strip-debug "$_build/rtl8852bu-1.19.14/8852bu.ko" || die "stripping 8852bu.ko failed"
$SUDO install -D -m0644 "$_build/rtl8852bu-1.19.14/8852bu.ko" "$_rfs/lib/modules/$KVER/updates/dkms/8852bu.ko"

for _f in rtl8852bu_fw rtl8852bu_config; do
    [ -f "$_rfs/lib/firmware/rtl_bt/$_f.bin.zst" ] || die "linux-firmware in the rootfs lacks rtl_bt/$_f.bin.zst"
    # via stdin: zstd skips symlinks, and rtl8852bu_config links to the shared rtl8761bu_config
    zstd -q -d -c <"$_rfs/lib/firmware/rtl_bt/$_f.bin.zst" >"$_build/$_f" ||
        die "decompressing rtl_bt/$_f.bin.zst failed"
    $SUDO install -D -m0644 "$_build/$_f" "$_rfs/lib/firmware/$_f"
done
$SUDO cp -r --no-preserve=all "$VDIR/overlay/." "$_rfs/"
$SUDO depmod -b "$_rfs" "$KVER"
rm -rf "$_build"
log "  8852bu.ko built, BT firmware from linux-firmware, depmod $KVER"
