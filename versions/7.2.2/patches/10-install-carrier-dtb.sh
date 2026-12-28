# 10-install-carrier-dtb.sh — apply the G1 carrier's USB wiring to NVIDIA's stock kernel DTB(s).
#
# WHAT:  runs versions/_lib/g1-usb-dtb.sh on kernel/dtb/<dtb> for every DTB in $DTBS
#        (version.env), stamping a board-version string; flash.sh and the OTA generator sign
#        from there.
# WHY:   the G1 carrier pairs every SuperSpeed port with the USB2 port of the same number,
#        uses lane usb3-0 for the flashing USB-C and has a third SuperSpeed port (usb3-2).
#        See docs/usb-mapping.md.
#
# Sourced by apply_patches() with: $HERE $VERSIONS $LFT $DTBS $JP_VER $L4T_VER $SUDO and
# log()/die() in scope.

for _d in $DTBS; do
    [ -f "$LFT/kernel/dtb/$_d" ] || die "missing stock DTB: kernel/dtb/$_d"
    _variant=""; case "$_d" in *-super.dtb) _variant="-super" ;; esac
    _stamp="g1nx-jetpack$JP_VER$_variant-robolegion-r$L4T_VER-$(date +%Y%m%d)-v$(cut -d. -f1-2 "$HERE/VERSION")"
    $SUDO "$VERSIONS/_lib/g1-usb-dtb.sh" "$LFT/kernel/dtb/$_d" "$_stamp" || die "USB DTB patch failed: $_d"
    log "  DTB USB wiring -> $_d ($_stamp)"
done
