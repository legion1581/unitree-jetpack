# 25-recovery-no-dsa-hostkey.sh — don't generate a DSA host key for the OTA recovery image.
#
# WHAT:  comments out `ssh-keygen -t dsa` in
#        tools/ota_tools/version_upgrade/ota_make_recovery_img_dtb.sh (BSP, not rootfs).
# WHY:   OpenSSH 9.8 disabled and 10.0 removed DSA, so on newer hosts (e.g. Ubuntu 26.04)
#        ssh-keygen fails with "unknown key type dsa" and flash.sh aborts while building
#        recovery.img ("_BASE_KERNEL_VERSION=… / command is failed"). The RSA, ECDSA and
#        ed25519 host keys are still generated; sshd in the recovery initrd doesn't use DSA.
# UPSTREAM: NVIDIA confirmed the DSA key is unused by the generated SSH config and merged a
#        fix for JetPack 7.3; drop this patch once a release with the fix is used:
#        https://forums.developer.nvidia.com/t/r39-2-ota-make-recovery-img-dtb-sh-fails-on-hosts-with-openssh-10-command-is-failed/378292/9
# IDEMPOTENT: only touches an uncommented ssh-keygen -t dsa line; no-op if absent.
#
# Sourced by patch_bsp()/apply_patches() with: $LFT $SUDO and log() in scope.

_f="$LFT/tools/ota_tools/version_upgrade/ota_make_recovery_img_dtb.sh"
if [ -f "$_f" ] && grep -qE '^[[:space:]]*ssh-keygen -t dsa' "$_f"; then
    $SUDO sed -i -E 's/^([[:space:]]*)(ssh-keygen -t dsa)/\1# \2/' "$_f"
    log "  recovery image: DSA host key disabled (newer host OpenSSH has no DSA)"
fi
