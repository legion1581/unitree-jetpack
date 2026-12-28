# Unitree G1 JetPack

<p align="center">
  <img src="docs/header-desktop.png" alt="JetPack 7.2.2 desktop on the Unitree G1 — Ubuntu 24.04 with WiFi, BT and 40 W (MAXN_SUPER) live" width="100%">
  <br><sub>JetPack 7.2.2 (Ubuntu 24.04) on the G1 — WiFi · BT · 40 W MAXN_SUPER all live</sub>
</p>

[![version](https://img.shields.io/badge/version-2.1.1-blue?style=flat)](VERSION)
[![platform](https://img.shields.io/badge/platform-Jetson%20Orin%20NX-76b900?style=flat)](#supported-jetpacks)
[![JetPack 5.1.8](https://img.shields.io/badge/JetPack-5.1.8-2ea44f?style=flat)](versions/5.1.8/)
[![JetPack 6.2.3](https://img.shields.io/badge/JetPack-6.2.3-2ea44f?style=flat)](versions/6.2.3/)
[![JetPack 7.2.2](https://img.shields.io/badge/JetPack-7.2.2-2ea44f?style=flat)](versions/7.2.2/)

> [!IMPORTANT]
> **This is the Unitree G1 EDU JetPack branch (`g1`).**
> Looking for the **Unitree Go2 / R1 EDU JetPack**? Then use the
> **[`go2-r1` branch](https://github.com/legion1581/unitree-jetpack/tree/go2-r1)**.

One script to **build, back up, restore, and flash** a custom NVIDIA **JetPack** image for
the **Unitree G1 custom carrier** (Jetson Orin NX).

## Supported JetPacks

| JetPack | L4T | Kernel | Ubuntu | WiFi | BT | Notes |
|--|--|--|--|:--:|:--:|--|
| [5.1.8](versions/5.1.8/) | 35.7.0 | 5.10.216-tegra | 20.04 | ✅ | ✅ | |
| [6.2.3](versions/6.2.3/) | 36.5.2 | 5.15.199-tegra | 22.04 | ✅ | ✅ | `--super` → **157 TOPS** |
| [7.2.2](versions/7.2.2/) | 39.2.2 | 6.8.12-tegra   | 24.04 | ✅ | ✅ | `--super` → **157 TOPS** |

All tested on hardware. Pick one with `-j <ver>`.

## What's new in 2.1.1

- `/etc`, `/etc/init.d`, `/etc/modprobe.d`, `/etc/modules-load.d` and the WiFi/BT module
  folder stay root-owned in the image. Before, they got the build user's uid (= `unitree` on
  the board) and mode 775, which broke `hostnamectl` and let `unitree` change module config
  ([#3](https://github.com/legion1581/unitree-jetpack/pull/3), thanks @corot).
  Boards flashed with 2.1.0 or earlier can be fixed in place without reflashing:

  ```bash
  sudo chown root:root /etc && sudo chmod 755 /etc
  sudo find /etc/init.d /etc/modprobe.d /etc/modules-load.d /lib/modules/$(uname -r)/updates \
       ! -user root -exec chown root:root {} + -exec chmod go-w {} + 2>/dev/null
  ```

## What's new in 2.1.0

- **JetPack 5.1.8** (L4T 35.7.0), **6.2.3** (L4T 36.5.2) and **7.2.2** (L4T 39.2.2) —
  NVIDIA's latest Orin release of each line — replace 5.1.6 / 6.2.2 / 7.2.
- 7.2.2: carrier DTBs regenerated against NVIDIA's updated stock DTBs.
- WiFi/BT modules rebuilt for the new 6.2.3 (5.15.199) and 7.2.2 (6.8.12-1029) kernels;
  7.2.2 loads NVIDIA's renamed Realtek BT driver (`btrtlusb`, formerly `rtk_btusb`).
- 5.1.8: the R35 restore fix (patch 60) updated for the reworded L4T 35.7.0 tool.
- Host prerequisites are checked (and NVIDIA's installer run) before touching the board.

> [!TIP]
> **Super mode (`--super`, JetPack 6.2.3 & 7.2.2) boosts the Orin NX 16 GB from 100 TOPS to
> [157 TOPS](https://developer.nvidia.com/blog/nvidia-jetpack-6-2-brings-super-mode-to-nvidia-jetson-orin-nano-and-jetson-orin-nx-modules/)** —
> NVIDIA's MAXN_SUPER power mode (GPU up to 1173 MHz, 40 W envelope), no hardware change.
> Verified on the G1 carrier.
>
> ```bash
> ./g1_custom_jetpack.sh -j 7.2.2 --super flash     # also: -j 6.2.3 --super flash
> ```

<p align="center">
  <img src="docs/super-power-modes.png" alt="Jetson power-mode menu on the G1 — MAXN SUPER plus 10/15/25/40 W, running at 40 W" width="280">
  <br><sub><b>MAXN_SUPER + 40 W live on the G1 carrier</b> (nvpmodel tray menu)</sub>
</p>

Stock JetPack doesn't run cleanly on the G1's custom carrier — the USB3 lanes are wired
differently (so recovery RNDIS and the USB host ports don't work out of the box), and the
onboard WiFi/BT needs an out-of-tree driver. This repo wraps NVIDIA's BSP with those carrier
fixes plus a few rootfs tweaks, so a single `-j <ver> flash` gives you a working board.

> Everything is flashed **in place over the USB-C cable** — no need to remove the NVMe
> SSD from the robot. QSPI and the NVMe rootfs are written over the recovery initrd.

Each image applies a few carrier patches to the **device tree** (USB3 wiring, MB2 boot) and
the **rootfs** (login user, static IP, WiFi/BT).

## Requirements

- An **x86_64 Ubuntu host** with `sudo`. The build/flash/backup tooling is NVIDIA's and
  needs host packages such as `abootimg`, `xmlstarlet`, `nfs-kernel-server` and
  `qemu-user-static`. The script checks for them before touching the board and, if any
  are missing, runs the BSP's own `tools/l4t_flash_prerequisites.sh` (NVIDIA's full list
  for that L4T version). To install them up front instead:
  `sudo apt-get install -y abootimg xmlstarlet nfs-kernel-server qemu-user-static`.
- Optional, e.g. on non-Ubuntu hosts: `./container.sh -j <ver> init|clean` runs the build as root
  in a Docker container of the Ubuntu release NVIDIA supports for that BSP, instead of with sudo
  on the host; `flash`, `backup`, `restore` and `status` still run on the host. See the header of [`container.sh`](container.sh).
- The board's USB-C **flashing** port connected to the host. For `flash` / `backup` /
  `restore`, put the board in **recovery (RCM)** mode.

## Quick start

```bash
# choose the JetPack with -j (required for flash). Example: 5.1.8
JP=5.1.8

# board in RECOVERY (RCM) with the USB-C flashing cable connected:
./g1_custom_jetpack.sh status            # confirm APX (bootROM recovery)
./g1_custom_jetpack.sh -j $JP flash all  # full flash (QSPI + NVMe rootfs)
```

`flash` (and `backup` / `restore`) **auto-build the BSP** for the chosen version if
it isn't built yet — no separate `init` step needed. Run `init` on its own only when
you want to (re)build the BSP without flashing.

After it boots: user **`unitree` / `123`**, hostname **`ubuntu`**, wired IP
**`192.168.123.164`** (on `eth0`), WiFi + BT up.

> `-j` can also be given as the `G1_JP` environment variable
> (e.g. `G1_JP=5.1.8 ./g1_custom_jetpack.sh init`).

## Post-install: the Unitree stack

The image boots the **Unitree PC4 stack** (`master_service` + `ota_pipe`) and a web
uploader on **port 8888** out of the box. To finish setup — install the patch and camera
modules and bring up the **camera stream** — browse to `http://192.168.123.164:8888/` and
follow **[docs/unitree-stack.md](docs/unitree-stack.md)**. The module `.upk` packages are
**[available here](https://disk.yandex.com/d/hDJ2DQMlDnoB2g)**.

## Recovery mode (RCM)

`flash`, `backup`, and `restore` need the NX module in **bootROM recovery (APX)**. The
easiest way, if the board is booted, is over SSH — no buttons:

```bash
sudo reboot --force forced-recovery
```

Then `./g1_custom_jetpack.sh status` should show **APX — bootROM recovery (ready)**.
Button methods and the board photo: **[docs/recovery-mode.md](docs/recovery-mode.md)**.

## Tips

Hardware notes — **[docs/tips.md](docs/tips.md)**: which head port carries **DisplayPort**
(port [9], to drive a monitor / bring up the UI) and the **serial console** UART header
(115200 8N1, 1.8 V).

**WiFi** — **[docs/wifi.md](docs/wifi.md)**: connect as a client (STA) or host an access
point (AP) with `nmcli`, set up over SSH on first boot via the wired static IP.

**USB3 mapping** — **[docs/usb-mapping.md](docs/usb-mapping.md)**: how the carrier-patched
DTB rewires the USB3 lanes (XUDC → `usb3-0`, enable `usb3-2`) so recovery RNDIS and the host
ports work, and where it lives in the device tree.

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
./g1_custom_jetpack.sh -j 5.1.8 flash all     # flash 5.1.8 (builds the BSP first if needed)
./g1_custom_jetpack.sh -j 7.2.2 --super flash   # flash 7.2.2 in Super mode (MAXN_SUPER + 40W)
./g1_custom_jetpack.sh backup                 # no -j needed
```

options: `--yes` skips the confirmation prompt on destructive operations. `--super`
(JetPack 6.2.3 / 7.2.2) flashes NVIDIA's Super board config — it enables the **MAXN_SUPER** power
mode and a **40 W** mode, but draws much more power, so confirm the G1 carrier's rail
and cooling can handle it before using it in the robot. Most operations need `sudo`;
the script elevates the privileged steps itself.

> **Editing a version?** `flash` auto-rebuilds the BSP when anything under
> `versions/<ver>/` is newer than the last build, so a changed patch/asset is never
> flashed from a stale BSP. (`backup`/`restore` reuse any built BSP as-is.)

### Backups

`backup` writes a timestamped folder under `backups/`, renamed on success to encode
the JetPack + L4T it was taken with:

```bash
./g1_custom_jetpack.sh backup                 # -> backups/20260625-141233_jp6.2.3_l4t36.5.2/
./g1_custom_jetpack.sh backup my-snapshot     # -> backups/my-snapshot/   (explicit name)
```

`restore` with **no argument** scans `backups/` and, if there's more than one, shows a
menu to pick from. You can also pass a backup **name** (under `backups/`) or a **full path**:

```bash
./g1_custom_jetpack.sh restore                                    # pick from a menu
./g1_custom_jetpack.sh restore 20260625-141233_jp6.2.3_l4t36.5.2  # by name
./g1_custom_jetpack.sh restore /mnt/usb/some-dump                 # by path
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
g1_custom_jetpack.sh        the main script (version-aware; -j selects the JetPack)
container.sh                optional: runs init/clean in an Ubuntu container
versions/<ver>/
  version.env               version knobs — URLs, board conf, kernel version, user/IP
  patches/*.sh              every BSP + rootfs change, named, sourced in order
  dtb/                      carrier-patched kernel DTB        -> kernel/dtb + bootloader
  firmware/                 rtl8852bu_fw{,.bin}, _config{,.bin} -> /lib/firmware/
  modules/                  8852bu.ko (WiFi), rtk_btusb.ko (BT) -> /lib/modules/<KVER>/updates/
  overlay/                  rootfs overlay copied onto /  (modprobe.d: 8852bu opts + blacklist)
misc/                       RTL8852BU WiFi/BT driver sources (shared)
  deb/                      DKMS source packages (8852bu, rtk_btusb)
  5.1.6-6.2.2/              plain sources that build as-is on kernels <= ~6.3
  7.2/                      WiFi source patched for kernel 6.8 (+ the diff)
downloads/<ver>/            cached NVIDIA tarballs            (git-ignored)
bsp/<ver>/Linux_for_Tegra   extracted + patched BSP           (git-ignored)
backups/<ts>_jp<ver>_l4t<ver>/   partition dumps (timestamped + tagged)  (git-ignored)
```

## License

The project's own code (the scripts, the `ota-uploader/` tooling and the docs)
is released under the [MIT License](LICENSE).

Bundled third-party components keep their own licenses and are **not** MIT: the
NVIDIA L4T kernel device-tree blobs and the Realtek RTL8852BU driver/modules are
GPL-2.0, and the Realtek firmware, CycloneDDS and OpenSSL carry their upstream
terms. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). No NVIDIA
proprietary binaries are redistributed here.

## Acknowledgements

A big thank you to RoboLegion community! Visit us at [RoboLegion](https://robolegion.com) for more information and support.

## Support

If you like this project, please consider buying me a coffee:

<a href="https://www.buymeacoffee.com/legion1581" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" style="height: 60px !important;width: 217px !important;" ></a>
