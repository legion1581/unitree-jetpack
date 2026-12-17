# 14-nfs-server-name.sh — backport R39's NFS server restart fallback to R35's network flash.
#
# WHY: R35's tools/kernel_flash/l4t_network_flash.func only runs `service nfs-kernel-server
#      restart` (Ubuntu's name) and aborts `flash --network usb0` on hosts whose service is
#      nfs-server (Fedora).
# UPSTREAM: R39's tools/kernel_flash/l4t_network_flash.func already falls back to
#      `service nfs-server restart`; this backports it to R35.
#
# Sourced by patch_bsp()/apply_patches() with: $LFT $SUDO and log() in scope.

_f="$LFT/tools/kernel_flash/l4t_network_flash.func"
if grep -qx $'\tservice nfs-kernel-server restart' "$_f"; then
    $SUDO sed -i 's/^\tservice nfs-kernel-server restart$/\tservice nfs-kernel-server restart || service nfs-server restart/' "$_f"
    log "  network flash: nfs-server fallback for the NFS restart"
elif ! grep -q 'service nfs-server restart' "$_f"; then
    die "$_f: neither 'service nfs-kernel-server restart' nor an nfs-server fallback found"
fi
