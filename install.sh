#!/bin/bash
# 安裝 Claw 控制中心：燈光、手把模式、M1/M2 背鍵、震動強度 + 充電上限（預設 80%）
set -euo pipefail
cd "$(dirname "$0")"
[[ $EUID -eq 0 ]] || exec sudo "$0" "$@"

# 充電上限工具
install -Dm755 claw-charge-limit /usr/local/bin/claw-charge-limit
install -Dm644 claw-charge-limit.service /etc/systemd/system/claw-charge-limit.service
install -Dm755 claw-charge-limit.sleep /usr/lib/systemd/system-sleep/claw-charge-limit
[[ -f /etc/claw-charge-limit.conf ]] || echo "LIMIT=80" > /etc/claw-charge-limit.conf
chmod 644 /etc/claw-charge-limit.conf
systemctl daemon-reload
systemctl enable claw-charge-limit.service

# 應用程式
install -Dm755 claw-control /usr/local/bin/claw-control
install -Dm644 local.claw.control.desktop /usr/share/applications/local.claw.control.desktop
install -Dm644 claw-control-apply.desktop /etc/xdg/autostart/claw-control-apply.desktop
install -Dm644 local.claw.control.policy /usr/share/polkit-1/actions/local.claw.control.policy
install -Dm755 claw-control.sleep /usr/lib/systemd/system-sleep/claw-control

# 手把權限（之後裝置重新連線時由 udev 自動套用）
install -Dm755 udev-perms /usr/local/lib/claw-control/udev-perms
install -Dm644 99-claw-control.rules /etc/udev/rules.d/99-claw-control.rules
udevadm control --reload
for led in /sys/class/leds/msi_claw:rgb:*; do
    [[ -e $led ]] && /usr/local/lib/claw-control/udev-perms "$led" enabled effect multi_intensity brightness speed
done
for dev in /sys/bus/hid/drivers/hid-msi/*:*; do
    [[ -e $dev ]] && /usr/local/lib/claw-control/udev-perms "$dev" gamepad_mode mkeys_function \
        button_m1 button_m2 rumble_intensity_left rumble_intensity_right
done

echo "安裝完成。可從應用程式選單開啟「Claw 控制中心」，或執行 claw-control。"
