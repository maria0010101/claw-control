# Claw 控制中心 (Claw Control)

給 MSI Claw 掌機用的 GTK4 / libadwaita 設定程式，在 MSI Claw 7 AI+ A2VM（CachyOS + KDE Plasma）上開發。

A GTK4 / libadwaita settings app for MSI Claw handhelds on Linux: joystick RGB lighting,
gamepad mode, M1/M2 back-button mapping, rumble intensity, and a battery charge limit
(e.g. 80 %) for firmware the kernel does not support yet.

## 功能

| 分頁 | 設定 | 生效方式 |
|---|---|---|
| 燈光 | 開關、效果（單色、呼吸、幻彩循環、彩虹、冰火）、顏色、亮度、速度 | 調整後立即生效 |
| 手把 | 手把模式（XInput／DInput／桌面模式） | 選擇後立即切換，手把會短暫重新連線 |
| 手把 | M1／M2 背鍵功能（巨集／組合鍵／停用），每個背鍵最多 5 個按鍵同時送出 | 按「套用」 |
| 手把 | 左右震動強度 0–100，可左右同步 | 調整後立即生效 |
| 電池 | 充電上限 50–100%（預設 80%） | 按「套用」並輸入管理員密碼 |

- 手把設定會儲存在 `~/.config/claw-control/settings.json`，**登入時與睡眠喚醒後自動重新套用**。
- 只會寫入與手把目前狀態不同的值，因為驅動每次寫入都會存進手把的 ROM。
- 充電上限在開機與睡眠喚醒後由 systemd 自動重新套用。

## 與 InputPlumber 並用

CachyOS 等掌機系統預設執行的 [InputPlumber](https://github.com/ShadowBlip/InputPlumber)
會用 udev 規則在手把每次連線時：

- 把 M1／M2 固定為 `KEY_RIGHTBRACE`／`KEY_LEFTBRACE`、背鍵功能固定為巨集，並以此辨識背鍵；
- 把桌面模式自動切回 XInput／DInput。

因此偵測到 InputPlumber 執行中時，本程式會將背鍵設定改為唯讀（請改在 InputPlumber 或 Steam
的手把設定中調整背鍵），並且不提供桌面模式；喚醒後自動套用也會略過這些項目，避免互相覆蓋。
沒有使用 InputPlumber 的系統則可完整使用這些功能。

## 需求

- 核心內建 `hid-msi` 驅動（Linux 7.3 以上，或 CachyOS 核心）。
  檢查：`ls /sys/class/leds/ | grep joystick_rings`
- Python 3、PyGObject、GTK 4、libadwaita 1.5 以上、polkit。
- 使用者需在 `wheel` 群組（udev 規則以此群組開放手把設定的寫入權限）。

## 安裝與移除

    ./install.sh                        # 安裝（需要 sudo）
    ./uninstall.sh                      # 全部移除，充電上限恢復為不限制
    ./uninstall.sh --keep-charge-limit  # 只移除應用程式，保留充電上限

安裝後從應用程式選單開啟「Claw 控制中心」，或執行 `claw-control`。

指令列：

    claw-control --apply                # 套用已儲存的手把設定
    claw-charge-limit status            # 查看電量與充電上限（加 sudo 可讀取 EC 實際值）
    sudo claw-charge-limit set 80
    sudo claw-charge-limit off          # 還原為出廠值（不限制）

## 充電上限的運作方式

部分 Claw 的 EC 韌體（例如 `1T42EMS1.109`）不被核心的 `msi_ec` 支援，
因此系統沒有 `charge_control_end_threshold`，KDE 的充電上限設定也無法使用。

`claw-charge-limit` 透過 `ec_sys` 寫入 EC 暫存器 `0xD7`，格式為 `0x80 | 百分比`，
與上游 msi-wmi-platform 的 charge_threshold 修補相同。安全措施：

- 只在 DMI 為 Micro-Star／Claw 的機器上執行。
- 寫入前先確認暫存器現值符合 `0x80 | 百分比` 格式（`0x80` 為出廠的「未設定」），否則停止。
- 寫入後讀回驗證；第一次寫入前保存原始值，`off` 時還原。
- 核心若原生提供 `charge_control_end_threshold`，會自動改用標準介面。

> ⚠️ 直接寫入 EC 有風險，請自行承擔。已在 MSI Claw 7 AI+ A2VM（EC 韌體 `1T42EMS1.109`）驗證可停在 80%。
> 其他型號請先用 `sudo claw-charge-limit status` 確認讀到的值合理。

## 檔案

| 檔案 | 安裝位置 | 用途 |
|---|---|---|
| `claw-control` | `/usr/local/bin/` | 應用程式 |
| `claw-control.sleep` | `/usr/lib/systemd/system-sleep/claw-control` | 喚醒後重新套用手把設定 |
| `claw-control-apply.desktop` | `/etc/xdg/autostart/` | 登入時套用手把設定 |
| `local.claw.control.desktop` | `/usr/share/applications/` | 應用程式選單捷徑 |
| `99-claw-control.rules`、`udev-perms` | `/etc/udev/rules.d/`、`/usr/local/lib/claw-control/` | 讓 wheel 群組可寫入手把設定（驅動在連線後約 1 秒才建立屬性，所以在背景等待後再設定） |
| `local.claw.control.policy` | `/usr/share/polkit-1/actions/` | 設定充電上限時的密碼驗證 |
| `claw-charge-limit` | `/usr/local/bin/` | 充電上限工具 |
| `claw-charge-limit.service`、`claw-charge-limit.sleep` | `/etc/systemd/system/`、`/usr/lib/systemd/system-sleep/` | 開機與喚醒後套用充電上限 |

## 授權

[MIT](LICENSE)
