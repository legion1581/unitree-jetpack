#!/usr/bin/env bash
# Usage: g1-usb-dtb.sh <kernel.dtb> <board-version>   (replaces the file)
#
# Applies the G1 carrier's USB wiring to NVIDIA's stock p3767 + p3768 kernel DTB:
# - every SuperSpeed port N pairs with USB2 port N (the devkit pairs usb3-0 with usb2-1
#   and usb3-1 with usb2-0)
# - the device-mode controller (XUDC) uses lane usb3-0, the flashing USB-C (devkit: usb3-1)
# - usb3-2 is enabled and added to the host controller (xHCI)
# and stamps <board-version> into the root node, so a flashed board is identifiable.
set -euo pipefail

[ $# -eq 2 ] || { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 1; }
out="$1" board_version="$2"
[ -f "$out" ] || { echo "no such DTB: $out" >&2; exit 1; }
for t in fdtget fdtput dtc; do
    command -v "$t" >/dev/null || { echo "missing $t (package device-tree-compiler)" >&2; exit 1; }
done
# Patch a copy and replace the DTB only when every change is in
dtb="$(mktemp "$out.XXXXXX")"
trap 'rm -f "$dtb"' EXIT
cp "$out" "$dtb"

# R35 puts the USB nodes at the root, R36 and later under /bus@0
if fdtget "$dtb" /bus@0/padctl@3520000 compatible >/dev/null 2>&1; then
    padctl=/bus@0/padctl@3520000 xhci=/bus@0/usb@3610000 xudc=/bus@0/usb@3550000
else
    padctl=/xusb_padctl@3520000 xhci=/xhci@3610000 xudc=/xudc@3550000
fi
lane() { echo "$padctl/pads/$1/lanes/$2"; }

phandle_of() {  # prints the node's phandle, adding a new one if it has none
    local node="$1" ph
    if ph="$(fdtget -t u "$dtb" "$node" phandle 2>/dev/null)"; then echo "$ph"; return; fi
    ph="$(dtc -q -I dtb -O dts "$dtb" | sed -nE 's/.*\bphandle = <(0x[0-9a-fA-F]+)>;.*/\1/p' |
          while read -r h; do echo $((h)); done | sort -n | tail -1)"
    [ -n "$ph" ] && [ "$ph" -gt 0 ] || { echo "$out: no phandles found" >&2; exit 1; }
    ph=$((ph + 1))
    fdtput -t u "$dtb" "$node" phandle "$ph" || exit 1
    echo "$ph"
}

# R35 names the XUDC's SuperSpeed phy after the lane it uses, R36 and later always usb3-0
xudc_phy_names="$(fdtget -t s "$dtb" "$xudc" phy-names)"
case "$xudc_phy_names" in
    "usb2-0 usb3-0"|"usb2-0 usb3-1") ;;
    *) echo "$out: unexpected XUDC phy-names '$xudc_phy_names'" >&2; exit 1 ;;
esac
read -r -a xhci_phys <<<"$(fdtget -t u "$dtb" "$xhci" phys)"
xhci_phy_names="$(fdtget -t s "$dtb" "$xhci" phy-names)"
case "$xhci_phy_names" in
    "usb2-0 usb2-1 usb2-2 usb3-0 usb3-1") ;;
    # init reuses an extracted BSP, whose DTB an earlier init patched: patch it again from its
    # stock phys
    "usb2-0 usb2-1 usb2-2 usb3-0 usb3-1 usb3-2") unset 'xhci_phys[-1]' ;;
    *) echo "$out: unexpected xHCI phy-names '$xhci_phy_names'" >&2; exit 1 ;;
esac

for n in 0 1 2; do
    fdtput -t u "$dtb" "$padctl/ports/usb3-$n" nvidia,usb2-companion "$n"
done
fdtget "$dtb" "$(lane usb3 usb3-2)" nvidia,function >/dev/null 2>&1 ||
    fdtput -t s "$dtb" "$(lane usb3 usb3-2)" nvidia,function xusb
fdtput -t s "$dtb" "$(lane usb3 usb3-2)" status okay
fdtput -t s "$dtb" "$padctl/ports/usb3-2" status okay

usb2_0="$(phandle_of "$(lane usb2 usb2-0)")"
usb3_0="$(phandle_of "$(lane usb3 usb3-0)")"
fdtput -t u "$dtb" "$xudc" phys "$usb2_0" "$usb3_0"
fdtput -t s "$dtb" "$xudc" phy-names usb2-0 usb3-0

usb3_2="$(phandle_of "$(lane usb3 usb3-2)")"
fdtput -t u "$dtb" "$xhci" phys "${xhci_phys[@]}" "$usb3_2"
fdtput -t s "$dtb" "$xhci" phy-names usb2-0 usb2-1 usb2-2 usb3-0 usb3-1 usb3-2
fdtput -t s "$dtb" / board-version "$board_version"
chmod --reference="$out" "$dtb"
mv -f "$dtb" "$out"
