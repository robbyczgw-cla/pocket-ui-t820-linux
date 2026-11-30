#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
# Copyright (c) 2026 Robby Czesany
"""Generate the out-of-tree RG556 audio module sources from the patched
Linux 6.18.55 kernel tree (argv[1]).

rg556-agcp-dma.c   drivers/dma/sprd-dma.c, binds only the AGCP DMA
                   (0x56650000), can create its device although the DT node
                   is disabled, optional IRQ override (irq_spi=56)
rg556-audio-pcm.c  vendor sprd-dmaengine-pcm.c under the driver name
                   rg556-audio-pcm, buffer_bytes_max clamped to the
                   preallocated buffer
card/*.c           vendor machine card (vbc-rxpx + card utils) under the
                   driver name rg556-audio-card, keep_links= filter
All copies: EXPORT_SYMBOL stripped (the built-in originals keep theirs) and
the weak agdsp_access_* stubs turned into plain declarations, so the
copies call the real built-in agdsp-access.
"""
import os, re, sys

K = sys.argv[1]
OUT = os.path.dirname(os.path.abspath(__file__))
V = os.path.join(K, "sound/soc/sprd/vendor")


def rd(p):
    return open(p).read()


def wr(p, s):
    p = os.path.join(OUT, p)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "w").write(s)
    print("wrote", p)


def sub1(s, old, new):
    assert s.count(old) == 1, (old[:60], s.count(old))
    return s.replace(old, new)


def unweak(s):
    return re.sub(r'(int agdsp_access_(enable|disable)\(void\))\s*__attribute__\s*\(\(weak, alias\("__agdsp_access_\w+"\)\)\);',
                  r'\1;', s)


# ---------------------------------------------------------------- AGCP DMA
s = rd(os.path.join(K, "drivers/dma/sprd-dma.c"))
s = sub1(s, '''static int sprd_dma_probe(struct platform_device *pdev)
{
	struct device_node *np = pdev->dev.of_node;
	struct sprd_dma_dev *sdev;
	struct sprd_dma_chn *dma_chn;
	u32 chn_count;
	int ret, i;
''', '''#include <linux/of_address.h>
#include <linux/of_irq.h>\n#include <linux/of_platform.h>
#include <linux/irqdomain.h>

#define RG556_AGCP_DMA_BASE	0x56650000
static int irq_spi;
module_param(irq_spi, int, 0444);
MODULE_PARM_DESC(irq_spi, "use this GIC SPI instead of the DT interrupt (W202DS measured 56, stock DT says 55); 0 = DT");

static int rg556_dma_irq(struct platform_device *pdev)
{
	struct device_node *parent;
	struct irq_fwspec fw = { .param_count = 3 };
	int irq;

	if (irq_spi <= 0)
		return platform_get_irq(pdev, 0);
	parent = of_irq_find_parent(pdev->dev.of_node);
	if (!parent)
		return -ENODEV;
	fw.fwnode = of_fwnode_handle(parent);
	fw.param[0] = 0;		/* GIC_SPI */
	fw.param[1] = irq_spi;
	fw.param[2] = IRQ_TYPE_LEVEL_HIGH;
	irq = irq_create_fwspec_mapping(&fw);
	of_node_put(parent);
	dev_info(&pdev->dev, "rg556: IRQ from SPI %d (virq %d) instead of the DT\\n", irq_spi, irq);
	return irq ? irq : -EINVAL;
}

static int sprd_dma_probe(struct platform_device *pdev)
{
	struct device_node *np = pdev->dev.of_node;
	struct sprd_dma_dev *sdev;
	struct sprd_dma_chn *dma_chn;
	struct resource rg_res;
	u32 chn_count;
	int ret, i;

	/* only the AGCP DMA; the AP DMA stays with the built-in (blacklisted) driver */
	if (of_address_to_resource(np, 0, &rg_res) || rg_res.start != RG556_AGCP_DMA_BASE)
		return -ENODEV;
''')
s = sub1(s, "	sdev->irq = platform_get_irq(pdev, 0);", "	sdev->irq = rg556_dma_irq(pdev);")
if os.environ.get("RG556_DMA_STEP"):
    # Based on: UMS9620 vendor kernel 5.4 (weikaizhi4/android_kernel_ums9620 @dfab7ff34, drivers/dma/sprd-dma.c
    # sprd_dma_fill_desc, l. 823-825 / 841-843): a slave config port_window_size overrides the step. The vendor PCM
    # passes its 4-byte stride for interleaved stereo there (desc->src_step); mainline always steps by the bus width,
    # so each channel read L0,R0,L1,R1.. and half of every period was dropped (RG556, 27.11.2026).
    s = sub1(s, """		src_step = sprd_dma_get_step(slave_cfg->src_addr_width);""",
             """		src_step = slave_cfg->src_port_window_size ?
			   slave_cfg->src_port_window_size :
			   sprd_dma_get_step(slave_cfg->src_addr_width);""")
    s = sub1(s, """		dst_step = sprd_dma_get_step(slave_cfg->dst_addr_width);""",
             """		dst_step = slave_cfg->dst_port_window_size ?
			   slave_cfg->dst_port_window_size :
			   sprd_dma_get_step(slave_cfg->dst_addr_width);""")
