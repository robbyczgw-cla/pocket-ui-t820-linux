# Third-Party Credits and Provenance

This document records the upstream projects, tablet and handheld bring-up repositories, vendor kernel references, and per-patch origins used in the pocket-ui OS mainline Linux 6.18.55 kernel for the Anbernic RG556 (Unisoc T820 / UMS9620).

Patches in `patches/` preserve upstream copyright notices, license headers (SPDX or legacy GPL-2.0 boilerplate as shipped upstream), and `Based on:` / `Link:` / `Source:` / `Signed-off-by:` trailers, and add an explicit `Origin:` trailer stating whether each patch is **ours**, **derived**, or **ported**. Upstream C comments imported verbatim retain their original upstream documentation references (`OPEN-ITEMS.md` from `thwonp/linux-mainline-sprd`, `REPORT-T508N-mainline-bringup.md` from `test1122-1122/t508n_kernel`, and `docs/FINDINGS.md` from `dikeckaan/mu300-linux`).

## Upstream and Community Sources

| Project / Repository | Scope used in this kernel stack | License | URL |
| :--- | :--- | :--- | :--- |
| **Linux 6.18 LTS** | Base mainline kernel (`6.18.55` LTS), DRM/Panfrost, HID, USB, Input, IIO, PWM, Power-Supply, and `sc27xx` core drivers | GPL-2.0-only (with Linux-syscall-note) | https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git |
| **`crisazas/rgslide-linux`** | External gamepad HID/FF Kconfig reference (`89a03cf`, `8886160`), native `FF_RUMBLE` memless bridge pattern (`rgslide_joypad.c @ 87855b3`), Panfrost `DRIVER_SYNCOBJ_TIMELINE` (`0011 @ c062085`, MIT upstream patch applied to GPL-2.0 Panfrost source), USB-C OTG host role-switch script template (`rgslide-mainline-usb @ 87855b3`) | MIT (original scripts, configs, and patches, see `LICENSES/LICENSE-rgslide-linux`); GPL-2.0 (kernel modules and patched Linux sources) | https://github.com/crisazas/rgslide-linux |
| **`dikeckaan/mu300-linux`** & **`TianWen6654/F50-sistation`** | UMS9620 mainline base (`833616a` / `aff105fa`): `spi-sprd-adi` UMS9620 restart (`0001`), CCF clocks and resets, UMP9620 regulator, eFuse (`0004`), ADC (`0005`), fuel gauge (`0006`, `0010`, `0011`), breathing LEDs, IPA power domain, USB3 combo PHY, DWC3 userspace role switch (`0007`), `ump9620-pmic-wdt`, `mu300_thermal`, and `wrap-image.py` 2 MiB stub concept | MIT (scripts and docs, see `LICENSES/LICENSE-dikeckaan-mu300-f50`); GPL-2.0 (kernel patches and drivers) | https://github.com/dikeckaan/mu300-linux and https://github.com/TianWen6654/F50-sistation |
| **`test1122-1122/t508n_kernel`** | UMS9620 `ic ialluis` hang documentation (`REPORT-T508N-mainline-bringup.md @ 8fc0a6b`) referenced in patch `0044` | GPL-2.0 (kernel documentation/code) | https://github.com/test1122-1122/t508n_kernel |
| **`Yeamika/w202ds-linux`** & **`Yeamika/w202ds-linux-kernel`** | UMS9620 GPU power-domain bring-up and OPP/devfreq reference (`panfrost_ums9620.c`), DPU r6p0 display handoff reference (`w202_r6p0_main.c`), GPIO/EIC suspend wake-mask (`IRQCHIP_MASK_ON_SUSPEND`, commit `2baa59366`, PR #3 by `GeekerCloud-official`), CPU firmware DVFS reference, AUDCP no-suspend model | GPL-2.0 | https://github.com/Yeamika/w202ds-linux and https://github.com/Yeamika/w202ds-linux-kernel |
| **`thwonp/base618`** & **`thwonp/linux-mainline-sprd`** | Unisoc vendor-port ASoC audio stack (`sound/soc/sprd/vendor/`, `sprd-audcp-boot.c`), Marlin3-Lite SC2355 SDIO WCN core (`sprdwcn`), `sc23xx` cfg80211 Wi-Fi driver, `btsprdsdio` Bluetooth HCI driver, quiet late SDHCI interrupt patch (`rotate-fixes @ 8dd3fac`) | MIT (tooling and docs in `base618`, see `LICENSES/LICENSE-thwonp-base618`); GPL-2.0 (kernel drivers and patches) | https://github.com/thwonp/base618 and https://github.com/thwonp/linux-mainline-sprd |
| **`beebono/linux-mainline-sprd`** & **`beebono/rg-rotate-linux`** | SDHCI UHS tuning and power sequence fixes (Otto Pflueger), DSI cold-init and panel bridge ordering, SPI MCU joypad reference, SDIO/WDT suspend patterns | GPL-2.0 | https://github.com/beebono/linux-mainline-sprd and https://github.com/beebono/rg-rotate-linux |
| **Unisoc / Spreadtrum UMS9620 Vendor Kernel 5.4** (`weikaizhi4/android_kernel_ums9620`) | Register maps and GPL-2.0 BSP drivers for UMS9620 clocks/resets, UMP9620 PMIC/ADI/power-off/regulator/ADC/codec, AW32257 charger, SC2355 `sprdwcn` SDIO Wi-Fi/BT, DPU r6p0, VBC v4 / AGDSP / MCDT r2p0, Unisoc r2 mailbox, SIP/CPU DVFS/thermal (Copyright (C) Spreadtrum Communications Inc. / Unisoc, Inc.) | GPL-2.0 | https://github.com/weikaizhi4/android_kernel_ums9620 |
| **ROCKNIX (`ROCKNIX/distribution`)** | `rocknix-singleadc-joypad` (SM4450) and SPI MCU joypad (RK3576) design models for `rg556-singleadc-joypad.c` and the RG556 SPI MCU joypad driver, tag 20261101 (commit cefc14339a4a) | GPL-2.0 / component licenses | https://github.com/ROCKNIX/distribution |

## Vendor-Derived Components

The following kernel drivers and headers in the patch series are derived from or ported from the Unisoc / Spreadtrum UMS9620 Linux 5.4 vendor kernel (`weikaizhi4/android_kernel_ums9620`, GPL-2.0), preserving upstream `Spreadtrum Communications Inc.` / `Unisoc, Inc.` copyright notices, `MODULE_AUTHOR` lines, and GPL-2.0 license headers as shipped:

- **Clocks, resets, and SoC register headers**: `drivers/clk/sprd/ums9620-*`, `drivers/clk/sprd/reset.*`, `include/dt-bindings/clock/sprd,ums9620-clk.h`, `include/dt-bindings/reset/sprd,ums9620-reset.h`, `include/dt-bindings/soc/sprd,qogirn6pro-*.h` (via `TianWen6654/F50-sistation`)
- **PMIC regulator, ADI, ADC, fuel gauge, and charger**: `drivers/regulator/ump9620-regulator.c`, `drivers/spi/spi-sprd-adi.c`, `drivers/iio/adc/sc27xx_adc.c`, `drivers/power/supply/aw32257.c` (`Copyright (C) 2021 Spreadtrum Communications Inc.`)
- **CPU firmware DVFS, SIP service, and thermal**: `drivers/firmware/sprd_sip_svc.c`, `include/linux/sprd_sip_svc.h`, `drivers/cpufreq/sprd-cpufreq-v2*`, `drivers/thermal/sprd_thermal_r5p0.c`
- **USB3 PHY and IPA power domain**: `drivers/pmdomain/sprd/ums9620-ipa-sys.c`, `drivers/usb/phy/phy-sprd-ums9620-ssphy.c` (via `TianWen6654/F50-sistation`)
- **Mailbox and ASoC audio stack**: `drivers/mailbox/unisoc-mailbox-r2.c`, `sound/soc/sprd/vendor/*`, `sound/soc/sprd/vendor/ump9620/*` (via `thwonp/linux-mainline-sprd` and Unisoc 5.4 BSP)
- **Wi-Fi and Bluetooth WCN stack**: `drivers/net/wireless/sprdwcn/*`, `drivers/net/wireless/unisoc/*`, `drivers/bluetooth/btsprd_*` (via `thwonp/linux-mainline-sprd` and Unisoc 5.4 `wcn_bsp`)
- **Display DPU r6p0, DSI, and panel register table**: `drivers/gpu/drm/sprd/*`, plus `drivers/gpu/drm/panel/panel-truly-ch13721b.c` (GPL-2.0-only DRM panel driver containing hardware timing and DCS initialization register values transcribed from the RG556 stock Android DTBO)

## Bundled Firmware Databases

- **wireless-regdb** (`wireless-regdb 2026.05.30`, ISC-style licence, <https://git.kernel.org/pub/scm/linux/kernel/git/sforshee/wireless-regdb.git>): the regulatory database `regulatory.db`/`regulatory.db.p7s` is built into the kernel via `CONFIG_EXTRA_FIRMWARE`. The verbatim upstream tarball is shipped in the image's corresponding-source bundle.

## Non-GPL (MIT) Licensed Components

Standalone verbatim copies of upstream MIT licenses are shipped in `LICENSES/`:

- `LICENSES/LICENSE-rgslide-linux` (MIT, `Copyright (c) 2026 rgslide-linux contributors`): applies to `scripts/rg556-usb-mode.sh` (derived from `rgslide-mainline-usb`), to the upstream Panfrost timeline patch `0079` (`From: rgslide-linux <dev@rgslide-linux>`, modifying GPL-2.0 `drivers/gpu/drm/panfrost/panfrost_drv.c`), and covers config references derived from `crisazas/rgslide-linux` (`arch/arm64/configs/rg556_ext_gamepads.config` and `arch/arm64/configs/rg556_usb_otg.config` in patches `0077` and `0080`).
- `LICENSES/LICENSE-dikeckaan-mu300-f50` (MIT, `Copyright (c) 2026 dikeckaan`): covers the non-GPL script and documentation components of `dikeckaan/mu300-linux` and `TianWen6654/F50-sistation` (including the 2 MiB branch-stub concept rewritten in `scripts/wrap-image.py`).
- `LICENSES/LICENSE-thwonp-base618` (MIT, `Copyright (c) 2026 Thwonp`): covers the non-GPL tooling and documentation of `thwonp/base618`.
- `dts/rg556-gpu.dtso`, `scripts/wrap-image.py`, and `scripts/mkbootimg-v4.py` are original files (`Copyright (c) 2026 Robby Czesany`) dual-licensed `GPL-2.0-only OR MIT`.
- `extmod-audio/gen.py` (`Copyright (c) 2026 Robby Czesany`, `GPL-2.0-only`) transforms in-tree GPL-2.0 kernel sources while preserving their original copyright and GPL-2.0 notices.

## Per-Patch Origin and License Table

All 81 patches in `patches/series` apply cleanly in order on top of mainline Linux `6.18.55`.

| Patch | Subject | Origin | Source / Reference | License |
| :--- | :--- | :--- | :--- | :--- |
| `0001` | spi: sprd-adi: import F50 UMS9620 restart support | **ported** | TianWen6654/F50-sistation @ aff105fa (0001-spi-sprd-adi) | GPL-2.0 |
| `0002` | clk: sprd: support UMS9620 using the F50 clock port | **ported** | TianWen6654/F50-sistation @ aff105fa (UMS9620 CCF clock/reset port, Spreadtrum/Unisoc 5.4 BSP) | GPL-2.0 |
| `0003` | mfd: regulator: import F50 UMP9620 GPU supply support | **ported** | TianWen6654/F50-sistation @ aff105fa (UMP9620 regulator port, Spreadtrum 5.4 BSP) | GPL-2.0 |
| `0004` | pmdomain: sprd: sequence UMS9620 display and GPU power | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 & TianWen6654/F50-sistation @ aff105fa | GPL-2.0-only |
| `0005` | gpio: sprd: enable the optional AP GPIO clock | **ours** | pocket-ui RG556 bring-up | GPL-2.0 |
| `0006` | drm: sprd: add UMS9620 DPU r6p0 and cold DSI bring-up | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 & beebono/rg-rotate-linux @ 94d2d273 | GPL-2.0 |
| `0007` | drm: panel: add RG556 Truly GVO548 CH13721B | **derived** | RG556 stock DTBO hardware register table & beebono/linux-mainline-sprd @ 464b3e7b | GPL-2.0-only (driver; hardware register init values from stock DTBO) |
| `0008` | iio: adc: sc27xx: Add UMP9620 PMIC ADC support | **ported** | TianWen6654/F50-sistation @ aff105fa (0005-iio-sc27xx-adc-add-UMP9620.patch) | GPL-2.0 |
| `0009` | gpio: pmic-eic-sprd: Add sprd,ump96xx-eic and sprd,sc27xx-eic compatibles | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (gpio-pmic-eic-sprd.c) | GPL-2.0 |
| `0010` | pwm: sprd: Add UMS9620 (qogirn6pro) PWM support | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (pwm-sprd.c) | GPL-2.0 |
| `0011` | hwmon: (pwm-fan) Support optional enable-gpios | **ours** | pocket-ui RG556 bring-up | GPL-2.0 |
| `0012` | Input: sc27xx-vibra - add UMP9620 vibrator support | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (sc27xx-vibra.c) | GPL-2.0 |
| `0013` | leds: sc27xx-bltc: Add UMP9620 PMIC breathing LED support | **ported** | TianWen6654/F50-sistation @ aff105fa (leds-sc27xx-bltc.c) | GPL-2.0 |
| `0014` | Input: joystick - add Anbernic RG556 SPI MCU joypad and stick-ring LED driver | **derived** | ROCKNIX/distribution @ cefc14339a4a (tag 20261101, RK3576 SPI MCU joypad patches 0010-0013) design model, RG556 stock protocol | GPL-2.0-or-later |
| `0015` | Input: joystick - add Anbernic RG556 singleadc-joypad driver | **derived** | ROCKNIX/distribution @ cefc14339a4a (tag 20261101, SM4450 0053 singleadc-joypad) design model | GPL-2.0-or-later |
| `0016` | nvmem: sc27xx-efuse: UMP9620 (UMS9620's PMIC) | **ported** | TianWen6654/F50-sistation @ aff105fa (0004-nvmem-sc27xx-efuse-add-UMP9620.patch) | GPL-2.0 |
| `0017` | mailbox: add Unisoc r2 mailbox (UMS9620) | **ported** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (Unisoc 5.4 BSP r2 mailbox) | GPL-2.0-only |
| `0018` | ASoC: sprd: import the UMS512 vendor-port audio stack (base618) | **ported** | thwonp/linux-mainline-sprd @ 8dd3fac (thwonp/base618, beebono, Unisoc 5.4 BSP audio stack) | GPL-2.0 |
| `0019` | ASoC: sprd: vendor: build on 6.18 (pcm_construct/pcm_destruct) | **ours** | pocket-ui Linux 6.18 compatibility fix | GPL-2.0 |
| `0020` | ASoC: sprd: vendor: add MCDT r2p0 (UMS9620) | **ported** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (Unisoc 5.4 BSP MCDT r2p0) & thwonp/linux-mainline-sprd | GPL-2.0 |
| `0021` | ASoC: sprd: vendor: UMS9620 flavour with the UMP9620 codec | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (UMP9620 codec/power BSP) & thwonp/linux-mainline-sprd | GPL-2.0 |
| `0022` | ASoC: sprd: vendor: card: leave out dai-links without a driver | **ours** | pocket-ui RG556 audio bring-up | GPL-2.0 |
| `0023` | soc: sprd: audcp-boot: UMS9620 vendor binding, keep an LK-booted DSP | **derived** | thwonp/linux-mainline-sprd @ 8dd3fac (sprd-audcp-boot.c) & RG556 UMS9620 vendor binding | GPL-2.0-only |
| `0024` | ASoC: sprd: vendor: UMP9620 headphone jack detection (plug state) | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (sprd-headset-ump9620.c) | GPL-2.0 |
| `0025` | pmdomain: sprd: port the UMS9620 IPA domain from F50 | **ported** | TianWen6654/F50-sistation @ aff105fa (ums9620-ipa-sys.c, Spreadtrum 5.4 BSP) | GPL-2.0-only |
| `0026` | usb: phy: port the UMS9620 DWC3 combo PHY from F50 | **ported** | TianWen6654/F50-sistation @ aff105fa (phy-sprd-ums9620-ssphy.c, Spreadtrum 5.4 BSP) | GPL-2.0-only |
| `0027` | usb: dwc3: match the UMS9620 wrapper and core | **ported** | TianWen6654/F50-sistation @ aff105fa (UMS9620 DWC3 DT matches) | GPL-2.0 |
| `0028` | power: supply: sc27xx_fuel_gauge: UMP9620 (UMS9620's PMIC) | **ported** | TianWen6654/F50-sistation @ aff105fa (0006-power-sc27xx-fuel-gauge-add-UMP9620.patch) | GPL-2.0 |
| `0029` | power: supply: sc27xx_fuel_gauge: the status from the U30 Air's charger | **ported** | TianWen6654/F50-sistation @ aff105fa (0010-power-sc27xx-fuel-gauge-status-from-bq256xx.patch) | GPL-2.0 |
| `0030` | power: supply: sc27xx_fuel_gauge: UMP9620's saved capacity in Android's format, 100 % on the charger's Full | **ported** | TianWen6654/F50-sistation @ aff105fa (0011-power-sc27xx-fuel-gauge-UMP9620-saved-capacity-and-full.patch) | GPL-2.0 |
| `0031` | power: supply: use AW32257 status for the fuel gauge | **ours** | pocket-ui RG556 fuel gauge integration | GPL-2.0 |
| `0032` | power: supply: port AW32257 for supervised RG556 charging | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (aw32257_charger.c, Copyright (C) 2021 Spreadtrum Communications Inc.) | GPL-2.0-only |
| `0033` | power: supply: reject uncalibrated UMP9620 temperature samples | **ours** | pocket-ui RG556 fuel gauge fix | GPL-2.0 |
| `0034` | mmc: sdhci-sprd: Implement SD UHS tuning | **ported** | beebono/linux-mainline-sprd @ 75caf14e4d24 (Otto Pflueger, SD UHS tuning) | GPL-2.0 |
| `0035` | mmc: sdhci-sprd: Fix tuning routine | **ported** | beebono/linux-mainline-sprd @ 836463c001a9 (Otto Pflueger, SD tuning fix) | GPL-2.0 |
| `0036` | mmc: sdhci-sprd: Fix power sequence | **ported** | beebono/linux-mainline-sprd @ f12e2b57a789 (Otto Pflueger, SD power sequence fix) | GPL-2.0 |
| `0037` | mmc: sdhci-sprd: acknowledge the late interrupt after an error quietly | **ported** | thwonp/linux-mainline-sprd (rotate-fixes @ 8dd3fac, thwonp, quiet late SDHCI interrupt) | GPL-2.0 |
| `0038` | net: wireless: add the Unisoc sprdwcn Marlin3-Lite (SC2355) SDIO WCN core | **ported** | thwonp/linux-mainline-sprd @ 8dd3fac (Noxwell, crackerjacques, jackheinlein, thwonp; Unisoc 5.4 wcn_bsp) | GPL-2.0 |
| `0039` | wifi: add the Unisoc sc23xx cfg80211 driver (SC2355 over SDIO) | **ported** | thwonp/linux-mainline-sprd @ 8dd3fac (Otto Pflueger, Noxwell, crackerjacques, thwonp) | GPL-2.0 |
| `0040` | Bluetooth: add btsprdsdio for the Unisoc Marlin3-Lite (SC2355) over SDIO | **ported** | thwonp/linux-mainline-sprd @ 8dd3fac (Otto Pflueger, Noxwell, thwonp) | GPL-2.0-only |
| `0041` | wifi: sc23xx: build on 6.18 (add_key/del_key take the net_device) | **ours** | pocket-ui Linux 6.18 compatibility fix | GPL-2.0 |
| `0042` | Bluetooth: btsprdsdio: take a fixed BD address from a module parameter | **ours** | pocket-ui RG556 Bluetooth bring-up | GPL-2.0-only |
| `0043` | wifi: sc23xx: defer the SDIO probe until wcnmodem.bin is reachable | **ours** | pocket-ui RG556 Wi-Fi bring-up | GPL-2.0 |
| `0044` | arm64: RG556 bring-up, UMS9620 I-cache workaround, and PMIC watchdog | **derived** | pocket-ui RG556 bring-up, dikeckaan/mu300-linux @ 833616a (ump9620-pmic-wdt.c), test1122-1122/t508n_kernel @ 8fc0a6b (ic ialluis finding) & weikaizhi4/android_kernel_ums9620 @ dfab7ff34 | GPL-2.0 |
| `0045` | cpufreq/thermal: add UMS9620 firmware DVFS and thermal support for RG556 | **derived** | Yeamika/w202ds-linux @ 815a26419, dikeckaan/mu300-linux @ 833616a & weikaizhi4/android_kernel_ums9620 (Unisoc 5.4 SIP/DVFS/thermal) | GPL-2.0 |
| `0046` | power: supply: aw32257: charge current option, CEN-only inhibit with VBUS, 124 mA termination | **ours** | pocket-ui RG556 charger tuning (Awinic AW32257 datasheet V1.5) | GPL-2.0-only |
| `0047` | power: supply: aw32257: charge a deeply discharged battery, stock JEITA bands | **ours** | pocket-ui RG556 charger JEITA bands (Awinic AW32257 datasheet V1.5) | GPL-2.0-only |
| `0048` | power: supply: aw32257: read-only register dump and state log | **ours** | pocket-ui RG556 charger diagnostics | GPL-2.0-only |
| `0049` | cpufreq: let the core publish available frequencies on UMS9620 | **ours** | pocket-ui Linux 6.18 cpufreq fix | GPL-2.0 |
| `0050` | power: supply: aw32257: accept LK's REG06 ceiling, require ceiling >= ICHG | **ours** | pocket-ui RG556 charger REG06 ceiling fix | GPL-2.0-only |
| `0051` | drm/panfrost: opt in to RG556 TGPLL devfreq with GPU thermal cap | **derived** | Yeamika/w202ds-linux @ 82cb17b1 & dikeckaan/mu300-linux @ 833616a | GPL-2.0 |
| `0052` | gpio: sprd: mask non-wakeup EIC/GPIO lines in hardware across suspend | **ported** | Yeamika/w202ds-linux-kernel @ 2baa59366 (GeekerCloud-official, PR #3) | GPL-2.0 |
| `0053` | Input: rg556-singleadc - report A and B by position | **ours** | pocket-ui RG556 gamepad positional mapping | GPL-2.0-or-later |
| `0054` | drm/panfrost: qualify RG556 GPU OPPs above 384 MHz | **derived** | Yeamika/w202ds-linux @ 82cb17b1 (panfrost_ums9620) | GPL-2.0 |
| `0055` | pmdomain: sprd: admit the inherited RG556 1716 MHz GPLL | **derived** | Yeamika/w202ds-linux @ 82cb17b1 (panfrost_ums9620) | GPL-2.0-only |
| `0056` | drm: sprd: add RG556 UMS9620 DPU r6p0 display handoff driver | **derived** | Yeamika/w202ds-linux @ 82cb17b (w202_r6p0_main.c) & weikaizhi4/android_kernel_ums9620 (dpu_r6p0.c) | GPL-2.0-only |
| `0057` | drm/sprd: rg556-lk: never send DCS 0x51 0x00, sleep while waiting for the DSI FIFO | **derived** | Yeamika/w202ds-linux @ 82cb17b & weikaizhi4/android_kernel_ums9620 (dpu_r6p0.c, sprd_dsi_panel.c) | GPL-2.0-only |
| `0058` | arm64: make the RG556 framebuffer diagnostics optional | **ours** | pocket-ui RG556 quiet boot diagnostics toggle | GPL-2.0 |
| `0059` | wifi: sc23xx: report signal and bitrate via get_station | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (sc2355 wlan_combo get_station) | GPL-2.0 |
| `0060` | wifi: sc23xx: sdio: drop queued TCP ACKs that a newer ACK supersedes | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (sc2355 tcp_ack.c) | GPL-2.0 |
| `0061` | drm: sprd: synchronize RG556 LK flips and validate the DSI FIFO | **derived** | Yeamika/w202ds-linux @ 82cb17b (w202_r6p0_main.c) & weikaizhi4/android_kernel_ums9620 (dpu_r6p0.c) | GPL-2.0-only |
| `0062` | spi: sprd-adi: hold the RG556 loop's PMIC watchdog across system sleep | **derived** | beebono/linux-mainline-sprd @ 0600b55bf & dikeckaan/mu300-linux @ 833616a | GPL-2.0 |
| `0063` | pmdomain: sprd: test the RG556 858 MHz OPP at stock BIN2 voltage | **ours** | pocket-ui RG556 858 MHz GPU OPP BIN2 voltage qualification | GPL-2.0-only |
| `0064` | ASoC: sprd: vendor: vbc: keep AUDCP on across system sleep | **derived** | Yeamika/w202ds-linux @ 82cb17b (Devices/audio no-suspend model) | GPL-2.0 |
| `0065` | ASoC: sprd: vendor: UMS9620 PMU offsets for the AGDSP sleep, off by default | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (sprd,qogirn6pro-regs.h) & thwonp/linux-mainline-sprd @ bb86f708a | GPL-2.0 |
| `0066` | wifi: sc23xx/sdiohal: keep the SDIO bus untouched across system sleep | **derived** | beebono/linux-mainline-sprd @ 7651e5c25 & weikaizhi4/android_kernel_ums9620 (sc2355) | GPL-2.0 |
| `0067` | wifi: sdiohal: park RX while the SDIO bus is suspended | **ours** | pocket-ui RG556 SDIO suspend RX parking | GPL-2.0 |
| `0068` | Input: rg556-singleadc - parse linux,input-type before positional remap | **ours** | pocket-ui RG556 joypad positional remap fix | GPL-2.0-or-later |
| `0069` | hwmon: pwm-fan: disable enable GPIO and regulator across system suspend | **ours** | pocket-ui RG556 PWM fan suspend fix | GPL-2.0 |
| `0070` | cpuidle: psci: add disable_cluster boot param to skip cluster-pd at probe | **ours** | pocket-ui RG556 PSCI cpuidle cluster-pd option | GPL-2.0 |
| `0071` | power: supply: aw32257: clear the OTG pin override at shutdown | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (aw32257_charger.c) & Awinic AW32257 V1.5 | GPL-2.0-only |
| `0072` | spi: sprd-adi: keep PMIC WDT armed through shutdown, verify power-off/rearm, harden restart | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (sc27xx-poweroff) & dikeckaan/mu300-linux @ 833616a | GPL-2.0 |
| `0073` | wifi: sc23xx: fire-and-forget disable firmware roaming on interface open | **ours** | pocket-ui RG556 Wi-Fi roaming mitigation | GPL-2.0 |
| `0074` | iio: adc: sc27xx: hold UMP9620 26 MHz vote while awake, add soft-reset recovery and backoff | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (sc27xx_adc.c) | GPL-2.0 |
| `0075` | power: supply: sc27xx-fgu: fall back to nominal resistance on temp read error and fix temp unit | **ours** | pocket-ui RG556 fuel gauge temperature fallback and unit fix | GPL-2.0 |
| `0076` | spi: sprd-adi: serialize ADI accesses, add terminal sys_off lock path and UMS9620 write_wait | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (spi-sprd-adi write_wait) & pocket-ui ADI serialization | GPL-2.0 |
| `0077` | arm64: configs: rg556: enable external gamepad HID/FF drivers and multicolor LEDs | **derived** | crisazas/rgslide-linux @ 89a03cf / 8886160 (MIT config reference) | GPL-2.0-only (derived from MIT config) |
| `0078` | Input: rg556-singleadc - bridge native FF_RUMBLE to UMP9620 PMIC vibrator | **derived** | crisazas/rgslide-linux @ 87855b3 (rgslide_joypad.c) & Linux 6.18.55 sc27xx-vibra.c | GPL-2.0-or-later |
| `0079` | drm/panfrost: advertise DRIVER_SYNCOBJ_TIMELINE | **ported** | crisazas/rgslide-linux @ c062085 (0011-drm-panfrost-enable-syncobj-timeline.patch, MIT upstream patch) | MIT (upstream patch) / GPL-2.0 (patched Panfrost file) |
| `0080` | usb: dwc3, power: aw32257: enable userspace USB-C OTG host switch on UMS9620 | **derived** | dikeckaan/mu300-linux @ 833616a (0007-usb-dwc3) & crisazas/rgslide-linux @ 8886160 / 87855b3 (MIT config/script reference) | GPL-2.0 (Kconfig ref MIT) |
| `0081` | spi: sprd-adi: harden UMP9620 PMIC power-off sequence | **derived** | weikaizhi4/android_kernel_ums9620 @ dfab7ff34 (sc27xx-poweroff, sprd,ump9620-regs.h) & dikeckaan/mu300-linux @ 833616a | GPL-2.0 |

## Maintainer Attribution

Anbernic RG556 mainline Linux integration and original patches:
`Robby Czesany <239660374+robbyczgw-cla@users.noreply.github.com>`
