/* SPDX-License-Identifier: GPL-2.0-only */
/* copies of built-in vendor code: never export (the built-in originals do) */
#include <linux/export.h>
#undef EXPORT_SYMBOL
#undef EXPORT_SYMBOL_GPL
#define EXPORT_SYMBOL(sym)
#define EXPORT_SYMBOL_GPL(sym)
