#!/bin/bash
# 移除 Claw 控制中心。加上 --keep-charge-limit 可保留充電上限工具與服務。
set -euo pipefail
[[ $EUID -eq 0 ]] || exec sudo "$0" "$@"
rm -f /usr/local/bin/claw-control /usr/share/applications/local.claw.control.desktop \
      /etc/xdg/autostart/claw-control-apply.desktop /usr/share/polkit-1/actions/local.claw.control.policy \
      /usr/lib/systemd/system-sleep/claw-control /etc/udev/rules.d/99-claw-control.rules
rm -rf /usr/local/lib/claw-control
udevadm control --reload
if [[ ${1:-} != --keep-charge-limit ]]; then
    /usr/local/bin/claw-charge-limit off || true
    systemctl disable claw-charge-limit.service || true
    rm -f /usr/local/bin/claw-charge-limit /etc/systemd/system/claw-charge-limit.service \
          /usr/lib/systemd/system-sleep/claw-charge-limit /etc/claw-charge-limit.conf
    rm -rf /var/lib/claw-charge-limit
    systemctl daemon-reload
fi
echo "已移除。個人設定保留在 ~/.config/claw-control/。"