s = sub1(s, '		.name = "sprd-dma",', '		.name = "rg556-agcp-dma",')
s = sub1(s, "module_platform_driver(sprd_dma_driver);", '''/*
 * The test DTs have the AGCP DMA node disabled (diag v2), so no platform
 * device exists for it. Create one by hand (same node, its reg) and force it
 * onto this driver; with an enabled node the existing device is used.
 */
static struct platform_device *rg556_dma_pdev;

static int __init rg556_agcp_dma_init(void)
{
	struct device_node *np;
	struct platform_device *pdev;
	struct resource res;
	int ret;

	np = of_find_node_by_path("/soc/agcp/dma-controller@56650000");
	if (!np)
		return -ENODEV;
	pdev = of_find_device_by_node(np);
	if (!pdev) {
		ret = of_address_to_resource(np, 0, &res);
		if (ret)
			goto put;
		pdev = platform_device_alloc("56650000.dma-controller", PLATFORM_DEVID_NONE);
		if (!pdev) {
			ret = -ENOMEM;
			goto put;
		}
		device_set_node(&pdev->dev, of_fwnode_handle(of_node_get(np)));
		ret = platform_device_add_resources(pdev, &res, 1);
		if (!ret)
			ret = device_set_driver_override(&pdev->dev, "rg556-agcp-dma");
		if (ret) {
			platform_device_put(pdev);
			goto put;
		}
		pr_info("rg556-agcp-dma: DT node disabled, created %s by hand\\n", dev_name(&pdev->dev));
		rg556_dma_pdev = pdev;
	} else {
		pr_info("rg556-agcp-dma: using existing device %s (driver %s)\\n", dev_name(&pdev->dev),
			pdev->dev.driver ? pdev->dev.driver->name : "none");
		device_set_driver_override(&pdev->dev, "rg556-agcp-dma");
		put_device(&pdev->dev);
	}
	ret = platform_driver_register(&sprd_dma_driver);
	if (ret)
		goto put;
	if (rg556_dma_pdev) {
		ret = platform_device_add(rg556_dma_pdev);
		if (ret) {
			platform_device_put(rg556_dma_pdev);
			rg556_dma_pdev = NULL;
		}
	}
	/* not removable: the PCM keeps channels, a clean exit is not worth it */
	ret = 0;
put:
	of_node_put(np);
	return ret;
}
module_init(rg556_agcp_dma_init);''')
wr("rg556-agcp-dma.c", s)
# Local copies of the two private DMA headers: quoted includes resolve next to the
# generated source first, so BUG_ON() file names stay relative to this module
# directory (-fmacro-prefix-map) instead of baking in the absolute kernel tree path.
for h in ["virt-dma.h", "dmaengine.h"]:
    wr(h, rd(os.path.join(K, "drivers/dma", h)))

