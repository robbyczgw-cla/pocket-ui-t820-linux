# pocket-ui OS Linux Kernel for Anbernic RG556 (Unisoc T820 / UMS9620)

This repository contains the mainline Linux kernel patch series, kernel configuration, device tree files, out-of-tree audio module builder, and reproducible build scripts for the **Anbernic RG556** (Unisoc T820 / UMS9620) in **pocket-ui OS**.

It is published both as the complete GPL-2.0 kernel source for the RG556 alpha (`#239`) and as a clean, standalone patch stack that other Unisoc T820 Linux projects (such as `crisazas/rgslide-linux`) can inspect and reuse.

> **Pre-alpha test build for tinkerers.** Use it at your own risk: it comes with no warranty, and we can't take responsibility for damage, lost data or a handheld that needs a reflash. Back up anything important first. This kernel is free software under the GNU General Public License v2.0 and is distributed WITHOUT ANY WARRANTY; see [LICENSE](LICENSE).

## RG556 Pre-Alpha Requirements

- An Anbernic RG556 on stock Android V1.16 with an unlocked bootloader (your own prerequisite; not covered here; the install tool's `--dry-run` checks Slot A automatically)
- A microSD card
- A macOS or Linux computer with Python 3, `adb`, and `fastboot`
- The official RG556 firmware 1.11 package (`.pac`), read locally on your computer only to build a clean Slot B `vendor_boot` (Android V1.16 stays untouched)

pocket-ui OS installs to Slot B and leaves Android untouched in Slot A. Keep the microSD card inserted when powering on; without it, the RG556 shows "No microSD card found" after about a minute and powers off cleanly after 5 minutes (put the card back in and turn it on again). Switching back to Android is a `fastboot set_active a` slot switch (nothing is flashed), and returning to pocket-ui OS uses `rg556-install.py --switch-to-pocket-ui`.

Download and install files: https://github.com/robbyczgw-cla/pocket-ui/releases/tag/v0.8.1-rg556-alpha1

## Base Kernel Version

- **Upstream base**: Linux **6.18.55 LTS** (`linux-6.18.55.tar.xz`, SHA-256 `f410638061a165c12f42ab871d2f3fcd525515359b5faeee80969cff84524df9`)
- **Patch series**: 81 ordered patches in `patches/series` (each marked `ours`, `derived`, or `ported` in [CREDITS.md](CREDITS.md))
- **Release string**: `6.18.55-rg556-rocknix-v19h` (alpha build `#239`)

## Hardware Status (Pre-Alpha)

### What Works

- **CPU and thermals:** 8-core SMP, UMS9620 firmware CPU DVFS, and thermal sensors
- **Display:** 5.48-inch AMOLED at 60 Hz via UMS9620 DPU r6p0 handoff with VSync and brightness control
- **GPU:** Arm Mali-G57 via Panfrost with `DRIVER_SYNCOBJ_TIMELINE` and GPU devfreq up to 858 MHz (enabled via `dts/rg556-gpu.dtso`; the pre-alpha card defaults conservatively to 686 MHz)
- **Controls and feedback:** built-in gamepad buttons, SPI MCU Hall analog sticks and triggers, stick-ring LEDs, native `FF_RUMBLE` vibration over the UMP9620 PMIC vibrator, plus HID/FF support for external USB and Bluetooth gamepads
- **Audio:** speaker and 3.5 mm headphone output with automatic jack detection (built-in Unisoc ASoC stack plus 4 companion modules in `extmod-audio/`)
- **Wireless:** Wi-Fi and Bluetooth over SDIO (Unisoc Marlin3-Lite / SC2355)
- **Storage:** microSD with UHS tuning and UFS storage modules
- **Power and cooling:** AW32257 battery charging, UMP9620 fuel gauge and ADC, quiet PWM fan control (silent on power-off and reboot), and hardened UMP9620 PMIC power-off

### Known Pre-Alpha Issues

- **Standby:** screen-off only in this pre-alpha (s2idle system suspend and resume are not reliable; power off between longer sessions to save battery).
- **Graphics backend:** Vulkan (PanVK) is off by default; emulators default to OpenGL on Mesa 27 (Kraid) at 686 MHz (classic systems, PSP, and GameCube run great; demanding PS2 titles currently run slower than on stock Android).
- **Touchscreen:** not enabled in this pre-alpha.
- **USB-C OTG:** USB-C stays in device mode at boot, and the AW32257 5 V OTG boost is kept off by default (externally powered hubs can use `scripts/rg556-usb-mode.sh host-no-boost`).
- **Wi-Fi:** firmware roaming offload is disabled on interface open, and file copy throughput is modest (~4 to 5 MB/s).

## Required Runtime Firmware (Not Included)

No proprietary firmware binaries are included in this repository. At runtime, the drivers expect the following files from their respective sources:

- **Wi-Fi and Bluetooth (SC2355 / Marlin3-Lite)**: `wcnmodem.bin`, `sprd/wifi_board_config.ini`, `sprd/bt_configure_pskey.ini`, and `sprd/bt_configure_rf.ini` (from the device's stock Android firmware partitions).
- **Audio DSP (optional fallback)**: `agdsp.bin` (from the device's stock Android `l_agdsp` partition, only needed if the audio DSP was not already started before Linux).
- **Wi-Fi regulatory database**: `regulatory.db` and `regulatory.db.p7s` from upstream `wireless-regdb` (commonly installed under `/lib/firmware` on Linux build hosts).

## Repository Layout

- `patches/`: 81 ordered patches on top of mainline Linux 6.18.55 LTS plus `patches/series`
- `configs/rg556_defconfig`: exact `.config` for RG556 alpha kernel `#239`
- `dts/rg556-gpu.dtso`: GPU power-domain and Panfrost device tree overlay used with `#239`
- `dts/ums9620-anbernic-rg556.dts` and `dts/ums9620-anbernic-t820-common.dtsi`: reference mainline board device tree files for the Anbernic RG556 / T820 family
- `extmod-audio/`: source and generator for the 4 out-of-tree RG556 audio modules (`rg556-audio-pin.ko`, `rg556-agcp-dma.ko`, `rg556-audio-pcm.ko`, `rg556-audio-card.ko`)
- `scripts/build.sh`: end-to-end build script for `Image`, `Image.lk`, modules, `rg556-gpu.dtbo`, and optional `boot.img`
- `scripts/wrap-image.py` and `scripts/mkbootimg-v4.py`: arm64 2 MiB alignment wrapper and Android boot image v4 packer
- `scripts/rg556-usb-mode.sh`: optional userspace helper for USB-C role switching (`device`, `host-no-boost`, `host`)
- `LICENSE`, `LICENSES/`, and `CREDITS.md`: full license texts and per-patch attribution

## Building from Source

### Prerequisites (Debian / Ubuntu)

```sh
sudo apt-get install build-essential bc bison flex libssl-dev libelf-dev \
    gcc-aarch64-linux-gnu device-tree-compiler python3 curl xz-utils wireless-regdb
```

### Build Kernel, Modules, and Overlay

```sh
./scripts/build.sh
```

The script downloads and verifies `linux-6.18.55.tar.xz`, applies `patches/series`, builds `Image`, `Image.lk`, all in-tree and out-of-tree audio modules, and compiles `dts/rg556-gpu.dtbo` into `build/out/`.

Useful options:

```sh
# Reuse an already downloaded Linux 6.18.55 tarball
./scripts/build.sh --linux-tarball /path/to/linux-6.18.55.tar.xz

# Pack an Android v4 boot.img by supplying an initramfs archive
./scripts/build.sh --linux-tarball /path/to/linux-6.18.55.tar.xz --ramdisk /path/to/ramdisk.cpio.gz

# Build without embedding regulatory.db into the kernel image
./scripts/build.sh --no-extra-firmware
```

### Reproducing the Released Kernel

The released `Image.lk` (its SHA-256 is in the text of the `rg556-<build>` tag) comes out byte for byte the same from a fresh clone of that tag when built in an **Ubuntu 24.04** container with the packages above: `gcc-aarch64-linux-gnu` 13.3.0, `binutils-aarch64-linux-gnu` 2.42 and `wireless-regdb` 2026.05.30 (its `regulatory.db` is built into the kernel). Other compiler or regdb versions build a working kernel with a different hash.

`boot.img` additionally needs the stage-1 ramdisk shipped with the image (`rg556-stage1-*.tar.gz` in the image's source bundle), so it is reproducible only together with that bundle; its SHA-256 is listed with the image download.

## License and Credits

- **Linux kernel patches, drivers, and out-of-tree audio modules**: licensed under the **GNU General Public License v2.0** (see [LICENSE](LICENSE) and per-file headers).
- **Vendor-derived drivers**: parts of the Unisoc / Spreadtrum UMS9620 clock, regulator, charger, mailbox, SIP/DVFS/thermal, USB PHY, ASoC audio, WCN Wi-Fi/BT, and DPU display code are derived from the Unisoc Linux 5.4 BSP (`weikaizhi4/android_kernel_ums9620`, GPL-2.0), preserving upstream copyright notices and GPL-2.0 headers.
- **MIT-licensed components**: `scripts/rg556-usb-mode.sh`, the upstream Panfrost syncobj-timeline patch (`0079`), and referenced Kconfig fragments from `crisazas/rgslide-linux` are covered by the MIT License in [LICENSES/LICENSE-rgslide-linux](LICENSES/LICENSE-rgslide-linux). Additional MIT notices for `dikeckaan/mu300-linux`, `TianWen6654/F50-sistation`, and `thwonp/base618` are included in `LICENSES/`.
- **Full attribution**: see [CREDITS.md](CREDITS.md) for every upstream repository, tablet bring-up project, and a complete per-patch origin table (`ours`, `derived`, or `ported`).

Maintained by Robby Czesany (`robbyczgw-cla`).

## How this is made

This kernel is developed with the help of AI coding agents. Every change is reviewed, tested on a real RG556 and credited to its sources before it lands here.
