#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 rgslide-linux contributors (template rgslide-mainline-usb)
# Copyright (c) 2026 Robby Czesany (RG556 AW32257 & fail-closed verification)
# See LICENSES/LICENSE-rgslide-linux (MIT) in this repository.
#
# RG556 USB-C role switcher (device <-> host) with verified AW32257 5 V OTG boost.
# Boot default is always "device" so USB gadget networking/SSH is never lost.
#
# Based on: crisazas/rgslide-linux mainline/systemd/rgslide-mainline-usb @ 87855b3 (MIT)
# Link: https://github.com/crisazas/rgslide-linux/blob/87855b3/mainline/systemd/rgslide-mainline-usb
# Adapted for RG556's dedicated aw32257.c driver (otg_boost sysfs attribute: 0/1/error).
#
# Usage:
#   rg556-usb-mode.sh [get|status|device|host|host-no-boost|boot]
set -eu

SYSFS="${RG556_SYSFS_ROOT:-/sys}"

ROLE_FILE=""
for f in "$SYSFS"/class/usb_role/*/role; do
    if [ -e "$f" ]; then
        ROLE_FILE="$f"
        break
    fi
done

BOOST_FILE=""
for f in "$SYSFS"/bus/i2c/drivers/aw32257/*/otg_boost "$SYSFS"/bus/i2c/devices/*-006a/otg_boost; do
    if [ -e "$f" ]; then
        BOOST_FILE="$f"
        break
    fi
done

cur_role() {
    if [ -n "$ROLE_FILE" ] && [ -r "$ROLE_FILE" ]; then
        tr -d ' \n\r' < "$ROLE_FILE"
        printf '\n'
    else
        printf 'unknown\n'
    fi
}

cur_boost() {
    if [ -n "$BOOST_FILE" ] && [ -r "$BOOST_FILE" ]; then
        tr -d ' \n\r' < "$BOOST_FILE"
        printf '\n'
    else
        printf 'n/a\n'
    fi
}

xhci_state() {
    for d in "$SYSFS"/bus/platform/devices/xhci-hcd.*.auto/driver "$SYSFS"/class/usb_host/usb_host*; do
        if [ -e "$d" ]; then
            printf 'present\n'
            return 0
        fi
    done
    printf 'absent\n'
}

udc_state() {
    for d in "$SYSFS"/class/udc/*; do
        if [ -e "$d" ]; then
            printf 'present\n'
            return 0
        fi
    done
    printf 'absent\n'
}

write_checked() {
    target="$1"
    value="$2"
    label="$3"
    if ! printf '%s\n' "$value" > "$target"; then
        echo "rg556-usb-mode: failed to write '$value' to $label ($target)" >&2
        return 1
    fi
    return 0
}

return_to_device() {
    rc=0
    boost_confirmed_off=0
    if [ -n "$BOOST_FILE" ]; then
        if ! write_checked "$BOOST_FILE" "0" "otg_boost"; then
            rc=1
        fi
        b="$(cur_boost)"
        if [ "$b" = "0" ]; then
            boost_confirmed_off=1
        else
            echo "rg556-usb-mode: ERROR: otg_boost not confirmed off (got '$b'); refusing device role switch while boost may be active" >&2
            rc=1
        fi
    else
        echo "rg556-usb-mode: WARNING: no aw32257 otg_boost sysfs attribute found" >&2
        rc=1
    fi

    if [ "$boost_confirmed_off" -ne 1 ]; then
        return "$rc"
    fi

    if [ -n "$ROLE_FILE" ]; then
        if ! write_checked "$ROLE_FILE" "device" "usb_role"; then
            rc=1
        fi
        r="$(cur_role)"
        if [ "$r" != "device" ]; then
            echo "rg556-usb-mode: ERROR: USB role not confirmed 'device' (got '$r')" >&2
            rc=1
        fi
    else
        echo "rg556-usb-mode: ERROR: no usb_role sysfs attribute found" >&2
        rc=1
    fi
    return "$rc"
}

cmd="${1:-get}"
case "$cmd" in
    get)
        cur_role
        ;;
    status)
        r="$(cur_role)"
        b="$(cur_boost)"
        printf 'role=%s otg_boost=%s xhci=%s udc=%s role_file=%s boost_file=%s\n' \
            "$r" "$b" "$(xhci_state)" "$(udc_state)" "${ROLE_FILE:-none}" "${BOOST_FILE:-none}"
        if [ "$b" = "error" ]; then
            echo "rg556-usb-mode: WARNING: AW32257 OTG boost state is UNCONFIRMED (error)" >&2
            exit 1
        fi
        ;;
    host|host-no-boost)
        [ -n "$ROLE_FILE" ] || { echo "rg556-usb-mode: no $SYSFS/class/usb_role/*/role found" >&2; exit 1; }
        [ -n "$BOOST_FILE" ] || { echo "rg556-usb-mode: no aw32257 otg_boost attribute found" >&2; exit 1; }

        b="$(cur_boost)"
        if [ "$b" = "error" ]; then
            echo "rg556-usb-mode: refusing host switch while otg_boost is in error state" >&2
            exit 1
        fi

        if [ "$cmd" = "host" ] && [ -r "$SYSFS/class/power_supply/aw32257/online" ]; then
            vbus_online="$(tr -d ' \n\r' < "$SYSFS/class/power_supply/aw32257/online")"
            if [ "$vbus_online" = "1" ]; then
                echo "rg556-usb-mode: external VBUS present (aw32257 online=1); refusing 'host' with boost (use host-no-boost for powered hubs)" >&2
                exit 1
            fi
        fi

        if ! write_checked "$ROLE_FILE" "host" "usb_role"; then
            echo "rg556-usb-mode: host role switch failed, attempting safe return to device" >&2
            return_to_device || true
            exit 1
        fi
        r="$(cur_role)"
        if [ "$r" != "host" ]; then
            echo "rg556-usb-mode: ERROR: role readback '$r' != 'host', rolling back" >&2
            return_to_device || true
            exit 1
        fi

        if [ "$cmd" = "host" ]; then
            if ! write_checked "$BOOST_FILE" "1" "otg_boost"; then
                echo "rg556-usb-mode: 5 V OTG boost refused or failed (external VBUS or I2C error), rolling back to device" >&2
                if ! return_to_device; then
                    echo "rg556-usb-mode: CRITICAL: rollback to device/boost=0 ALSO failed!" >&2
                fi
                exit 1
            fi
            b="$(cur_boost)"
            if [ "$b" != "1" ]; then
                echo "rg556-usb-mode: ERROR: otg_boost readback '$b' != '1', rolling back to device" >&2
                if ! return_to_device; then
                    echo "rg556-usb-mode: CRITICAL: rollback to device/boost=0 ALSO failed!" >&2
                fi
                exit 1
            fi
        else
            # host-no-boost: explicitly verify 5 V boost stays off (for externally powered hubs/bench setups)
            if ! write_checked "$BOOST_FILE" "0" "otg_boost"; then
                echo "rg556-usb-mode: ERROR: cannot confirm otg_boost=0 in host-no-boost mode, rolling back" >&2
                return_to_device || true
                exit 1
            fi
            b="$(cur_boost)"
            if [ "$b" != "0" ]; then
                echo "rg556-usb-mode: ERROR: otg_boost readback '$b' != '0', rolling back" >&2
                return_to_device || true
                exit 1
            fi
        fi
        printf 'role=%s otg_boost=%s xhci=%s\n' "$(cur_role)" "$(cur_boost)" "$(xhci_state)"
        ;;
    device|boot)
        if ! return_to_device; then
            exit 1
        fi
        if [ "$cmd" = "device" ]; then
            printf 'role=%s otg_boost=%s udc=%s\n' "$(cur_role)" "$(cur_boost)" "$(udc_state)"
        fi
        ;;
    *)
        echo "Usage: $0 [get|status|device|host|host-no-boost|boot]" >&2
        exit 2
        ;;
esac
