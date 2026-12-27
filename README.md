# Unitree Go2 / R1 JetPack

<p align="center">
  <img src="docs/header-desktop.png" alt="JetPack 7.2.2 (Ubuntu 24.04) desktop on the Unitree Go2 dock's Jetson" width="100%">
  <br><sub>JetPack 7.2.2 (Ubuntu 24.04) desktop on the Unitree Go2 dock's Jetson</sub>
</p>

[![version](https://img.shields.io/badge/version-2.2.0-blue?style=flat)](VERSION)
[![platform](https://img.shields.io/badge/platform-Jetson%20Orin%20NX-76b900?style=flat)](#supported-jetpacks)
[![platform](https://img.shields.io/badge/platform-Jetson%20Orin%20Nano-76b900?style=flat)](#supported-jetpacks)
[![JetPack 5.1.8](https://img.shields.io/badge/JetPack-5.1.8-2ea44f?style=flat)](versions/5.1.8/)
[![JetPack 6.2.3](https://img.shields.io/badge/JetPack-6.2.3-2ea44f?style=flat)](versions/6.2.3/)
[![JetPack 7.2.2](https://img.shields.io/badge/JetPack-7.2.2-2ea44f?style=flat)](versions/7.2.2/)

> [!IMPORTANT]
> **This is the Unitree Go2 & R1 EDU JetPack branch (`go2-r1`).**
> The **Go2** and **R1** EDU docks use the **same Jetson carrier**, so this branch serves both.
> Looking for the **Unitree G1 EDU JetPack**? Then use the
> **[`g1` branch](https://github.com/legion1581/unitree-jetpack/tree/g1)**.

One script to **build, back up, restore, and flash** a custom NVIDIA **JetPack** image for
the **Unitree Go2 / R1 EDU dock** — the Go2 and R1 share the same Jetson carrier (**Orin NX**
or **Orin Nano**; the flash conf auto-selects by module SKU).

## Supported JetPacks

| JetPack | L4T | Kernel | Ubuntu | Notes |
|--|--|--|--|--|
| [5.1.8](versions/5.1.8/) | 35.7.0 | 5.10.216-tegra | 20.04 | |
| [6.2.3](versions/6.2.3/) | 36.5.2 | 5.15.199-tegra | 22.04 | `--super` (MAXN_SUPER) |
| [7.2.2](versions/7.2.2/) | 39.2.2 | 6.8.12-tegra   | 24.04 | `--super` (MAXN_SUPER) |

Pick one with `-j <ver>`.

## What's new in 2.2.0

- **JetPack 5.1.8** (L4T 35.7.0), **6.2.3** (L4T 36.5.2) and **7.2.2** (L4T 39.2.2) —
  NVIDIA's latest Orin release of each line — replace 5.1.6 / 6.2.2 / 7.2.
- 7.2.2: carrier DTBs (recovery Type-C OTG + USB3) regenerated against NVIDIA's updated
  stock DTBs.
- 5.1.8: the R35 restore fix (patch 60) updated for the reworded L4T 35.7.0 tool.
- Host prerequisites are checked (and NVIDIA's installer run) before touching the board.

> [!TIP]
> **Super mode (`--super`, JetPack 6.2.3 & 7.2.2)** unlocks NVIDIA's
> [**MAXN_SUPER**](https://developer.nvidia.com/blog/nvidia-jetpack-6-2-brings-super-mode-to-nvidia-jetson-orin-nano-and-jetson-orin-nx-modules/)
> power mode (GPU up to 1173 MHz, 40 W envelope) — a big AI-throughput boost with **no
> hardware change**, on whichever module the Go2 dock carries:
>
> | module | stock | **Super** |
> |--|--|--|
> | Jetson **Orin NX 16 GB** | 100 TOPS | **157 TOPS** |
> | Jetson **Orin Nano 8 GB** | 40 TOPS | **67 TOPS** |
>
> ```bash
> ./go2_custom_jetpack.sh -j 7.2.2 --super flash     # also: -j 6.2.3 --super flash
> ```

<p align="center">
  <img src="docs/super-power-modes.png" alt="Jetson power-mode menu on the Go2 dock — 15 W / 25 W / MAXN SUPER" width="280">
  <br><sub><b>MAXN_SUPER available on the Go2 dock</b> (nvpmodel tray menu)</sub>
</p>

Stock JetPack doesn't run cleanly on the Go2 / R1 dock — the USB lanes need patching (for
flash-time recovery over `usb0`, and to expose the recovery Type-C as a **USB3 host**) and the
carrier has **no Type-C CC chip**. This repo wraps NVIDIA's BSP with those carrier fixes plus a
few rootfs tweaks, so a single `-j <ver> flash` gives you a working board.

> Everything is flashed **in place over the USB-C cable** — no need to remove the NVMe
> SSD from the robot. QSPI and the NVMe rootfs are written over the recovery initrd.

Each image applies a few carrier patches to the **device tree** (USB3 wiring, MB2 boot) and
the **rootfs** (login user, static IP, recovery-Type-C USB3 host).

## Requirements

- An **x86_64 Ubuntu host** with `sudo`. The build/flash/backup tooling is NVIDIA's and
  needs host packages such as `abootimg`, `xmlstarlet`, `nfs-kernel-server` and
  `qemu-user-static`. The script checks for them before touching the board and, if any
  are missing, runs the BSP's own `tools/l4t_flash_prerequisites.sh` (NVIDIA's full list
  for that L4T version). To install them up front instead:
  `sudo apt-get install -y abootimg xmlstarlet nfs-kernel-server qemu-user-static`.
- The board's USB-C **flashing** port connected to the host. For `flash` / `backup` /
  `restore`, put the board in **recovery (RCM)** mode.

## Quick start

```bash
# choose the JetPack with -j (required for flash). Example: 5.1.8
JP=5.1.8

# board in RECOVERY (RCM) with the USB-C flashing cable connected:
./go2_custom_jetpack.sh status            # confirm APX (bootROM recovery)
./go2_custom_jetpack.sh -j $JP flash all  # full flash (QSPI + NVMe rootfs)
```

`flash` (and `backup` / `restore`) **auto-build the BSP** for the chosen version if
it isn't built yet — no separate `init` step needed. Run `init` on its own only when
you want to (re)build the BSP without flashing.

After it boots: user **`unitree` / `123`**, hostname **`ubuntu`**, wired IP
**`192.168.123.18`** (on `eth0` for 5.1.8, `enP8p1s0` for 6.2.3 / 7.2.2). The **recovery Type-C
comes up as a USB 3.x host** (for a RealSense etc.); to use it as the device-mode gadget
(**`192.168.55.1`**) instead, see **[docs/usb-mapping.md](docs/usb-mapping.md)**.

> `-j` can also be given as the `GO2_JP` environment variable
> (e.g. `GO2_JP=5.1.8 ./go2_custom_jetpack.sh init`).

## Recovery mode (RCM)

`flash`, `backup`, and `restore` need the NX module in **bootROM recovery (APX)**. The
easiest way, if the board is booted, is over SSH — no buttons:

```bash
sudo reboot --force forced-recovery
```

Then `./go2_custom_jetpack.sh status` should show **APX — bootROM recovery (ready)**. The
hardware **recovery-button + power-cycle** method (no SSH): **[docs/recovery-mode.md](docs/recovery-mode.md)**.

## Tips

Hardware notes — **[docs/tips.md](docs/tips.md)**: the **DisplayPort** Type-C connector
(USB-C → DP/HDMI adapter, to drive a monitor / bring up the UI).

**USB mapping** — **[docs/usb-mapping.md](docs/usb-mapping.md)**: the Go2 / R1 dock's three USB
connectors, how the **recovery Type-C becomes a USB3 host** at runtime (otg DTB + `PP.06` VBUS
+ `role=host`) while staying flashable, why **FUSB301** is dropped, and where it all lives in
the device tree.

## Commands

**`init` and `flash` require `-j <ver>`.** `backup`/`restore`/`status` are device operations
and **take no version**. `clean` takes `-j` optionally.

```
-j, --jetpack <ver>     which JetPack to act on (7.2.2 | 6.2.3 | 5.1.8) — required for init/flash
init                    download + extract + patch a flash-ready BSP (into bsp/<ver>)
flash [all|qspi]        flash the chosen JetPack; auto-runs init, rebuilds if assets changed
                          all = QSPI + NVMe rootfs (default); qspi = bootloader only
backup  [name|dir]      dump every partition over the initrd; auto-runs init
restore [name|dir]      restore a dump over the initrd; auto-runs init
status                  show recovery state (APX bootROM / RNDIS initrd) — version-independent
clean [all|bsp|backup]  with -j: that version's BSP; without: all BSPs. backup = ALL dumps
                          (kept: downloads/)
```

```bash
./go2_custom_jetpack.sh -j 5.1.8 flash all     # flash 5.1.8 (builds the BSP first if needed)
./go2_custom_jetpack.sh -j 7.2.2 --super flash   # flash 7.2.2 in Super mode (MAXN_SUPER + 40W)
./go2_custom_jetpack.sh backup                 # no -j needed
```

options: `--yes` skips the confirmation prompt on destructive operations. `--super`
(JetPack 6.2.3 / 7.2.2) flashes NVIDIA's Super board config — it enables the **MAXN_SUPER** power
mode and a **40 W** mode, but draws much more power, so confirm the Go2 dock's rail
and cooling can handle it before using it in the robot. Most operations need `sudo`;
the script elevates the privileged steps itself.

> **Editing a version?** `flash` auto-rebuilds the BSP when anything under
> `versions/<ver>/` is newer than the last build, so a changed patch/asset is never
> flashed from a stale BSP. (`backup`/`restore` reuse any built BSP as-is.)

### Backups

`backup` writes a timestamped folder under `backups/`, renamed on success to encode
the JetPack + L4T it was taken with:

```bash
./go2_custom_jetpack.sh backup                 # -> backups/20260625-141233_jp6.2.3_l4t36.5.2/
./go2_custom_jetpack.sh backup my-snapshot     # -> backups/my-snapshot/   (explicit name)
```

`restore` with **no argument** scans `backups/` and, if there's more than one, shows a
menu to pick from. You can also pass a backup **name** (under `backups/`) or a **full path**:

```bash
./go2_custom_jetpack.sh restore                                    # pick from a menu
./go2_custom_jetpack.sh restore 20260625-141233_jp6.2.3_l4t36.5.2  # by name
./go2_custom_jetpack.sh restore /mnt/usb/some-dump                 # by path
```

`backup`/`restore` borrow a recovery initrd from **any already-built BSP** (or build the
newest version if none exists) — they operate on whatever is on the device, so one BSP
serves every version. No version needs to be specified.

`restore` boots the dump **regardless of which JetPack was last flashed** — the R35
restore tooling is patched (`versions/5.1.8/patches/60-fix-nvrestore-bugs.sh`) to rewrite
**both** GPT copies and write partitions **byte-exact** (stock R35 skips the secondary GPT
and `conv=sparse`-writes over the previous flash's bytes, which breaks boot when the prior
flash was a different L4T generation).

## Repo layout

```
go2_custom_jetpack.sh        the one script (version-aware; -j selects the JetPack)
versions/<ver>/
  version.env               version knobs — URLs, board conf, kernel version, user/IP
  patches/*.sh              every BSP + rootfs change, named, sourced in order
  dtb/                      carrier-patched kernel DTB        -> kernel/dtb + bootloader
downloads/<ver>/            cached NVIDIA tarballs            (git-ignored)
bsp/<ver>/Linux_for_Tegra   extracted + patched BSP           (git-ignored)
backups/<ts>_jp<ver>_l4t<ver>/   partition dumps (timestamped + tagged)  (git-ignored)
```

## License

The project's own code (the scripts, the `ota-uploader/` tooling and the docs)
is released under the [MIT License](LICENSE).

The bundled NVIDIA L4T kernel device-tree blobs (`versions/*/dtb/`) are
**GPL-2.0** (kernel-derived) and are **not** MIT; see
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). No NVIDIA proprietary binaries
are redistributed here.

## Acknowledgements

A big thank you to RoboLegion community! Visit us at [RoboLegion](https://robolegion.com) for more information and support.

## Support

If you like this project, please consider buying me a coffee:

<a href="https://www.buymeacoffee.com/legion1581" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" style="height: 60px !important;width: 217px !important;" ></a>
