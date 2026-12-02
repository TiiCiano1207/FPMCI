# FPMCI 1.2.1

## 游戏更新适配

- 适配 Steam Build 26581806，并保留 Build 25201480、26002268 的启动校验。
- 按新版主程序重新定位并签名校验原生镜头虚表、更新函数、视角缓存、机体位置读取，以及 HUD 弹量与补给写入点。
- 重新编译鼠标飞控和携带量原生模块；启动器会拒绝未知游戏 EXE，不通过替换文件绕过版本校验。

## 机体加强调整

- 移除新版游戏中已经失效的特殊武器挂载整合、工作台开关、启动注入和 SP Weapon Customizer 发行文件。
- 保留「增加携带量」开关：玩家热焰弹 ×2、特殊武器总弹量 ×1.5；保留比例引导和按弹种近炸设置。
- 精简携带量说明文字，不再显示「向上取整。零件加成先结算，」。

## 可靠性与日志

- 统一限制非活动会话日志、诊断记录和清理摘要的留存容量，避免长期运行后持续占用硬盘。
- 更新工作台操作链路、资源清单和安装说明，使 1.2.1 源码与当前工作台保持一致。

## 验证范围

- 已通过原生编译与回归、工作台配置回归、界面回归、资源包校验和启动预检。
- 上述检查没有启动游戏；Build 26581806 的实际飞行、HUD 显示、携带量和近炸效果仍以游戏内测试为准。

## English

- Added support and executable validation for Steam Build 26581806 while retaining Builds 25201480 and 26002268.
- Relocated and signature-guarded native camera, view-cache, aircraft-position, HUD-ammunition and rearm sites, then rebuilt the native mouse-control and capacity modules.
- Removed the integrated special-weapon loadout feature and SP Weapon Customizer files that became incompatible with the updated game.
- Kept the Player Flare ×2 / Special-Weapon Ammo ×1.5 option, proportional guidance and per-missile proximity-fuse controls.
- Bounded retained inactive-session logs and cleanup records to prevent unbounded disk usage.
- Native compilation/regressions, workbench configuration/UI regressions, package validation and launch preflight passed. These checks did not launch the game; updated-game flight acceptance remains pending.
