当前版本 FPMCI 1.2.4。详见 [1.2.4 更新说明](CHANGELOG-1.2.4.md)。

# FPMCI

**First-Person Mouse Control Integration · 第一人称鼠标操控整合**

ACE COMBAT 8 的鼠标飞控、驾驶舱平滑镜头与外置设置启动器。A mouse-flight-control, cockpit camera and settings integration for ACE COMBAT 8.

## 下载与安装 / Download & install

从 [Releases](https://github.com/TiiCiano1207/FPMCI/releases/latest) 下载 **FPMCI-1.2.4.zip** 和对应 SHA256 校验文件。GitHub 的 Source code 压缩包仅包含源码。

1. 将完整包解压到游戏目录外的新文件夹；保留 EXE 旁的全部资源。
2. 运行 **AC8Workbench.exe**（界面显示 FPMCI），选择游戏与 Steam 位置及安装方案。
3. 保存设置，按界面提示配置 Steam 启动选项，然后点击“开始游戏”。

Download the full release ZIP, extract it outside the game directory, run **AC8Workbench.exe**, select game/Steam paths and an installation mode, then save and follow the launch instructions. The EXE uses the accompanying external resources.

升级请先结束旧会话，再将完整包解压到新文件夹，重新设置路径和 Steam 启动选项。不要覆盖活动会话。新包不包含个人安装路径；导弹引导初始数值为 MOD 预设，近炸增强默认关闭。

## 功能 / Features

- 鼠标飞控、PEACE / WAR 模式与驾驶舱鼠标控制 / Mouse flight control and cockpit support.
- C 自由观察、控制圆圈平滑镜头跟随、FOV 与准星设置 / Free look, smooth camera following, FOV and reticle settings.
- DLSS 帧生成开关（默认关闭，需游戏与显卡支持）/ DLSS Frame Generation toggle (off by default; support required).
- 13 项比例引导与 11 类弹种独立近炸设置 / 13-value guidance editor and eleven per-type proximity-fuse controls.
- 外置配置，保存后下次启动生效 / External configuration applied on next launch.

## 1.2.4 更新 / Changes

支持 Steam Build 27524536。更新镜头及头瞄版本识别，复用已核对的增强 HUD、携带量及敌方 AI 接口。保留 Lua 比例引导与独立近炸设置。

Added support for Steam Build 27524536. Updated camera and HMD detection. Guidance and proximity settings remain independent. Live mission testing is pending.

## 1.2.3 更新 / Changes

Build 27079173 适配。比例引导改用 Lua，保留近炸独立设置。更新 HMD、增强 HUD 通知和王牌飞行员接口。游戏内实测待完成。

Lua guidance now uses the existing settings alongside per-type proximity options. Updated HMD selection, HUD notifications and Ace Pilots for Build 27079173. Live mission testing is pending.

## 1.2.2 更新 / Changes

适配 Steam Build 27079173，保留前三个版本的启动校验。游戏内表现待实测。

Updated camera and capacity checks for Build 27079173. Live gameplay testing is pending.

## 1.2.1 更新 / Changes

- **适配游戏 Build 26581806。** 更新原生镜头、HUD 弹量和补给相关定位，并保留 Build 25201480、26002268 的启动校验。
- **恢复鼠标飞控并移除特殊武器挂载。** 完全移除不稳定的特殊武器挂载集成，恢复鼠标飞控桥接层要求的固定 UE4SS 运行时；保留玩家热焰弹 ×2、特殊武器总弹量 ×1.5 的「增加携带量」开关，以及比例引导和近炸设置。
- **限制日志留存。** 非活动会话日志、诊断记录和清理摘要使用统一容量限制，避免持续占用硬盘。
- **验证范围。** 原生编译与回归、工作台配置和界面回归、包校验及启动预检已通过；没有启动游戏，更新后实机验收仍待进行。

- **Game Build 26581806 is supported.** Native camera, HUD-ammunition and rearm locations were updated while startup validation for Builds 25201480 and 26002268 remains available.
- **Mouse flight restored; special-weapon loadouts removed.** The unstable special-weapon integration was removed completely and the UE4SS runtime required by the mouse-flight bridge was restored. The player flare ×2 / special-weapon ammo ×1.5 toggle, proportional guidance and proximity-fuse controls remain.
- **Retained logs are bounded.** Inactive-session logs, diagnostics and cleanup summaries share capacity limits to prevent unbounded disk usage.
- **Validation scope:** native compilation/regressions, workbench configuration/UI regressions, package validation and launch preflight passed. The game was not launched; updated-game acceptance remains pending.

完整说明见 [FPMCI 1.2.1 更新日志 / Full release notes](CHANGELOG-1.2.1.md)。

## 1.2.0 更新 / Changes

本版汇总公开版 1.1.7 以来的更新。

- **敌方 AI 增强整合进工作台。** 合并两个 Ace Pilots 版本，在左侧「敌方AI增强」专页启停和配置。游戏内快捷键已关闭，设置在下次启动游戏时生效。
- **敌机行为可按预设或逐项调整。** 提供「关闭」「全员 5 级」「强化 2」「强化 3」「强化 4」「极限」六个预设，也可单独修改机动权重、攻击与防御行为和作用范围。鼠标悬停在选项上可查看中文说明。
- **可设定热焰弹次数。** 开启「允许使用热焰弹」后，可输入每架飞机的累计上限。默认 9 次，输入 0 表示不限。上限只计入由 MOD 主动触发的释放。
- **增强 HUD 支持第三人称机炮瞄具。** 在「常用设置」下开启增强 HUD，并通过「第三人称 HUD」子开关控制机外仪表和 EEGS。选中的空中目标进入默认 1800 米范围时，EEGS 以弧圈和弹道线替换原机炮瞄准圈。
- **附加 MOD 可导入并调整顺序。** 在「模组管理」中导入 ZIP 或文件夹、启停或移到备份。拖动列表行或使用「上移」「下移」后，已启用的 MOD 会在下次启动时按列表从上到下加载。
- **保存设置后停留在原位置。** 点击「保存设置」后保留当前页面的滚动位置。「安装说明」放在「开始游戏」旁边，方便边配置边查阅。
- **飞行记录可按需开启。** 「常用设置」中的「保存飞行记录」默认关闭。开启后，下次启动会保存 FE 和 Shadow 的 CSV 飞行数据。

This release includes the changes since public version 1.1.7.

- **Enemy AI enhancement is built into the workbench.** The two Ace Pilots versions are merged into a dedicated sidebar page. Enable and configure the module before launching. Its in-game hotkeys are disabled, and settings take effect on the next launch.
- **Presets and individual AI controls are available.** Choose Off, All Rank 5, Boost 2, Boost 3, Boost 4, or Max. Adjust maneuver weights, combat behavior and scope individually. Hover over a setting for its Chinese description.
- **A per-aircraft flare limit is configurable.** Enabling flares reveals the limit for releases triggered by the mod. The default is 9 per aircraft. Enter 0 for unlimited releases.
- **The enhanced HUD adds a third-person gun sight.** Enable Enhanced HUD in Common Settings and use the Third-Person HUD toggle for chase-view instruments and EEGS. When the selected airborne target enters the default 1,800 m range, EEGS replaces the stock gun reticle with an arc and ballistic guide lines.
- **Additional mods can be imported and reordered.** Import a ZIP or folder, toggle mods, or move them to backup. Drag rows or use Move Up and Move Down. Enabled mods load from top to bottom on the next launch.
- **Saving settings keeps your scroll position.** Save Settings leaves the page at the same position. The installation guide is available next to Start Game.
- **Flight recording is optional.** Save Flight Records is off by default. Enable it to save FE and Shadow flight data as CSV files on the next launch.

安装、加载顺序与配置细节见 [1.2.0 完整更新说明 / Full 1.2.0 release notes](CHANGELOG-1.2.0.md)。

## 1.1.7 更新 / Changes

本版包含公开版 1.1.2 之后的累计更新：

- **更新比例制导模块**：接入 AC8PropNav 2.3.9，保留已有的比例引导设置。
- **新增按弹种设置的近炸增强**：“导弹强化”页面中，11 类导弹可分别开启近炸，并单独调整触发距离、爆炸半径和范围伤害。近炸增强默认关闭，SASM 原版自带的空爆保留。
- **简化安装选项**：移除“完整导弹强化”预设，保留“飞控 + 导弹模块”和“仅鼠标飞控”两种方案。
- **加入原版伤害参考**：在各弹种的“范围伤害”后显示原版直接命中伤害，方便调整时对照；页面顶部保留 SASM 原版空爆参考。
- **调整自由观察的灵敏度**：自由观察与鼠标操控圈使用相同的视野角度（FOV）换算，改善正常视野和缩放时两者手感不一致的问题。
- **保留注视目标时的鼠标操控**：手动注视目标时，相机继续跟踪目标，鼠标操控圈仍可用于控制飞机；暂停和剧情强制镜头仍会暂停鼠标飞控。
- **改善自由观察退出时的镜头衔接**：修复驾驶舱镜头回正首帧停顿，并平滑处理缩放恢复及外部相机位置的切换。
- **处理游戏退出后暂时无法再次启动的问题**：如果后台还在恢复文件或整理记录，启动器会最多等待 60 秒，完成后自动继续；超时会提示稍候重试。

This release includes the cumulative changes since public version 1.1.2:

- **Updated missile guidance:** integrate AC8PropNav 2.3.9 while preserving existing guidance settings.
- **Per-missile proximity fuses:** enable the enhancement separately for eleven missile types and adjust each type's trigger distance, blast radius and area damage. Defaults remain off, preserving stock SASM airburst.
- **Simpler installation choices:** retire the full-enhancement preset; choose flight control with missile modules, or flight control only.
- **Stock damage references:** show each missile's base direct-hit damage beside the area-damage setting, with stock SASM airburst values at the top of the page.
- **Consistent mouse sensitivity:** use the same FOV conversion for free look and the flight ring to improve their feel at normal and zoomed views.
- **Mouse flight during target focus:** let the game camera track the target while the mouse ring continues controlling the aircraft. Pauses and forced cinematic views still suspend mouse flight.
- **Smoother free-look return:** remove the cockpit return's initial held frame and smooth optical-zoom recovery and external camera-position transitions.
- **Wait for cleanup before restarting:** if the previous session is still restoring files or maintaining records, wait up to 60 seconds and continue automatically; show a specific retry message on timeout.

安装方式、各项参数及验证范围见 [完整更新说明 / Full release notes](RELEASE-v1.1.7.md)。

## 1.1.2 更新 / Changes

移除诊断与分析栏目；正常及异常备份同时限制数量和容量，日志共用不超过 16 MiB／MOD 本体大小的留存预算。活动会话受到保护，结束后纳入整理。日志生成逻辑不变。

Remove Diagnostics & Analysis. Bound normal/exceptional backups and share a retained-log budget no larger than 16 MiB or the MOD payload. Active sessions are protected until completion. See [1.1.2 notes](CHANGELOG-1.1.2.md).

## 1.1.1 更新 / Changes

修复重复启动的旧会话拦截，独立退出监控并保留日志；正常备份保留最近 3 组，去除重复运行目录与录像副本，相同备份内容共享空间，异常记录保留。

Fix stale-session restart handling; detach and log the session monitor; retain 3 completed backup pairs, share identical backup contents and avoid full runtime/replay copies. Exceptional records are preserved. See [1.1.1 notes](CHANGELOG-1.1.1.md).

## 1.1.0 更新 / Changes

全新浅色航空简报界面、FPMCI 名称与数值框显示修复；加入帧生成开关、导弹引导编辑以及 Build 26002268 镜头适配，保留 Build 25201480 支持。

New aviation briefing UI and the FPMCI name; fixed clipped numeric fields; added frame generation and guidance controls plus Build 26002268 camera compatibility, retaining Build 25201480 support.

已完成离线签名、原生镜头/设置测试和界面检查；更新后游戏内实测验收仍待完成。Offline and UI checks passed; updated-game acceptance testing is pending. See [release notes](CHANGELOG-1.1.0.md).

## 源码与许可 / Source & license

`source/SettingsTool` contains the WPF launcher; `source/MouseAim` contains native flight/camera code; `source/CockpitFOV` and `source/SourceInit` contain Lua modules. Binaries and runtime resources are distributed through Releases.

基于 [FletcherMiya/AC8-Mouse-Aim](https://github.com/FletcherMiya/AC8-Mouse-Aim)，感谢原作者和上游贡献者。项目代码沿用 [MIT](LICENSE)，第三方材料见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。This is an unofficial community project for offline single-player use.
