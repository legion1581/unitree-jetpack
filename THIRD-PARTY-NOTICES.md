# Third-Party Notices

The project's own code is under the MIT [LICENSE](LICENSE). The components
listed below are **not** covered by that license: they are bundled or rebuilt
here for convenience and each keeps the license of its upstream project. Nothing
in this repository relicenses them.

## NVIDIA L4T / JetPack BSP — kernel device-tree blobs

- Files: `versions/*/dtb/tegra234-*.dtb`
- These device-tree blobs are compiled from NVIDIA's *Linux for Tegra* (L4T)
  kernel device-tree sources and are derivative works of the Linux kernel.
- **License: GPL-2.0-only** (Linux kernel terms). The surrounding L4T BSP is
  distributed by NVIDIA under the NVIDIA Jetson Linux (L4T) license; the
  kernel-derived artifacts redistributed here follow the kernel's GPL-2.0 terms.
- **No NVIDIA proprietary binaries are redistributed in this repository.** It
  ships only the maintainers' own scripts plus the GPL / firmware artifacts
  noted here. To (re)build the DTBs from source, use NVIDIA's L4T kernel/BSP for
  the matching JetPack release.

## Realtek RTL8852BU WiFi/BT driver — sources and modules

- Files: `misc/deb/*.deb`, `misc/5.1.6-6.2.2/*.zip`, `misc/7.2/*.zip`,
  `misc/7.2/rtl8852bu-1.19.14-kernel-6.8.patch`, and the prebuilt kernel modules
  under `versions/*/modules/` (`8852bu.ko`, `rtk_btusb.ko`).
- Linux kernel modules and their source, plus the kernel-6.8 porting patch
  (a derivative of that source).
- **License: GPL-2.0.**

## Realtek firmware blobs

- Files: `versions/*/firmware/rtl8852bu_fw*`, `versions/*/firmware/rtl8852bu_config*`
- Binary firmware loaded by the Realtek driver, redistributed as shipped in the
  vendor image / `linux-firmware`.
- **License:** redistributable proprietary firmware under Realtek's terms.

## Eclipse CycloneDDS

- Path: `misc/cyclonedds/`
- **License: Eclipse Public License 2.0** and the **Eclipse Distribution
  License 1.0** (BSD-3-Clause), as dual-licensed by the upstream project.

## OpenSSL 1.1

- Path: `misc/openssl-1.1/`
- **License:** the OpenSSL License and the original SSLeay License (the dual
  license used by the OpenSSL 1.1.x series).

---

If you redistribute builds produced from this repository, keep these notices and
comply with each component's license (in particular, make the corresponding
GPL-2.0 source available for the kernel, driver and device-tree parts).
