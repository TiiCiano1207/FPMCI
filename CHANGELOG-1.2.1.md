# FPMCI 1.2.1

## 游戏更新适配

- 适配 Steam Build 26581806，并保留 Build 25201480、26002268 的启动校验。
- 按新版主程序重新定位并签名校验原生镜头虚表、更新函数、视角缓存、机体位置读取，以及 HUD 弹量与补给写入点。
- 重新编译鼠标飞控和携带量原生模块；启动器会拒绝未知游戏 EXE，不通过替换文件绕过版本校验。

## 机体加强调整

- 使用上游 SP Weapon Customizer 2.9 替换旧版 2.6，恢复「特殊武器挂载」工作台开关。新版接管武器所有权、智能物理槽、机库模型和任务内武器生成流程，适配 Steam Build 26581806。
- 将 UE4SS 更新到 SPWC 2.9 要求的实验版 3.0.1-1181-g83330635；SPWC 的 `UseHighestCapacity` 固定为 `0`，避免和 FPMCI 的携带量模块重复改写弹量。
- 保留「增加携带量」开关：玩家热焰弹 ×2、特殊武器总弹量 ×1.5；保留比例引导和按弹种近炸设置。
- 精简携带量说明文字，不再显示「向上取整。零件加成先结算，」。

## 可靠性与日志

- 统一限制非活动会话日志、诊断记录和清理摘要的留存容量，避免长期运行后持续占用硬盘。
- 更新工作台操作链路、资源清单和安装说明，使 1.2.1 源码与当前工作台保持一致。

## 验证范围

- 已完成 SPWC 2.9 文件、原生导出、配置兼容性、工作台部署链路和界面回归检查；资源包校验与启动预检通过。
- 上述检查没有启动游戏；Build 26581806 的特殊武器购买/选择、双 SP 顺序、机库与飞行模型、任务内开火，以及 HUD、携带量和近炸效果仍以游戏内测试为准。

## English

- Added support and executable validation for Steam Build 26581806 while retaining Builds 25201480 and 26002268.
- Relocated and signature-guarded native camera, view-cache, aircraft-position, HUD-ammunition and rearm sites, then rebuilt the native mouse-control and capacity modules.
- Replaced the incompatible SP Weapon Customizer 2.6 integration with upstream 2.9 and restored the workbench toggle. Version 2.9 supplies the ownership, smart-slot, hangar-model and mission-weapon pipelines for Build 26581806.
- Updated UE4SS to experimental 3.0.1-1181-g83330635 as required by SPWC 2.9, with `UseHighestCapacity=0` to avoid overlapping FPMCI's capacity module.
- Kept the Player Flare ×2 / Special-Weapon Ammo ×1.5 option, proportional guidance and per-missile proximity-fuse controls.
- Bounded retained inactive-session logs and cleanup records to prevent unbounded disk usage.
- SPWC files, native exports, compatibility settings and workbench deployment were checked statically; UI regression, package validation and launch preflight passed. These checks do not launch the game; updated-game loadout/model/firing acceptance remains pending.