# ---------------------------------------------------------------- vendor PCM
s = unweak(rd(os.path.join(V, "sprd-dmaengine-pcm.c")))
s = sub1(s, '		.name = "sprd-pcm-audio",', '		.name = "rg556-audio-pcm",')
s = sub1(s, '''	} else {
		snd_soc_set_runtime_hwparams(substream,
			&sprd_pcm_hardware_v1);
''', '''	} else {
		snd_soc_set_runtime_hwparams(substream,
			&sprd_pcm_hardware_v1);
		/*
		 * Never offer interleaved stereo: the vendor code asks for a 4-byte DMA stride
		 * (desc->src_step) to pick L or R out of interleaved frames, but mainline sprd-dma
		 * always steps by the bus width (sprd_dma_get_step(src_addr_width)), so each channel
		 * reads L0,R0,L1,R1.. and plays at half pitch (RG556 measurement 27.11.2026).
		 * Non-interleaved (planar) is what PipeWire uses and what W202DS allows only
		 * (Devices/audio/README.md: NONINTERLEAVED); ALSA plug/PipeWire convert.
		 */
''' + ("		runtime->hw.info &= ~(SNDRV_PCM_INFO_INTERLEAVED);\n" if os.environ.get("RG556_PLANAR_ONLY") else "") + ("		/* no pause (W202DS w202_audio_pcm.c: info without SNDRV_PCM_INFO_PAUSE): a paused DMA leaves VBC/DAC running on an empty FIFO */\n		runtime->hw.info &= ~(SNDRV_PCM_INFO_PAUSE);\n" if os.environ.get("RG556_NO_PAUSE") else "") + '''		/* never offer more than was preallocated (0x20000, RG Slide panic) */
		if (substream->dma_buffer.bytes &&
		    runtime->hw.buffer_bytes_max > substream->dma_buffer.bytes) {
			pr_info("%s: buffer_bytes_max %zu -> %zu (preallocated)\\n",
				__func__, runtime->hw.buffer_bytes_max,
				substream->dma_buffer.bytes);
			runtime->hw.buffer_bytes_max = substream->dma_buffer.bytes;
		}
''')
wr("rg556-audio-pcm.c", s)

# ---------------------------------------------------------------- card
for f in ["sprd-asoc-card-utils-hook.c", "sprd-asoc-card-utils-legacy.c"]:
    wr("card/" + f, unweak(rd(os.path.join(V, f))))
s = unweak(rd(os.path.join(V, "sprd-asoc-card-utils.c")))
s = sub1(s, '''static char *skip_links;
module_param(skip_links, charp, 0444);
MODULE_PARM_DESC(skip_links, "comma-separated dai-link names to leave out");
''', '''static char *skip_links;
module_param(skip_links, charp, 0444);
MODULE_PARM_DESC(skip_links, "comma-separated dai-link names to leave out");

/*
 * This kernel config uses static ALSA minors: 8 PCM devices per card, and the PCM device
 * number is the link index. Keep only the links named here (in DT order),
 * so the card registers. Empty = keep all.
 */
static char *keep_links = "FE_NORMAL_AP01,BE_NORMAL_AP01_CODEC,FE_CAPTURE_DSP,BE_CAPTURE_DSP_CODEC";
module_param(keep_links, charp, 0444);
MODULE_PARM_DESC(keep_links, "comma-separated dai-link names to keep (empty = all)");

static bool rg556_in_list(const char *list, const char *name)
{
	size_t len = strlen(name);
	const char *p = list;

	while (p && *p) {
		if (!strncmp(p, name, len) && (p[len] == ',' || !p[len]))
			return true;
		p = strchr(p, ',');
		if (p)
			p++;
	}
	return false;
}
''')
s = sub1(s, '''	of_property_read_string(np, "link-name", &name);
''', '''	of_property_read_string(np, "link-name", &name);

	if (keep_links && *keep_links && !(name && rg556_in_list(keep_links, name))) {
		dev_dbg(dev, "skipping dai-link %s (keep_links)\\n", name ? name : np->name);
		return true;
	}
''')
wr("card/sprd-asoc-card-utils.c", s)
s = rd(os.path.join(V, "vbc-rxpx-codec-sc27xx.c"))
s = sub1(s, '		.name = "vbc-rxpx-codec-sc27xx",', '		.name = "rg556-audio-card",')
s = sub1(s, """static int __init vbc_rxpx_codec_sc27xx_init(void)
{
	return platform_driver_register(&vbc_rxpx_codec_sc27xx_driver);
}

late_initcall_sync(vbc_rxpx_codec_sc27xx_init);""", """#include <linux/of_platform.h>
static int __init vbc_rxpx_codec_sc27xx_init(void)
{
	struct device_node *np = of_find_compatible_node(NULL, NULL, "unisoc,vbc-v4-codec-sc2730");
	struct platform_device *pdev = np ? of_find_device_by_node(np) : NULL;

	of_node_put(np);
	if (!pdev)
		return -ENODEV;
	if (pdev->dev.driver) {
		pr_err("rg556-audio-card: %s already bound to %s, not touching it\\n",
		       dev_name(&pdev->dev), pdev->dev.driver->name);
		put_device(&pdev->dev);
		return -EBUSY;
	}
	/* the built-in card driver failed (-16); only this one may bind now */
	device_set_driver_override(&pdev->dev, "rg556-audio-card");
	put_device(&pdev->dev);
	return platform_driver_register(&vbc_rxpx_codec_sc27xx_driver);
}
module_init(vbc_rxpx_codec_sc27xx_init);""")
wr("card/vbc-rxpx-codec-sc27xx.c", s)
