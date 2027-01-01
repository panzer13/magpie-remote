import SwiftUI

/// What's New 特性适用平台。
enum WhatsNewPlatform: String, Codable, Hashable, Sendable, CaseIterable {
    case all
    case mobile
    case desktop

    /// 当前运行环境对应的目标平台。
    static var current: WhatsNewPlatform {
        #if os(macOS)
        .desktop
        #else
        .mobile
        #endif
    }

    /// 判断当前条目是否应在指定平台上展示。
    func matches(_ target: WhatsNewPlatform) -> Bool {
        self == .all || self == target
    }
}

/// What's New 特性图标的语义强调色。
enum WhatsNewAccentColor: String, Codable, Hashable, Sendable {
    case indigo
    case green
    case blue
    case teal
    case orange
    case purple
    case pink

    var color: Color {
        switch self {
        case .indigo:
            MagpieTheme.accent
        case .green:
            MagpieTheme.green
        case .blue:
            Color(uiColor: .systemBlue)
        case .teal:
            MagpieTheme.cyan
        case .orange:
            MagpieTheme.amber
        case .purple:
            MagpieTheme.purple
        case .pink:
            MagpieTheme.pink
        }
    }
}

/// 单条版本更新亮点。
struct WhatsNewFeature: Identifiable, Hashable, Sendable {
    let id: String
    let symbolName: String
    let accentColor: WhatsNewAccentColor
    let title: String
    let summary: String
    let platform: WhatsNewPlatform

    init(
        id: String,
        symbolName: String,
        accentColor: WhatsNewAccentColor,
        title: String,
        summary: String,
        platform: WhatsNewPlatform = .all
    ) {
        self.id = id
        self.symbolName = symbolName
        self.accentColor = accentColor
        self.title = title
        self.summary = summary
        self.platform = platform
    }
}

/// 单个版本的更新亮点集合与完整日志链接。
struct WhatsNewRelease: Identifiable, Hashable, Sendable {
    let id: String
    let version: String
    let displayVersion: String
    let releaseNotesURL: URL
    let features: [WhatsNewFeature]

    init(
        id: String? = nil,
        version: String,
        displayVersion: String? = nil,
        releaseNotesURL: URL,
        features: [WhatsNewFeature]
    ) {
        self.id = id ?? version
        self.version = version
        self.displayVersion = displayVersion ?? version
        self.releaseNotesURL = releaseNotesURL
        self.features = features
    }

    /// 按目标平台筛选可展示的特性列表。
    func filtered(for platform: WhatsNewPlatform) -> [WhatsNewFeature] {
        features.filter { $0.platform.matches(platform) }
    }
}

/// 按版本维护的更新日志数据源，支持平台筛选与未知版本自动兜底。
enum WhatsNewCatalog {
    static let fallbackReleaseNotesURL = URL(string: "https://github.com/zxfccmm4/magpie-remote/releases")!

    /// 规范化版本号（去除首尾空白及可选的 `v` 前缀）。
    static func normalizeVersion(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("v") || trimmed.hasPrefix("V") {
            return String(trimmed.dropFirst())
        }
        return trimmed
    }

