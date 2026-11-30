// SPDX-License-Identifier: GPL-2.0-only
/*
 * rg556-audio-pin: prepare a running RG556 kernel (vendor audio stack built in)
 * for the rg556 audio test modules, without touching the boot path.
 *
 *  1. take one permanent agdsp-access vote (AP access bit + doorbell 100 +
 *     wait for the PMU): AUDCP stays powered, so AGCP registers (DMA, clock
 *     gates) can be touched without an SError;
 *  2. release the mainline sprd-pcm-dma driver from the stock DT's
 *     sprd-pcm-audio node (it binds by name and kept the vendor PCM
 *     platform from registering), so rg556-audio-pcm can bind it.
 *
 *  3. keep AUDCP awake across system sleep (s2idle): the vendor VBC suspend
 *     calls disable_access_force(), which clears the AP access bit no matter
 *     how many votes are held; on resume the codec then writes its digital
 *     registers (AGCP) and the RG556 died in an SError (observed on RG556 s2idle).
 *     Based on: W202DS (Yeamika/w202ds-linux @82cb17b Devices/audio/README.md)
 *     has no audio suspend at all, DSP, AP access and power domains stay on
 *     (GENPD_FLAG_ALWAYS_ON). Here: suspend_late (after every .suspend, so after
 *     the VBC one) and resume_early (before every .resume) re-open the access
 *     with restore_access() (AP access bit + doorbell 100 + PMU poll).
 *
 * Not removable (the vote stays). Parameters: vote=0 skips step 1,
 * unbind=0 skips step 2, keep_awake=0 skips step 3.
 */
#include <linux/device.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/of_platform.h>
#include <linux/platform_device.h>

int agdsp_access_enable(void);
int restore_access(void);

static bool vote = true;
module_param(vote, bool, 0444);
static bool unbind = true;
module_param(unbind, bool, 0444);
static bool keep_awake = true;
module_param(keep_awake, bool, 0444);

static int rg556_pin_suspend_late(struct device *dev)
{
	int ret = restore_access();

	dev_info(dev, "suspend_late: AUDCP access re-opened for the sleep (%d)\n", ret);
	return 0;
}

static int rg556_pin_resume_early(struct device *dev)
{
	int ret = restore_access();

	dev_info(dev, "resume_early: AUDCP access re-opened before the VBC resume (%d)\n", ret);
	return 0;
}

static const struct dev_pm_ops rg556_pin_pm = {
	.suspend_late = rg556_pin_suspend_late,
	.resume_early = rg556_pin_resume_early,
};

static int rg556_pin_probe(struct platform_device *pdev)
{
	return 0;
}

static struct platform_driver rg556_pin_driver = {
	.probe = rg556_pin_probe,
	.driver = { .name = "rg556-audio-pin", .pm = &rg556_pin_pm },
};

static int __init rg556_audio_pin_init(void)
{
	struct device_node *np;
	struct platform_device *pdev;
	int ret;

	if (vote) {
		ret = agdsp_access_enable();
		if (ret) {
			pr_err("rg556-audio-pin: agdsp_access_enable failed: %d (nothing else done)\n", ret);
			return ret;
		}
		pr_info("rg556-audio-pin: AUDCP held awake, AP access on\n");
	}

	if (unbind) {
		np = of_find_compatible_node(NULL, NULL, "unisoc,qogirn6pro-pcm-platform");
		pdev = np ? of_find_device_by_node(np) : NULL;
		of_node_put(np);
		if (!pdev) {
			pr_warn("rg556-audio-pin: no sprd-pcm-audio platform device\n");
		} else {
			if (pdev->dev.driver) {
				pr_info("rg556-audio-pin: releasing %s from driver %s\n",
					dev_name(&pdev->dev), pdev->dev.driver->name);
				device_release_driver(&pdev->dev);
			} else {
				pr_info("rg556-audio-pin: %s has no driver bound\n", dev_name(&pdev->dev));
			}
			/* only rg556-audio-pcm may bind it from now on */
			ret = device_set_driver_override(&pdev->dev, "rg556-audio-pcm");
			if (ret)
				pr_warn("rg556-audio-pin: driver_override failed: %d\n", ret);
			put_device(&pdev->dev);
		}
	}
	if (vote && keep_awake) {
		ret = platform_driver_register(&rg556_pin_driver);
		if (!ret && IS_ERR(platform_device_register_simple("rg556-audio-pin", -1, NULL, 0)))
			pr_warn("rg556-audio-pin: no sleep hook device\n");
		else if (!ret)
			pr_info("rg556-audio-pin: AUDCP kept awake across system sleep\n");
	}
	return 0;
}
module_init(rg556_audio_pin_init);

MODULE_DESCRIPTION("RG556 audio test: hold AUDCP awake, free the vendor PCM node");
MODULE_LICENSE("GPL");
