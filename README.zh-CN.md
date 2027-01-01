<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/app-icon-dark.png">
    <img src="MagpieRemote/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" alt="Magpie Remote" width="112" height="112">
  </picture>
</p>

<h1 align="center">Magpie Remote</h1>

<p align="center">
  <a href="README.md">English</a> · <strong>简体中文</strong>
</p>

<p align="center">
  <strong>专为 <a href="https://github.com/yetone/magpie">yetone/magpie</a> 打造的原生 Apple 控制中心</strong><br>
  1:1 对齐官方 Web 控制台 · iOS 26 / 27 Liquid Glass · 纯 SwiftUI 实现 · 零第三方依赖
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Swift-6.4-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6.4" />
  <img src="https://img.shields.io/badge/iOS-26.0%2B-000000?style=flat-square&logo=apple&logoColor=white" alt="iOS 26.0+" />
  <img src="https://img.shields.io/badge/iPadOS-26.0%2B-157EFB?style=flat-square&logo=apple&logoColor=white" alt="iPadOS 26.0+" />
  <img src="https://img.shields.io/badge/Dependencies-0-success?style=flat-square" alt="Zero Dependencies" />
  <img src="https://img.shields.io/badge/License-MIT-blue?style=flat-square" alt="MIT License" />
  <img src="https://img.shields.io/github/actions/workflow/status/zxfccmm4/magpie-remote/release.yml?branch=main&style=flat-square&label=Build%20IPA" alt="Build Status" />
</p>

## ✨ 为什么选择 Magpie Remote

