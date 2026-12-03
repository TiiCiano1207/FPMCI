# FPMCI 1.2.1

## 游戏更新适配

- 适配 Steam Build 26581806，并保留 Build 25201480、26002268 的启动校验。
- 按新版主程序重新定位并签名校验原生镜头虚表、更新函数、视角缓存、机体位置读取，以及 HUD 弹量与补给写入点。
- 重新编译鼠标飞控和携带量原生模块；启动器会拒绝未知游戏 EXE，不通过替换文件绕过版本校验。

## 机体加强调整

- 后续修正：完全移除特殊武器挂载模块、工作台开关、部署链路和相关配置，避免继续改写原版武器选择与任务配装。
- 将 UE4SS 恢复为鼠标飞控桥接层明确支持的固定版本，并在包校验中锁定其 SHA-256；不兼容运行时将直接阻止发布。
- 保留「增加携带量」开关：玩家热焰弹 ×2、特殊武器总弹量 ×1.5；保留比例引导和按弹种近炸设置。
- 精简携带量说明文字，不再显示「向上取整。零件加成先结算，」。

## 可靠性与日志

- 统一限制非活动会话日志、诊断记录和清理摘要的留存容量，避免长期运行后持续占用硬盘。
- 更新工作台操作链路、资源清单和安装说明，使 1.2.1 源码与当前工作台保持一致。

## 验证范围

- 已确认特殊武器挂载不再出现在源码、工作台界面、可部署模块和游戏目录中；鼠标飞控所需 UE4SS 哈希与源码固定值一致。资源包校验与启动预检通过。
- 上述检查没有启动游戏；Build 26581806 的鼠标飞控、HUD、携带量和近炸效果仍以游戏内测试为准。

## English

- Added support and executable validation for Steam Build 26581806 while retaining Builds 25201480 and 26002268.
- Relocated and signature-guarded native camera, view-cache, aircraft-position, HUD-ammunition and rearm sites, then rebuilt the native mouse-control and capacity modules.
- Corrective update: removed the special-weapon loadout module, workbench toggle, deployment path and related configuration completely so it can no longer rewrite stock weapon selection or mission loadouts.
- Restored the UE4SS runtime explicitly supported by the mouse-flight bridge and pinned its SHA-256 in package validation; incompatible runtimes now block packaging.
- Kept the Player Flare ×2 / Special-Weapon Ammo ×1.5 option, proportional guidance and per-missile proximity-fuse controls.
- Bounded retained inactive-session logs and cleanup records to prevent unbounded disk usage.
- Confirmed that the removed loadout module is absent from source, workbench UI, deployable modules and the game directory. The bundled UE4SS hash matches the source-pinned mouse-flight runtime. Package validation and launch preflight passed; these checks do not launch the game.
