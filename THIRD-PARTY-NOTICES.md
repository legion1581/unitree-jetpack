# Third-Party Notices

The project's own code is under the MIT [LICENSE](LICENSE). The component listed
below is **not** covered by that license: it is bundled here for convenience and
keeps the license of its upstream project. Nothing in this repository
relicenses it.

## NVIDIA L4T / JetPack BSP — kernel device-tree blobs

- Files: `versions/*/dtb/tegra234-*.dtb`
- These device-tree blobs are compiled from NVIDIA's *Linux for Tegra* (L4T)
  kernel device-tree sources and are derivative works of the Linux kernel.
- **License: GPL-2.0-only** (Linux kernel terms). The surrounding L4T BSP is
  distributed by NVIDIA under the NVIDIA Jetson Linux (L4T) license; the
  kernel-derived artifacts redistributed here follow the kernel's GPL-2.0 terms.
- **No NVIDIA proprietary binaries are redistributed in this repository.** It
  ships only the maintainers' own scripts plus these GPL device-tree blobs. To
  (re)build the DTBs from source, use NVIDIA's L4T kernel/BSP for the matching
  JetPack release.

---

If you redistribute builds produced from this repository, keep this notice and
comply with the component's license (in particular, make the corresponding
GPL-2.0 source available for the device-tree parts).