[magpie](https://github.com/yetone/magpie) 是强大而优雅的开源 AI Agent 网关与路由中间件。Magpie Remote 把它的日常操作完整搬到 iPhone 与 iPad：实时决策流、智能体默认模型、平台配额签到、会话转写，都能随时在掌上完成。

- **原生优先** — 100% SwiftUI 驱动，没有 WebView 壳；启动即用，交互带原生触感反馈（Haptics）。
- **现代设计** — 遵循 Apple HIG 与 iOS 26 / 27 Liquid Glass 分层材质，自动适配系统深浅色与动态色彩。
- **流畅跟手** — `@Observable` 单向数据流配合分层渲染，120Hz ProMotion 下长列表滚动依然稳定。
- **安全纯净** — 零第三方依赖；Web Key 与密码保存在系统 Keychain，网络访问仅用原生 `URLSession`。

## v0.7.5 更新速览

同步上游 [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.8045` → `v0.1.8185`**（自 `v0.1.8044`，共 141 个正式 Release / 303 个提交）：

- **动态路由与模型黑名单（`dynamic` / `exclude`）**：新增 `dynamic` 路由策略、`GroupDTO.exclude`、`GroupDynamicConfigDTO`、`GroupDynamicLanesDTO`（组详情页展示 Frontier / Workhorse / Fast 三档实时领跑模型）、`GroupsResponseDTO.suggestedClassifier`、`GatewayRouteDTO.dynamic` 与 `GET /api/gateway/session-trace`。
- **滚动时间窗口限额（`windowRequests` / `windowMinutes`）**：`ProviderDTO`、`ProviderSaveRequest` 与供应商详情页新增最长 7 天的滚动窗口请求上限配置，`GatewayWeighedDTO` 同步支持 `windowFull`、`windowMinutes` 与 `windowFree`。
- **资料库技能仓库搜索、MCP 工具固定与指令吸收**：接入 `GET /api/library/market/skill-repos`（`LibrarySkillRepoDTO`）、`LibraryServerDTO.shownTools` / `POST /api/library/servers/tools-shown` 与 `takeInstructions`（`POST /api/library/instructions/save`）。
- **插件、云端同步与预热兼容**：`PluginEntryDTO` 新增 `searches`，插件卸载支持可选 `all` 清空配置，云端同步新增 `forgetDavSyncPicks`（`POST /api/davsync/forget-picks`），`SettingsDTO.codexWarmup` / `claudeWarmup` 兼容布尔值与字符串反序列化。

## v0.7.4 更新速览

同步上游 [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.7941` → `v0.1.8044`**（自 `v0.1.7940`，包含 100 个正式 Release `v0.1.7941`–`v0.1.8041` 及 3 个 Tag `v0.1.8042`–`v0.1.8044`，共 155 个提交）：

- **网关密钥自定义图标（`icon-key`）**：`GatewayKeyDTO` 新增 `icon` 字段，密钥列表支持在名称前展示自定义图标，并在 `GatewayViewModel` 接入 `POST /api/caller-keys/icon-key`。
- **云端同步 Artifacts 大小上限（`artifactMB`）**：`DavSyncStatusDTO` 新增 `artifactMB` 字段，云端同步设置新增 `32 MB` / `128 MB` / `512 MB` / `1 GB` 选择器（`POST /api/davsync/page-size`）。
- **预热静默时段字段（`codexWarmQuiet` / `claudeWarmQuiet`）**：`SettingsDTO` 新增 Codex 与 Claude Code 的窗口重置预热静默时段字段。
- **Langfuse Cloud 日本区域**：OTLP 设置页新增 `EU`、`US`、`Japan`（`https://jp.cloud.langfuse.com/api/public/otel`）区域快捷填充按钮。
- **用量与账本分页响应精简**：`/api/usage` 概览请求附带 `sessions=0`，`/api/usage/requests` 翻页请求附带 `chart=0`，降低响应体积。

## v0.7.3 更新速览

同步上游 [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.7900` → `v0.1.7940`**（自 `v0.1.7899`，共 39 个正式 Release / 113 个提交）：

- **Codex 压缩触发点模型（`codexAsyncAt`）**：新增 `CodexAsyncPointsDTO` 与 `SettingsDTO.codexAsyncAt`，兼容后台/常规压缩触发点、推荐百分比与配置覆盖来源字段。
- **仅切换模式换号顺序（`switchNext`）**：`ProviderDTO` 新增 `switchNext` 并接入 `POST /api/provider/switchnext`，Codex / Claude 仅切换模式下支持在「列表顺序」与「最先重置」之间切换。
- **插件漏洞安全版本提示（`safeFrom`）**：`PluginEntryDTO` 新增 `safeFrom`，插件详情页在存在漏洞且已暂停转发请求时显示升级提醒横幅。
- **可选内置插件元数据（`optional` / `about`）**：`BuiltinPluginDTO` 补齐 `optional` 与 `about` 字段，兼容 Skydive 等按需安装的可选内置插件。

## v0.7.2 更新速览

同步上游 [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.7771` → `v0.1.7899`**（基于已包含 `v0.1.7754`–`v0.1.7770` 的 `v0.7.1`）：

- **路由组 `ruleOnly`**：支持解码 `GroupDTO.ruleOnly`（仅由规则命中的成员模型），并在成员重排与编辑保存（`GroupSaveRequest`）时无损保留。
- **结构化占用拒绝解析（`used`）**：`MagpieAPIClient` 同时兼容新版 `used` 与旧版 `why` 错误信封，`UnremovedProviderDTO` 新增 `used`，`GroupInUsePlaceDTO` 支持拼接 `in` 设置路径面包屑（如 `Settings › Models › ...`）。
- **Codex 小模型替代与独立关闭视频生成**：新增 `SettingsDTO.codexSmallModel` 及 `POST /api/settings/codex-small` 设置项选择器，并覆盖 `videoGen = "off"` 解码校验。
- **云端同步用量保留时长**：新增 `DavSyncStatusDTO.usageDays` 及 `POST /api/davsync/usage-days` 选择器（90 天 / 1 年 / 全部）。
- **Agent、配额、`MAGPIE_ADDR` 与插件风险**：补充 `AgentDTO.menuLive` 与 `FieldDTO.wire`（适配 Pi Roam）、`QuotaItemDTO.sharedBalance` / `maybeShared` / `creditsPool`、`SettingsDTO.addrEnv`，以及 `PluginListingDTO` 的 Xingchi（星驰）封号风险识别。

## v0.7.0 更新速览

同步上游 [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.7217` → `v0.1.7753`**（随后的 `v0.7.1` 已包含 `v0.1.7754`–`v0.1.7770`）：

- **修复 iPhone 底部搜索栏与 Tab 栏重叠（#9）**：重构 `MagpieCompactShellController`，将各页面容器直接托管在 `UITabBarController` 内并在固定/更多槽位间复用 `UIHostingController` 实例，修复 Library、Sessions 等根页面的 `.searchable` 搜索栏与浮动 Liquid Glass `UITabBar` 重叠问题。
- **路由组共享管理与占用保护**：支持复制管理令牌、自动接收更新开关与「用本机覆盖」（`over`）；删除被设置占用的路由组时解析结构化 `GroupInUse` 占用位置；`GroupSaveRequest` 自动省略空 `weights` / `weightTenths`；导入预览补齐 `serves`/`of`、`models`、`unnamed` 与 `was → to` 变更摘要。
- **Library 安全警告确认、原生插件扫描与局域网作品**：市场安装技能或 Claude 插件遇到新安全警告时弹出二次确认（携带 `seen` 重试）；安全扫描新增原生已安装插件（`GET /api/library/check/found-plugins`）；Bili 设置支持移除失效摘要模型；Artifacts 新增局域网分享开关与可复制地址。
- **会话标签、账本筛选分页与额度设置**：会话管理支持新建与切换跨电脑同步标签并停止查询无效 `effort` 分段；用量账本支持按电脑（`remotes`）与标签筛选及任意页跳转；设置新增 Claude 额度读取时机、额度卡片列数、每日签到失败通知与「使用积分」显隐选项。
- **提供商、Gateway、路由与云同步**：提供商「Agent 列表展示」升级为三态（全部模型 / 隐藏已在组内的 / 仅通过路由组）；Gateway 密钥新增用量分享权限（`USAGE`）；路由候选展示并发已满、预计释放与 `Persistent` 标记；云同步新增脱敏会话标题与 Artifacts 同步开关及 `pluginsStay` 提示。
- **基线合并（`v0.1.7217` → `v0.1.7577`）**：包含 `servedCheck` `Int`/`Bool` 兼容、`DavSyncStatusDTO.notice` 对象解码、`POST /api/backup/look` 备份插件确认流、三态休眠策略、`onlyAgents`、`Keep pace`、xAI `unrest`、按 Key 推理档/Skydive 配额、跨 Agent「全部」会话视图、自定义同步 `User-Agent` 与插件封号风险标记。

## v0.6.0 更新速览

同步上游 [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.6760` → `v0.1.7217`**：

- **小数权重兼容与提供商控制**：将 `accountWeights` / `weight` 升级为 `Double`（支持 `0.1` 精度，避免解码失败），新增 `streamOnly`（仅流式）、`replayReasoning`（回放推理过程）、`balanceEvery`（余额刷新间隔）与 OpenAI `decisions` 端点配置。
- **脱敏总开关与按 Agent 覆盖**：新增全局脱敏总开关（`maskingOff`）、新建路由组默认脱敏（`redactNewGroups`）、`codexDaybreak` 策略、NFS/SMB 网络文件系统风险提示（`netfs`）、按 Agent 覆盖脱敏（`POST /api/settings/agent-redact`）与 `/api/masking/seen` 白名单筛选。
- **插件恶意包阻断与闲置保留**：醒目展示上游 GHSA 恶意软件阻断公告与链接（`plugin.Malware`），闲置插件横幅支持一键「保留」（`batch-keep`）不再提醒。
- **Artifacts Phase 12 与共享 ACL**：支持图标、文件夹、置顶/归档、数据库与资源占用展示/清空、复制副本、新建/导入作品、自建共享站点配置及共享权限 ACL、邀请链接与审批管理。
- **远程路由、库扫描与新图标**：补充 Remote magpie `remote-route` / `remote-plan` 接口、Gateway 取消勾选模型标记、Library 外部技能/MCP 安全扫描与指令预览，以及 `delta`、`magnitude`、`packyapi`、`strata` 4 枚矢量图标。

## v0.5.0 更新速览

同步上游 [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.6236` → `v0.1.6760`**：

- **隐私与安全**：图片文字脱敏开关、本地 PP-OCR 阅读器管理（`/api/image-reader`）、无法读取时拦截、插件与技能安全检查总开关、隐私插件分组规则状态，以及词表/白名单导出至服务器。
- **用量与花费上限**：新增年度回顾（`/api/usage/recap`）、API Key 与提供商花费上限卡片（`/api/usage/spendcaps`）、概览「包含本地 Agent 会话」开关（`via=all`）、账本 Fast/Ultrafast 闪电标与上游状态码/推理档/类型明细。
- **提供商与实际模型检测**：新增订阅账号近 7 天实际应答统计与主动探测（`/api/served/stats`、`/api/served/check`），支持超出并发不排队、图片长边上限、限流休眠上限、禁用原地重试、全局/单源重试规则与流式保活等待。
- **智能体、会话与网关**：新增「其他电脑上的 Agent」上报设备与 CLI 实时更新状态（`/api/agents/remote`、`/api/agents/cli/running`）、官网与简介展示；会话管理支持分页加载与仅搜用户输入；网关密钥支持隐藏用量行并展示 `LIBRARY` 与 `NO QUEUE` 标记。
- **诊断、图标与多语言**：新增服务端内存占用与 Go 堆分布诊断（`/api/ram`），补齐 `deeptutor-color` 与 `nextai-translator` 矢量图标，补全德语（`de`）客户端本地化并在服务端语言选择中加入韩语（`ko`）与德语（`de`）。

## 💎 核心功能

| 模块 | 功能亮点 | 原生实现 |
| :--- | :--- | :--- |
| **🤖 Agents** | 集中管理 Claude Code、Codex、Gemini 与远程 Agent；CLI 实时更新状态；Profiles 快照；模型开关与拖拽排序。 | 原生 `NavigationSplitView` 与可定制卡片，切换即时生效。 |
| **🏢 Providers** | 覆盖 70+ 预设厂商；多账号轮询池与权重；实际应答模型探测；不排队、图片长边与重试规则；Vertex AI 与订阅登录。 | 异步测速状态胶囊与应答核验面板。 |
| **🔀 Groups** | 策略组一览与在线编排；亲和性匹配、正则预览与纠错建议、多级回退、规则分类器与模板导入导出。 | 拖拽排序与原生策略微胶囊标识。 |
| **📊 Usage** | 实时 Token 账本、年度回顾（Recap）、花费上限卡片、Fast/Ultrafast 闪电标；一键签到；Tuned for you 上下文建议。 | Apple Charts 矢量趋势图与触觉反馈。 |
| **💬 Sessions** | 历史长文转写；Markdown 原生高亮；跨智能体继承（Carry）；分页管理、仅搜用户输入、回收站与恢复。 | 虚拟化长列表，支持一键保存至服务器。 |
| **⚡ Routing** | 历史路由链路回溯；2 秒长轮询的实时路由决策流。 | 流光脉冲活动卡片，展示请求在多提供商间的命中与流转。 |
| **🔑 Gateway** | 网关调用凭据管理；滑动窗口配额；支持隐藏用量行及 `LIBRARY` / `NO QUEUE` 权限标记。 | 原生限额进度条与动态重置倒计时。 |
| **🛡️ Masking** | 敏感实体与图片 OCR 脱敏；交互预览沙盒与拦截审计；词表/白名单导出。 | 实时语法对比与白名单标记。 |
| **📚 Library** | 技能库与 MCP 管理；重连刷新与 30 天未用检测；安全扫描与副本差异；市场与内置记忆库。 | 卡片化市场一览，支持一键装配与自动发现。 |
| **🧩 Plugins** | 社区插件中心（含隐私模型插件）、安全扫描、封号风险与闲置提示、NPM 镜像与参数配置。 | 原生表单与多源检索。 |
| **⚙️ Settings** | 外观自适应、六语服务端语言、隧道/本机密钥、重试规则、内存占用诊断、备份与 OTLP 遥测。 | 系统级分组样式，与 iOS 设置体验一致。 |

## 🚀 快速开始

### 1. 启动 magpie 服务端

确保服务器已部署并启动 [magpie](https://github.com/yetone/magpie)：

```bash
# 设置固定的 Web Key 并启动 Web 服务（支持局域网或公网访问）
export MAGPIE_WEB_KEY="your-custom-web-key"
magpie web --addr 0.0.0.0:3426 --lan --no-open
```

### 2. 安装 Magpie Remote

- **GitHub Releases（推荐）** — 发布新版本后，GitHub Actions 会构建 `MagpieRemote.ipa`。前往 [最新 Release](../../releases/latest) 下载，用 **TrollStore**、**AltStore** 或 **SideStore** 自签安装。
- **AltStore / SideStore 源** — 添加源 `https://github.com/zxfccmm4/magpie-remote/releases/latest/download/altstore-source.json`，即可在应用内收到更新提醒并一键更新。
- **本地编译** — 按下方「从源码构建」使用 Xcode 直接部署到真机或模拟器。

### 3. 连接你的实例

1. 打开 Magpie Remote。
2. 点击「添加连接」，填入名称、服务地址（如 `http://192.168.1.100:3426` 或远程域名）与 `MAGPIE_WEB_KEY`。
3. 点击「连接」，客户端会完成安全握手并同步服务器状态。

## 🛠️ 从源码构建

工程由 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 声明式管理，`project.yml` 是唯一配置源；新增或删除文件后需重新生成工程。

| 环境 | 要求 |
| :--- | :--- |
| macOS | Sequoia 15.6+（Xcode 26.0–26.3）或 Tahoe 26.2+（Xcode 26.4+） |
| Xcode | 26.0+（iOS 26 SDK；CI 使用 26.6 验证，27.x 亦可） |
| XcodeGen | `brew install xcodegen` |

```bash
# 1. 生成 Xcode 工程
xcodegen generate

# 2. 模拟器编译检查
xcodebuild -project MagpieRemote.xcodeproj \
  -scheme MagpieRemote \
  -destination 'generic/platform=iOS Simulator' \
  build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=""

# 3. 运行单元测试
xcodebuild -project MagpieRemote.xcodeproj \
  -scheme MagpieRemote \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' \
  test \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=""
```

## 📦 自动构建与发布

CI/CD 配置位于 [`.github/workflows/release.yml`](.github/workflows/release.yml)：

- **触发** — 每次推送 `main`、推送 `v*` 标签、发布 Release，或手动运行 workflow。
- **版本** — 推送 `main` 时基于最新 `v*` 标签自动递增补丁号；标签推送或手动运行可指定精确版本。
- **构建** — 在 `macos-26` 运行器上使用 Xcode 26 完成未签名 Archive，导出 `MagpieRemote.ipa` 并生成 SHA256 校验和。
- **发布** — 每次成功运行都会创建或更新 GitHub Release，附上按提交生成的更新说明、`MagpieRemote.ipa`、SHA256 校验和与 `altstore-source.json`（AltStore / SideStore 源，保留最近 10 个版本）。

## 🤝 参与开发

想定制主题、增加网关分析图表或接入更多 Agent 协议？请阅读 [二次开发指南](DEVELOPMENT.md) 与 [AI Agent 协作指南](AGENTS.md)。

## 📄 开源许可证

本项目基于 [MIT License](https://opensource.org/license/mit) 发布，欢迎个人与商业用户自由使用、二次开发与分发。

致敬并感谢 [yetone/magpie](https://github.com/yetone/magpie) 团队创造的出色 AI 网关基座。