    /// 按从新到旧排列的版本更新目录。
    static func allReleases() -> [WhatsNewRelease] {
        [
            WhatsNewRelease(
                version: "0.7.5",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.7.5")!,
                features: [
                    WhatsNewFeature(
                        id: "0.7.5-dynamic-routing",
                        symbolName: "sparkles",
                        accentColor: .purple,
                        title: String(localized: "动态路由与模型黑名单"),
                        summary: String(localized: "同步上游 yetone/magpie v0.1.8045–v0.1.8185（141 个正式 Release，共 303 个提交）：支持 dynamic 路由模式、exclude 模型黑名单、dynamicLanes 三档实时领跑视图，以及会话级 model trace（GET /api/gateway/session-trace）。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.5-window-rate-limit",
                        symbolName: "timer",
                        accentColor: .teal,
                        title: String(localized: "滚动窗口请求限额"),
                        summary: String(localized: "Provider 详情与保存接口新增 windowRequests / windowMinutes 滚动时间窗口限流（最长 7 天），路由候选明细同步兼容 windowFull、windowMinutes 与 windowFree。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.5-library-skills-mcp",
                        symbolName: "books.vertical.fill",
                        accentColor: .blue,
                        title: String(localized: "技能仓库搜索与 MCP 工具固定"),
                        summary: String(localized: "资料库接入 GitHub 技能仓库搜索（GET /api/library/market/skill-repos）、MCP 工具固定直曝（shownTools / POST /api/library/servers/tools-shown）以及共享指令吸收（take）。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.5-plugins-sync-warmup",
                        symbolName: "slider.horizontal.3",
                        accentColor: .indigo,
                        title: String(localized: "插件卸载、云端清理与预热兼容"),
                        summary: String(localized: "插件列表兼容 searches 纯搜索插件标识，卸载支持可选清空配置（all: true）；云端同步新增 forget-picks；SettingsDTO 预热开关兼容布尔值与字符串。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.7.4",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.7.4")!,
                features: [
                    WhatsNewFeature(
                        id: "0.7.4-gateway-key-icon",
                        symbolName: "key.viewfinder",
                        accentColor: .indigo,
                        title: String(localized: "网关密钥自定义图标"),
                        summary: String(localized: "同步上游 yetone/magpie v0.1.7941–v0.1.8044（100 个正式 Release + 3 个最新 Tag，共 155 个提交）：GatewayKeyDTO 新增 icon 字段，密钥列表展示自定义图标并接入 POST /api/caller-keys/icon-key。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.4-davsync-page-size",
                        symbolName: "externaldrive.badge.plus",
                        accentColor: .blue,
                        title: String(localized: "云端同步 Artifacts 大文件上限"),
                        summary: String(localized: "DavSyncStatusDTO 新增 artifactMB 字段，云端同步设置接入 POST /api/davsync/page-size，支持选择 32 MB、128 MB、512 MB 或 1 GB 单个页面同步上限。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.4-warmup-quiet-langfuse-jp",
                        symbolName: "moon.zzz.fill",
                        accentColor: .purple,
                        title: String(localized: "预热静默时段与 Langfuse 日本区域"),
                        summary: String(localized: "SettingsDTO 新增 codexWarmQuiet 与 claudeWarmQuiet 静默时段字段；OTLP 设置新增 Langfuse Cloud EU / US / Japan 区域快捷填充。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.4-usage-payload-light",
                        symbolName: "bolt.horizontal.fill",
                        accentColor: .teal,
                        title: String(localized: "用量概览与账本分页传输精简"),
                        summary: String(localized: "用量概览请求附带 sessions=0，请求账本翻页加载附带 chart=0，显著减小响应体体积并加快弱网加载。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.7.3",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.7.3")!,
                features: [
                    WhatsNewFeature(
                        id: "0.7.3-codex-async-points",
                        symbolName: "gauge.with.dots.needle.33percent",
                        accentColor: .indigo,
                        title: String(localized: "Codex 压缩触发点模型同步"),
                        summary: String(localized: "同步上游 yetone/magpie v0.1.7900–v0.1.7940：新增 CodexAsyncPointsDTO 与 SettingsDTO.codexAsyncAt 字段，完整兼容后台与常规压缩触发点及推荐比例信息。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.3-provider-switch-next",
                        symbolName: "clock.arrow.trianglehead.counterclockwise.rotate.90",
                        accentColor: .purple,
                        title: String(localized: "仅切换模式下优先选择最先重置账号"),
                        summary: String(localized: "ProviderDTO 新增 switchNext 并接入 POST /api/provider/switchnext，Codex / Claude 仅切换登录时可在“列表顺序”与“最先重置”之间切换。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.3-plugin-safe-from",
                        symbolName: "exclamationmark.shield.fill",
                        accentColor: .orange,
                        title: String(localized: "插件漏洞安全版本提示"),
                        summary: String(localized: "PluginEntryDTO 新增 safeFrom 字段，详情页对已暂停转发请求的存在漏洞版本显示更新提示横幅，引导升级至安全版本。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.3-builtin-optional-about",
                        symbolName: "puzzlepiece.extension.fill",
                        accentColor: .teal,
                        title: String(localized: "可选内置插件元数据兼容"),
                        summary: String(localized: "BuiltinPluginDTO 新增 optional 与 about 字段，兼容 Skydive 等按需安装的可选内置插件响应结构。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.7.2",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.7.2")!,
                features: [
                    WhatsNewFeature(
                        id: "0.7.2-groups-ruleonly-used",
                        symbolName: "square.stack.3d.up.badge.a.fill",
                        accentColor: .indigo,
                        title: String(localized: "路由组 ruleOnly 保留与占用拒绝路径"),
                        summary: String(localized: "同步上游 yetone/magpie v0.1.7771–v0.1.7899：支持解码 GroupDTO.ruleOnly 并在成员重排与保存时无损保留；删除占用拒绝同时兼容新版 used 与旧版 why，补齐 UnremovedProviderDTO.used 与设置路径面包屑。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.2-codex-small-video-off",
                        symbolName: "slider.horizontal.3",
                        accentColor: .teal,
                        title: String(localized: "Codex 小模型替代与独立关闭视频生成"),
                        summary: String(localized: "设置页新增 Codex 小模型替代选择器（POST /api/settings/codex-small），兼容独立关闭视频生成（videoGen = \"off\"）与环境变量监听地址字段（addrEnv）。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.2-davsync-usage-days",
                        symbolName: "icloud.and.arrow.up.fill",
                        accentColor: .blue,
                        title: String(localized: "云端同步用量保留时长"),
                        summary: String(localized: "云端同步设置新增用量保留时长选择器（POST /api/davsync/usage-days），支持按 90 天、1 年或全部管理本机在云端保留的用量记录。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.2-agents-quotas-xingchi-risk",
                        symbolName: "shield.lefthalf.filled",
                        accentColor: .orange,
                        title: String(localized: "Pi Roam 字段、共享配额与插件风险识别"),
                        summary: String(localized: "适配 AgentDTO.menuLive 与 FieldDTO.wire；QuotaItemDTO 新增 sharedBalance、maybeShared 与 creditsPool 字段；插件列表新增 Xingchi（星驰）已知包及包名包含 xingchi 的封号风险提示。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.7.0",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.7.0")!,
                features: [
                    WhatsNewFeature(
                        id: "0.7.0-compact-tabbar-search-fix",
                        symbolName: "rectangle.bottomthird.inset.filled",
                        accentColor: .blue,
                        title: String(localized: "修复 iPhone 底部搜索栏与 Tab 栏重叠"),
                        summary: String(localized: "重构紧凑模式导航壳层，将各页面直接托管在 UITabBarController 内并保留页面实例，解决 Library、Sessions 等根页面搜索栏与浮动 Liquid Glass Tab 栏重叠问题（#9）。"),
                        platform: .mobile
                    ),
                    WhatsNewFeature(
                        id: "0.7.0-groups-sharing-weights",
                        symbolName: "square.stack.3d.up.badge.a.fill",
                        accentColor: .indigo,
                        title: String(localized: "路由组共享管理、占用保护与权重精简"),
                        summary: String(localized: "支持分享管理令牌、自动接收更新与「用本机覆盖」、删除前占用位置解析（GroupInUse）、空 weights / weightTenths 自动省略及导入变更预览；合并 0.1.7577 备份插件确认流与三态休眠策略。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.0-library-safety-lan-artifacts",
                        symbolName: "shield.checkered",
                        accentColor: .green,
                        title: String(localized: "安装安全警告确认、原生插件扫描与局域网作品"),
                        summary: String(localized: "市场安装技能或 Claude 插件遇到新安全警告时弹出二次确认（seen 重试）；安全扫描新增原生已安装插件（found-plugins）；Bili 设置支持清理失效摘要模型；Artifacts 支持局域网分享开关与地址复制。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.0-sessions-usage-ledger",
                        symbolName: "tag.fill",
                        accentColor: .teal,
                        title: String(localized: "会话标签、账本筛选分页与额度设置升级"),
                        summary: String(localized: "会话管理支持新建与切换跨电脑同步标签并停止请求无效 effort 分段；用量账本支持按电脑（remotes）与标签筛选及任意页跳转；设置新增 Claude 额度读取时机、额度卡片列数、签到失败通知与「使用积分」显隐选项。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.7.0-providers-gateway-routing-sync",
                        symbolName: "point.3.connected.trianglepath.dotted",
                        accentColor: .purple,
                        title: String(localized: "提供商三态展示、Gateway 用量键与并发状态"),
                        summary: String(localized: "提供商支持「全部模型 / 隐藏已在组内的 / 仅通过路由组」三态展示；Gateway 密钥新增用量分享权限（USAGE）；路由候选展示并发已满与预计释放及 Persistent 标记；云同步新增脱敏会话标题与 Artifacts 同步开关。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.6.0",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.6.0")!,
                features: [
                    WhatsNewFeature(
                        id: "0.6.0-fractional-weights-providers",
                        symbolName: "slider.horizontal.3",
                        accentColor: .teal,
                        title: String(localized: "小数权重兼容与提供商进阶控制"),
                        summary: String(localized: "全面升级 accountWeights / weight 为 Double（支持 0.1 精度），并新增仅流式（streamOnly）、回放推理过程、余额刷新间隔与 OpenAI Decisions 端点配置。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.6.0-privacy-masking-agent-override",
                        symbolName: "shield.lefthalf.filled",
                        accentColor: .green,
                        title: String(localized: "脱敏总开关、按 Agent 覆盖与高频排行"),
                        summary: String(localized: "新增全局脱敏总开关、新建路由组默认脱敏、Codex Daybreak 策略与 NFS/SMB 网络文件系统提示；Agent 详情支持独立脱敏策略；脱敏审计接入 /api/masking/seen 白名单筛选。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.6.0-plugins-malware-keep",
                        symbolName: "xmark.shield.fill",
                        accentColor: .orange,
                        title: String(localized: "恶意插件告警阻断与闲置保留"),
                        summary: String(localized: "插件详情醒目展示 GHSA 恶意软件阻断公告与链接；30 天未用闲置横幅新增「保留」操作（batch-keep），不再重复提醒。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.6.0-artifacts-phase12-acl",
                        symbolName: "person.badge.key.fill",
                        accentColor: .indigo,
                        title: String(localized: "Artifacts 作品管理升级与共享 ACL"),
                        summary: String(localized: "支持作品图标、文件夹、置顶与归档，展示数据库与资源文件占用并支持清空与复制副本；新增新建/导入作品、自建共享站点配置及共享权限、邀请链接与审批管理。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.6.0-library-gateway-routing-icons",
                        symbolName: "point.3.connected.trianglepath.dotted",
                        accentColor: .purple,
                        title: String(localized: "远程路由溯源、库安全扫描与新图标"),
                        summary: String(localized: "兼容 Remote magpie 远端路由与规划接口、Gateway 取消勾选模型标记、Library 外部技能/MCP 安全扫描与指令预览；新增 delta、magnitude、packyapi 与 strata 图标。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.5.0",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.5.0")!,
                features: [
                    WhatsNewFeature(
                        id: "0.5.0-privacy-ocr-security",
                        symbolName: "shield.checkered",
                        accentColor: .green,
                        title: String(localized: "隐私与安全升级、本地 OCR 与插件扫描"),
                        summary: String(localized: "同步上游「隐私与安全」分区：支持图片文字脱敏、PP-OCR 本地阅读器管理、无法读取时拦截、插件与技能安全检查开关，以及脱敏词表/白名单导出。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.5.0-usage-recap-spendcaps",
                        symbolName: "calendar.badge.clock",
                        accentColor: .indigo,
                        title: String(localized: "年度回顾、花费上限卡片与 Fast 闪电标"),
                        summary: String(localized: "新增年度用量回顾（Recap）与 API Key/提供商花费上限进度卡；概览支持切换包含本地 Agent 会话（via=all），请求账本展示 Fast/Ultrafast 加速标记与上游状态码明细。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.5.0-providers-served-retry",
                        symbolName: "checkmark.seal.fill",
                        accentColor: .teal,
                        title: String(localized: "账号实际应答检测与精细重试控制"),
                        summary: String(localized: "支持订阅账号实际返回模型统计与主动探测（served/check），新增超出并发不排队、图片长边上限、限流休眠上限、禁用原地重试、重试状态码与流式保活等待配置。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.5.0-agents-sessions-gateway",
                        symbolName: "desktopcomputer",
                        accentColor: .orange,
                        title: String(localized: "远程 Agent 视图、会话分页与网关开关"),
                        summary: String(localized: "新增「其他电脑上的 Agent」上报设备与 CLI 实时更新状态；会话管理支持分页加载与仅搜用户输入；网关密钥支持隐藏用量行并展示 LIBRARY 与 NO QUEUE 标记。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.5.0-i18n-ram-icons",
                        symbolName: "globe",
                        accentColor: .purple,
                        title: String(localized: "六语本地化、内存诊断与新品牌图标"),
                        summary: String(localized: "新增德语（Deutsch）全量界面本地化，服务端语言选择支持韩语与德语；关于页新增服务端内存占用明细（/api/ram），并补齐 deeptutor-color 与 nextai-translator 矢量图标。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.4.0",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.4.0")!,
                features: [
                    WhatsNewFeature(
                        id: "0.4.0-providers-smart-controls",
                        symbolName: "wand.and.stars",
                        accentColor: .indigo,
                        title: String(localized: "供应商正则分组、定时停用与多密钥测试"),
                        summary: String(localized: "支持按正则表达式自动归类供应商并保留手动移出，新增定时停用自动恢复、添加前预测试模型与多密钥逐一排查。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.4.0-providers-quota-balance",
                        symbolName: "gauge.with.dots.needle.67percent",
                        accentColor: .green,
                        title: String(localized: "小数配额上限、Claude 独立账号与手动余额"),
                        summary: String(localized: "账号与窗口上限支持 0.1%–99.9% 精细控制；支持 Claude 账号与本机隔离、密钥手动余额自动扣减、余额查询覆盖与 DeepSeek 原生网页抓取。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.4.0-agents-groups-pricing",
                        symbolName: "square.stack.3d.up.fill",
                        accentColor: .teal,
                        title: String(localized: "多目录 Claude Code、路由组对外 ID 与参考价计价"),
                        summary: String(localized: "支持一键创建独立 ~/.claude-* 实例与字段说明提示，路由组可自定义对外展示 ID（Listed as），模型定价支持按已知模型参考价计费。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.4.0-settings-backup-context",
                        symbolName: "externaldrive.badge.checkmark",
                        accentColor: .orange,
                        title: String(localized: "长对话三态窗口与单机订阅登录迁移"),
                        summary: String(localized: "全局及按 Agent 支持按阈值压缩、默认窗口与完整窗口三态切换；备份导出可选迁出单机订阅令牌并在导入导出时清晰提示。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.4.0-library-usage-parity",
                        symbolName: "folder.badge.gearshape",
                        accentColor: .purple,
                        title: String(localized: "项目级技能管理、Hook 分发纳管与用量预警"),
                        summary: String(localized: "技能市场支持直接安装到指定项目并按项目配置，纳管 Hook 时可同步分发至其他兼容 Agent；用量页新增纯钱包额度显示、低缓存命中标红与调用方重命名。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.3.0",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.3.0")!,
                features: [
                    WhatsNewFeature(
                        id: "0.3.0-masking-redesign",
                        symbolName: "shield.lefthalf.filled",
                        accentColor: .pink,
                        title: String(localized: "焕新脱敏总览与五步链路追踪"),
                        summary: String(localized: "复刻官方「没让厂商看到的」流向筛选图与 7/30 天柱状图，新增按请求/按值双模式、Facet 筛选与五步脱敏详情。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.3.0-plugins-redesign",
                        symbolName: "puzzlepiece.extension.fill",
                        accentColor: .indigo,
                        title: String(localized: "全新插件商店与运行环境管理"),
                        summary: String(localized: "收束为商店、已安装与内置三段式体验，引入本周精选榜单、分类排序、插件详情卡与变更日志，支持内置模块与插件页面管理。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.3.0-upstream-parity",
                        symbolName: "arrow.triangle.2.circlepath",
                        accentColor: .teal,
                        title: String(localized: "完整同步上游 magpie 最新能力"),
                        summary: String(localized: "同步路由组 AI 草稿与故障预演、智能体 CLI 检查与断开预览、备份与跨机同步、技能安全扫描、记忆夜间整理与网关 MCP 过滤。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.3.0-about-redesign",
                        symbolName: "info.circle.fill",
                        accentColor: .blue,
                        title: String(localized: "重构关于页与一键连接诊断"),
                        summary: String(localized: "采用原生分组与核心能力矩阵，实时展示客户端与服务端版本，支持一键复制诊断信息用于反馈问题。"),
                        platform: .mobile
                    ),
                    WhatsNewFeature(
                        id: "0.3.0-icons-i18n",
                        symbolName: "globe",
                        accentColor: .green,
                        title: String(localized: "五语本地化与暗色品牌图标升级"),
                        summary: String(localized: "完整覆盖简中、繁中、英文、日文与韩文，补齐上游品牌矢量图标并优化暗色模式下的单色图标显示。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.2.9",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.2.9")!,
                features: [
                    WhatsNewFeature(
                        id: "0.2.9-env",
                        symbolName: "key.horizontal.fill",
                        accentColor: .indigo,
                        title: String(localized: "全链路环境变量管理"),
                        summary: String(localized: "支持共享环境变量、Agent 级变量开关、.env 批量导入以及 MCP / Provider 密文键值编辑。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.2.9-library-automation",
                        symbolName: "sparkles.rectangle.stack.fill",
                        accentColor: .purple,
                        title: String(localized: "规则、斜杠命令、子代理与 Hooks"),
                        summary: String(localized: "Library 新增共享规则、斜杠命令导入、自定义子代理与生命周期 Hooks 全套编排。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.2.9-mcp-rtk",
                        symbolName: "server.rack",
                        accentColor: .teal,
                        title: String(localized: "MCP 诊断与省 Token 增强"),
                        summary: String(localized: "支持 MCP 服务启停、实时工具探测、${VAR} 变量引用以及 RTK / billion-context 一键安装升级。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.2.9-telemetry-sessions",
                        symbolName: "shield.lefthalf.filled",
                        accentColor: .green,
                        title: String(localized: "Agent 遥测控制与子代理会话汇总"),
                        summary: String(localized: "支持按 Agent 或全局关闭遥测，并完整呈现包含子代理在内的会话 Token 与费用总额。"),
                        platform: .all
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.2.7",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.2.7")!,
                features: [
                    WhatsNewFeature(
                        id: "0.2.7-upstream-sync",
                        symbolName: "arrow.triangle.2.circlepath",
                        accentColor: .indigo,
                        title: String(localized: "与上游 magpie 完整同步"),
                        summary: String(localized: "同步最新模型目录、路由组策略、Agent 调优、WebDAV 同步与告警通道配置，远程管理更完整。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.2.7-mtls",
                        symbolName: "lock.shield.fill",
                        accentColor: .green,
                        title: String(localized: "mTLS 客户端证书认证"),
                        summary: String(localized: "支持为服务器连接导入客户端证书与私钥，在自建反代与企业内网环境下安全接入。"),
                        platform: .mobile
                    ),
                    WhatsNewFeature(
                        id: "0.2.7-routing-perf",
                        symbolName: "bolt.fill",
                        accentColor: .blue,
                        title: String(localized: "实时路由性能升级"),
                        summary: String(localized: "缓存路由时间戳并合并高频刷新事件，大幅降低重绘开销，滚动与实时追踪更顺滑。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.2.7-icons-i18n",
                        symbolName: "globe",
                        accentColor: .teal,
                        title: String(localized: "品牌图标库与四语本地化"),
                        summary: String(localized: "补齐上游 Provider 与 Agent 品牌图标，新增繁体中文，完整覆盖简中、繁中、英文与日文。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.2.7-whats-new",
                        symbolName: "sparkles",
                        accentColor: .orange,
                        title: String(localized: "优雅的更新速览与关于页"),
                        summary: String(localized: "版本升级后自动展示核心亮点，随时可在设置与关于页回看更新说明与完整发布日志。"),
                        platform: .mobile
                    ),
                ]
            ),
            WhatsNewRelease(
                version: "0.2.0",
                releaseNotesURL: URL(string: "https://github.com/zxfccmm4/magpie-remote/releases/tag/v0.2.0")!,
                features: [
                    WhatsNewFeature(
                        id: "0.2.0-liquid-glass",
                        symbolName: "sparkles.rectangle.stack.fill",
                        accentColor: .indigo,
                        title: String(localized: "原生 Liquid Glass 界面"),
                        summary: String(localized: "全面适配 iOS 26 语义色彩与液态玻璃层次，在 iPhone 与 iPad 上提供 120Hz 流畅体验。"),
                        platform: .mobile
                    ),
                    WhatsNewFeature(
                        id: "0.2.0-custom-tabs",
                        symbolName: "slider.horizontal.3",
                        accentColor: .blue,
                        title: String(localized: "可自定义底部栏与液态「更多」"),
                        summary: String(localized: "自由固定 2–4 个常用页面并拖拽排序，按住底栏即可滑选其余全部功能模块。"),
                        platform: .mobile
                    ),
                    WhatsNewFeature(
                        id: "0.2.0-otlp",
                        symbolName: "waveform.path.ecg",
                        accentColor: .teal,
                        title: String(localized: "OTLP 可观测性配置"),
                        summary: String(localized: "直接在设置页配置 OpenTelemetry 端点、请求头与导出粒度，轻松对接各类监控面板。"),
                        platform: .all
                    ),
                    WhatsNewFeature(
                        id: "0.2.0-multi-instance",
                        symbolName: "key.radiowaves.forward.fill",
                        accentColor: .orange,
                        title: String(localized: "多实例安全连接管理"),
                        summary: String(localized: "通过 Keychain 与 SwiftData 在本机安全保存多台 magpie 网关连接与凭证，零第三方依赖。"),
                        platform: .all
                    ),
                ]
            ),
        ]
    }

    /// 根据当前版本号与平台解析更新内容；未命中时兜底到最新一组有效特性，并保留真实显示版本号。
    static func resolve(
        version rawVersion: String,
        platform: WhatsNewPlatform = .current,
        releases: [WhatsNewRelease] = allReleases()
    ) -> WhatsNewRelease? {
        let normalized = normalizeVersion(rawVersion)

        if !normalized.isEmpty,
           let exact = releases.first(where: {
               normalizeVersion($0.version) == normalized && !$0.filtered(for: platform).isEmpty
           }) {
            return WhatsNewRelease(
                id: exact.id,
                version: exact.version,
                displayVersion: normalized,
                releaseNotesURL: exact.releaseNotesURL,
                features: exact.filtered(for: platform)
            )
        }

        guard let fallback = releases.first(where: { !$0.filtered(for: platform).isEmpty }) else {
            return nil
        }

        return WhatsNewRelease(
            id: fallback.id,
            version: fallback.version,
            displayVersion: normalized.isEmpty ? fallback.version : normalized,
            releaseNotesURL: normalized.isEmpty ? fallback.releaseNotesURL : fallbackReleaseNotesURL,
            features: fallback.filtered(for: platform)
        )
    }
}
