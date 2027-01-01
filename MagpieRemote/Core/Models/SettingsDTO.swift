import Foundation

/// magpie `settings.Settings` 的核心与扩展模型：1:1 对齐官方设置项。
/// 具备高度健壮的容错解码设计，对任意未知或类型变动字段平滑兜底，杜绝解析崩溃。
struct SettingsDTO: Codable, Sendable, Hashable {
    // 通用外观与偏好
    var name: String?
    var nameEnv: String?
    var theme: String?
    var lang: String?
    var currency: String?
    var tray: String?
    var sessionTerminal: String?
    var updateEvery: Int?
    var updateChannel: String?
    var textSize: Int?
    var dayStart: Int?
    var quotaLeft: Bool?
    var chineseUnits: Bool?
    var contrast: String?
    var inUncached: Bool?
    var timeZone: String?

    // 网络与共享
    var lan: Bool?
    var lanKeyId: String?
    var gatewayConversations: Bool?
    var proxyNow: String?
    var proxySource: String?
    var proxies: [SavedProxyDTO]?

    // 隐私与脱敏
    var redact: Bool?
    var redactPersonal: Bool?
    var redactModel: Bool?
    var redactShape: Bool?
    var redactModelName: String?
    var redactModelDir: String?
    var redactWords: [String]?
    var redactWordsAnyCase: Bool?
    var hideRequestText: Bool?
    var maskingPrint: String?
    var maskingSet: JSONValue?
    var agentTelemetryOff: Bool?

    // 专属优化与状态
    var claudeCacheEnabled: Bool?
    var claudeCacheKnobs: [ClaudeCacheKnobDTO]?
    var claudeAttributionOff: Bool?
    var claudeAttributionRaw: String?
    var claudeNoExtraUsage: Bool?
    var claudeRegionHold: Bool?
    var claudeWaysOut: [String]?
    var visionAutoModel: String?
    var imageResolution: String?
    var bareModelIDs: Bool?
    var bareModelIDsOnly: Bool?
    var codexSuggestions: String?
    var codexResetDaysLeast: Int?
    var codexResetDaysMost: Int?
    var codexResetWait: Int?
    var agentCompactPcts: [String: Int]?
    var picksJoin: [String]?
    var modelUpstreams: [String: String]?
    var routerAllTools: Bool?
    var routerNoCode: Bool?
    var requestArchiveMB: Int?
    var trayAnthropicMark: Bool?
    var version: String?
    var gateway: String?
    var dir: String?

    // 推送告警通道（密钥不回传，仅回传已设置标志）
    var barkKeySet: Bool?
    var barkServer: String?
    var barkDaily: String?
    var telegramChat: String?
    var telegramSet: Bool?
    var telegramAPI: String?
    var discordSet: Bool?
    var pushoverSet: Bool?

    // 官方设置页其余可确认的开关与状态
    var awake: Bool?
    var fullContext: Bool?
    /// 长对话使用模型默认列表窗口（`settings.DefaultWindow`，与 `fullContext` 组合构成三段式）。
    var defaultWindow: Bool?
    /// 长对话全局压缩阈值（Token 数，0 表示工作窗口默认 272K）。
    var compactAt: Int?
    /// 各 Agent 独立的长对话压缩配置（`codex` / `claude` / `grok`）。
    var agentCompacts: [String: AgentCompactDTO]?
    /// 未知调用方自定义名称与图标（`settings.ClientLooks`）。
    var clientLooks: [String: ClientLookDTO]?
    var codexAgentsV1: Bool?
    var trayUsageEvery: Int?
    var quotaReads: String?
    var claudeReads: String?
    var quotaEvery: Int?
    var cardHide: [String]?
    var cardColumns: Int?
    var checkinAlertOff: Bool?
    var noGroupTokens: Bool?
    var noNameLinks: Bool?
    var openInTray: Bool?
    var fallbackFont: String?
    var plainNames: Bool?
    var gpuRendering: Bool?
    var inContainer: Bool?
    /// 同步与备份独立代理（`settings.SyncProxy` / `SyncProxyCustom`）。
    var syncProxy: String?
    var syncProxyCustom: String?
    /// 隧道与本机密钥保护（`settings.Tunnels` / `LocalKey`）。
    var tunnels: Bool?
    var localKey: Bool?
    /// 网关模式下显式开启请求正文留存（`settings.ShowRequestText`）与当前是否实际隐藏。
    var showRequestText: Bool?
    var requestTextHidden: Bool?
    /// 图片脱敏与本地 OCR 阅读器开关。
    var redactImagesOff: Bool?
    var redactImagesStrict: Bool?
    var imageReaderSystem: Bool?
    var imageReader: String?
    /// 隐私规则插件自定义分组开关（`settingsState.privacyGroups`）。
    var privacyGroups: [PrivacyRuleGroupDTO]?
    /// 技能与插件安全检查总开关（`settings.SkillCheckOff`）。
    var skillCheckOff: Bool?
    /// 脱敏总开关关闭状态（关闭后包括自定义词在内均不脱敏，`settings.MaskingOff`）。
    var maskingOff: Bool?
    /// 按 Agent ID 覆盖的脱敏模式（`""` 跟随全局 / `"on"` / `"off"`）。
    var agentRedact: [String: String]?
    /// 新建路由组默认开启“总是脱敏”（`settings.RedactNewGroups`）。
    var redactNewGroups: Bool?
    /// 允许插件账号超出套餐额度扣减钱包余额的账号列表（`settings.PluginSpendsWallet`）。
    var pluginSpendsWallet: [String]?
    /// Codex Daybreak 模式（`""` / `"on"` / `"off"`）。
    var codexDaybreak: String?
    /// 模型备注（Claude Desktop 选择器等展示）。
    var modelNotes: [String: String]?
    /// 桌面端壁纸目录/当前文件/隐藏状态与托盘活动动画（仅 DTO 兼容）。
    var wallpaperDir: String?
    var wallpaperFile: String?
    var wallpaperOff: Bool?
    var trayNoActivity: Bool?
    /// Skydive 桌面任务窗口开关与偏好（iOS 仅 DTO 兼容，不提供界面）。
    var skydive: Bool?
    var skydivePrefs: SkydivePrefsDTO?
    /// 流式请求保持等待秒数与重试规则（`settings.KeepHeldAfter` / `RetryCount` / `RetryCodes` / `PassCodes`）。
    var keepHeldAfter: Int?
    var retryCount: Int?
    var retryCodes: String?
    var passCodes: String?
    /// 更新说明弹出时机（`"off"` / `"before"` / `"after"`）。
    var whatsNew: String?
    /// 是否已同意使用默认模型翻译商店列表（`settings.TranslateOK`）。
    var translateOK: Bool?
    /// 网关密钥页是否隐藏用量行（`settings.GatewayKeysUsageHidden`）。
    var gatewayKeysUsageHidden: Bool?
    /// 引导用途选择（仅 DTO 兼容，不改动 iOS 端导航结构）。
    var useFor: [String]?
    var useForChosen: Bool?
    var useForShown: [String]?
    var useForLeft: [String]?
    var useForHintOff: Bool?
    var useForHidden: [String]?
    var useForBack: [String]?
    /// `/api/settings/localkey` 返回的重配报错信息（如有）。
    var rekeyed: String?

    // 列表排序与折叠偏好（由 `/api/agents/arrange` 与 `/api/usage/arrange` 维护）
    var agentOrder: [String]?
    var agentsHidden: [String]?
    var agentsShown: [String]?
    var usageOrder: [String]?

    // 可观测性（OTLP 导出，官方 otel 插件）
    var otel: OtelSettingsDTO?
    /// `/api/settings` 附带的美元→人民币汇率快照。
    var fx: FXDTO?
    /// 全局禁用模型列表（id 或 glob，`POST /api/settings/disabled-models`）。
    var disabledModels: [String]?
    /// 网关运行模式（`"on"` / `"off"` / `""` 自动，`POST /api/settings/gateway-mode`）。
    var gatewayMode: String?
    /// 请求归档开关（云端 S3 或本地磁盘）。
    var requestArchive: Bool?
    var requestArchiveLocal: Bool?
    /// mTLS 客户端证书双向认证状态及已签发证书列表。
    var mtls: Bool?
    var mtlsCerts: [MTLSCertDTO]?
    var mtlsError: String?
    var mtlsSaved: String?
    /// 网络共享接入密码是否已设置（`POST /api/settings/join`）。
    var joinOn: Bool?
    /// 配置目录被权限阻塞的路径（`POST /api/config/repair`）。
    var configBlocked: String?
    /// 公开访问地址（`MAGPIE_PUBLIC_URL`）。
    var publicURL: String?
    var onNetwork: Bool?
    /// 环境变量 `MAGPIE_ADDR` 的值；非空且 `onNetwork == true` 时分享开关由环境变量接管。
    var addrEnv: String?

    // MARK: - 媒体与辅助模型选择（Vision / Image / Video / STT / TTS / Translate / GroupDraft）
    var visionModels: [ModelRefOptionDTO]?
    var visionMissing: String?
    var visionEffort: String?
    var visionEfforts: [String]?
    var visionEffortNow: String?
    var imageGen: String?
    var imageGenAuto: String?
    var imageGenMissing: String?
    var imageGenModels: [ModelRefOptionDTO]?
    var videoGen: String?
    var videoGenAuto: String?
    var videoGenMissing: String?
    var videoGenModels: [ModelRefOptionDTO]?
    var speechToText: String?
    var speechToTextAuto: String?
    var speechToTextMissing: String?
    var speechToTextModels: [ModelRefOptionDTO]?
    var textToSpeech: String?
    var textToSpeechAuto: String?
    var textToSpeechMissing: String?
    var textToSpeechModels: [ModelRefOptionDTO]?
    var titleModels: [ModelRefOptionDTO]?
    var translate: String?
    var translateAuto: String?
    var translateMissing: String?
    var groupDraft: String?
    var groupDraftMissing: String?
    var picksMissing: [String]?
    var groupDraftEffort: String?
    var groupDraftEfforts: [String]?
    var groupDraftEffortNow: String?

    // MARK: - 网关行为、命名与路由展示偏好
    var conciseOutput: Bool?
    var noSavings: Bool?
    var noSavingsCard: Bool?
    var noWhatsNew: Bool?
    var updateSkip: String?
    var noAutoUpdate: Bool?
    var noAutoDownload: Bool?
    var autoRestart: Bool?
    var updateMirror: String?
    var updateHook: String?
    var updateHookHost: String?
    var updateHookTokenSet: Bool?
    var plainOwnNames: Bool?
    var idNames: Bool?
    var providerFirst: Bool?
    var busyLoad: Int?
    var noAccountDiscovery: Bool?
    var memberModel: Bool?
    var noLoopGuard: Bool?
    var claudeLeanPrompt: Bool?
    var claudePrintMode: Bool?
    var claudeRunsMost: Int?
    var mcpTelemetry: Bool?
    var contextCap: Int?
    var contextCapAll: Bool?
    var pluginPagesFolded: Bool?
    var agentsHere: [String]?
    var gatewayOn: Bool?
    var gatewayWhy: String?
    var gatewayPaused: Bool?

    // MARK: - Codex / Claude 进阶控制与预热
    var codexAsyncCompact: Bool?
    var codexAsyncCompactPercent: Int?
    var codexAutoReset: [String]?
    var codexResetLead: Int?
    var codexServiceTier: String?
    var codexTitles: String?
    var codexDescriptions: String?
    var codexPredictions: String?
    /// Codex 记忆/建议小模型替代项（`#11705` `POST /api/settings/codex-small`）。
    var codexSmallModel: String?
    var codexAutoReview: String?
    var codexClient: String?
    var codexOpen: String?
    var codexWarmAt: String?
    /// Codex 窗口重置预热开关/模式（兼容旧版布尔值 `true`→`"all"`/`false`→`""` 与字符串 `""`/`"week"`/`"all"`，`v0.1.8080`）。
    var codexWarmup: String?
    /// Claude Code 窗口重置预热开关/模式（兼容旧版布尔值与字符串，`v0.1.8080`）。
    var claudeWarmup: String?
    /// Codex 窗口重置预热的静默时段（如 `"01:00-06:00"`，空为关闭，`f456da8`）。
    var codexWarmQuiet: String?
    /// Claude Code 窗口重置预热的静默时段（如 `"01:00-06:00"`，空为关闭，`f456da8`）。
    var claudeWarmQuiet: String?
    var codexWarmed: String?
    var claudeWarmed: String?
    var claudeWarmAtOf: [String: String]?
    var codexImages: String?
    var orcaCodexAsTUI: Bool?
    var codexAsyncApp: Bool?
    /// Codex 后台与常规压缩触发点诊断（`agent.CodexAsyncPoints`，仅开启后台压缩时返回）。
    var codexAsyncAt: CodexAsyncPointsDTO?
    var claudeCodeNoDownload: Bool?
    var claudeCodeKept: Bool?
    var pickerTiersHidden: [String]?
    var codexUsers: [String]?
    var claudeUsers: [String]?
    var desktopIsolatedClaude: Bool?
    var desktopLongest: Bool?

    // MARK: - 告警阈值、额外通道与安全访问
    var usageAlert: Int?
    var balanceAlert: Double?
    var resetReminder: Int?
    var turnDoneAlert: Int?
    var maskAlert: Bool?
    var dingtalkSet: Bool?
    var serverChanSet: Bool?
    var ntfyServer: String?
    var ntfySet: Bool?
    var ntfyTokenSet: Bool?
    var notifyProblem: String?
    var allowIPs: [String]?
    var corsOrigins: [String]?
    var githubTokenMask: String?
    var githubTokenFrom: String?

    // MARK: - 网络搜索与网页阅读器
    var searchAPIs: [SearchAPIItemDTO]?
    var searchVendors: [SearchVendorDTO]?
    var searchProvider: String?
    var searchChoices: [SearchChoiceDTO]?
    var searchAuto: String?
    var searchUnused: String?
    var searchEfforts: [String]?
    var searchEffortNow: String?
    var searcher: String?
    var searcherEffort: String?
    var searchFirst: String?
    var searchAll: Bool?
    var searchCount: Int?
    var pageReader: String?

    // MARK: - 隐私脱敏高级规则
    var redactModelDevice: String?
    var redactRouteTo: String?
    var maskRouteModels: [ModelRefOptionDTO]?
    var redactRules: [RedactRuleDTO]?
    var redactActions: [String: String]?
    var redactAllow: [String]?

    // MARK: - 每日签到状态与配置
    var workbuddy: Bool?
    var workbuddyCheckin: Bool?
    var workbuddyCheckins: [CheckinResultItemDTO]?
    var traeCheckin: Bool?
    var traeCheckins: [CheckinResultItemDTO]?
    var minimaxCheckin: Bool?
    var minimaxCheckins: [CheckinResultItemDTO]?
    var qoder: Bool?
    var qoderCheckin: Bool?
    var qoderCheckins: [CheckinResultItemDTO]?
    var checkinAt: String?
    var checkinAtOf: [String: String]?
    var checkinOff: [String]?
    var checkinAllOff: [String]?
    var checkinAllOffBy: [String]?
    var checkinAccounts: [CheckinAccountDTO]?
    var checkinPlugins: [PluginCheckinDTO]?
    var checkinRelays: [RelayCheckinDTO]?
    var pluginCheckins: [String: Bool]?
    var relayCheckins: [String: Bool]?

    init(
        theme: String? = nil,
        lang: String? = nil,
        currency: String? = nil,
        tray: String? = nil,
        sessionTerminal: String? = nil,
        updateEvery: Int? = nil,
        textSize: Int? = nil,
        lan: Bool? = nil,
        lanKeyId: String? = nil,
        gatewayConversations: Bool? = nil,
        redact: Bool? = nil,
        redactPersonal: Bool? = nil,
        redactModel: Bool? = nil,
        claudeCacheEnabled: Bool? = nil,
        claudeAttributionOff: Bool? = nil,
        visionAutoModel: String? = nil,
        version: String? = nil,
        gateway: String? = nil,
        dir: String? = nil
    ) {
        self.theme = theme
        self.lang = lang
        self.currency = currency
        self.tray = tray
        self.sessionTerminal = sessionTerminal
        self.updateEvery = updateEvery
        self.textSize = textSize
        self.dayStart = nil
        self.quotaLeft = nil
        self.chineseUnits = nil
        self.lan = lan
        self.lanKeyId = lanKeyId
        self.gatewayConversations = gatewayConversations
        self.redact = redact
        self.redactPersonal = redactPersonal
        self.redactModel = redactModel
        self.redactShape = nil
        self.redactModelName = nil
        self.claudeCacheEnabled = claudeCacheEnabled
        self.claudeAttributionOff = claudeAttributionOff
        self.claudeAttributionRaw = nil
        self.visionAutoModel = visionAutoModel
        self.version = version
        self.gateway = gateway
        self.dir = dir
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.name = try? container.decodeIfPresent(String.self, forKey: .name)
        self.nameEnv = try? container.decodeIfPresent(String.self, forKey: .nameEnv)
        self.theme = try? container.decodeIfPresent(String.self, forKey: .theme)
        self.lang = try? container.decodeIfPresent(String.self, forKey: .lang)
        self.currency = try? container.decodeIfPresent(String.self, forKey: .currency)
        self.sessionTerminal = try? container.decodeIfPresent(String.self, forKey: .sessionTerminal)
        self.updateChannel = try? container.decodeIfPresent(String.self, forKey: .updateChannel)
        self.lan = try? container.decodeIfPresent(Bool.self, forKey: .lan)
        self.lanKeyId = try? container.decodeIfPresent(String.self, forKey: .lanKeyId)
        self.gatewayConversations = try? container.decodeIfPresent(Bool.self, forKey: .gatewayConversations)
        self.proxyNow = try? container.decodeIfPresent(String.self, forKey: .proxyNow)
        self.proxySource = try? container.decodeIfPresent(String.self, forKey: .proxySource)
        self.proxies = try? container.decodeIfPresent([SavedProxyDTO].self, forKey: .proxies)
        self.redact = try? container.decodeIfPresent(Bool.self, forKey: .redact)
        self.redactPersonal = try? container.decodeIfPresent(Bool.self, forKey: .redactPersonal)
        self.redactModel = try? container.decodeIfPresent(Bool.self, forKey: .redactModel)
        self.redactShape = try? container.decodeIfPresent(Bool.self, forKey: .redactShape)
        self.redactModelName = try? container.decodeIfPresent(String.self, forKey: .redactModelName)
        self.redactModelDir = try? container.decodeIfPresent(String.self, forKey: .redactModelDir)
        self.redactWords = try? container.decodeIfPresent([String].self, forKey: .redactWords)
        self.redactWordsAnyCase = try? container.decodeIfPresent(Bool.self, forKey: .redactWordsAnyCase)
        self.claudeNoExtraUsage = try? container.decodeIfPresent(Bool.self, forKey: .claudeNoExtraUsage)
        self.claudeRegionHold = try? container.decodeIfPresent(Bool.self, forKey: .claudeRegionHold)
        self.imageResolution = try? container.decodeIfPresent(String.self, forKey: .imageResolution)
        self.bareModelIDs = try? container.decodeIfPresent(Bool.self, forKey: .bareModelIDs)
        self.bareModelIDsOnly = try? container.decodeIfPresent(Bool.self, forKey: .bareModelIDsOnly)
        self.codexSuggestions = try? container.decodeIfPresent(String.self, forKey: .codexSuggestions)
        self.routerAllTools = try? container.decodeIfPresent(Bool.self, forKey: .routerAllTools)
        self.routerNoCode = try? container.decodeIfPresent(Bool.self, forKey: .routerNoCode)
        self.requestArchiveMB = try? container.decodeIfPresent(Int.self, forKey: .requestArchiveMB)
        self.trayAnthropicMark = try? container.decodeIfPresent(Bool.self, forKey: .trayAnthropicMark)
        self.version = try? container.decodeIfPresent(String.self, forKey: .version)
        self.gateway = try? container.decodeIfPresent(String.self, forKey: .gateway)
        self.dir = try? container.decodeIfPresent(String.self, forKey: .dir)
        self.textSize = try? container.decodeIfPresent(Int.self, forKey: .textSize)
        self.dayStart = try? container.decodeIfPresent(Int.self, forKey: .dayStart)
        self.quotaLeft = try? container.decodeIfPresent(Bool.self, forKey: .quotaLeft)
        self.chineseUnits = try? container.decodeIfPresent(Bool.self, forKey: .chineseUnits)
        self.contrast = try? container.decodeIfPresent(String.self, forKey: .contrast)
        self.inUncached = try? container.decodeIfPresent(Bool.self, forKey: .inUncached)
        self.timeZone = try? container.decodeIfPresent(String.self, forKey: .timeZone)
        self.hideRequestText = try? container.decodeIfPresent(Bool.self, forKey: .hideRequestText)
        self.agentTelemetryOff = try? container.decodeIfPresent(Bool.self, forKey: .agentTelemetryOff)
        self.claudeWaysOut = try? container.decodeIfPresent([String].self, forKey: .claudeWaysOut)
        self.codexResetDaysLeast = try? container.decodeIfPresent(Int.self, forKey: .codexResetDaysLeast)
        self.codexResetDaysMost = try? container.decodeIfPresent(Int.self, forKey: .codexResetDaysMost)
        self.codexResetWait = try? container.decodeIfPresent(Int.self, forKey: .codexResetWait)
        self.agentCompactPcts = try? container.decodeIfPresent([String: Int].self, forKey: .agentCompactPcts)
        self.picksJoin = try? container.decodeIfPresent([String].self, forKey: .picksJoin)
        self.modelUpstreams = try? container.decodeIfPresent([String: String].self, forKey: .modelUpstreams)
        self.maskingPrint = try? container.decodeIfPresent(String.self, forKey: .maskingPrint)
        self.maskingSet = try? container.decodeIfPresent(JSONValue.self, forKey: .maskingSet)
        self.barkKeySet = try? container.decodeIfPresent(Bool.self, forKey: .barkKeySet)
        self.barkServer = try? container.decodeIfPresent(String.self, forKey: .barkServer)
        self.barkDaily = try? container.decodeIfPresent(String.self, forKey: .barkDaily)
        self.telegramChat = try? container.decodeIfPresent(String.self, forKey: .telegramChat)
        self.telegramSet = try? container.decodeIfPresent(Bool.self, forKey: .telegramSet)
        self.telegramAPI = try? container.decodeIfPresent(String.self, forKey: .telegramAPI)
        self.discordSet = try? container.decodeIfPresent(Bool.self, forKey: .discordSet)
        self.pushoverSet = try? container.decodeIfPresent(Bool.self, forKey: .pushoverSet)
        self.gpuRendering = try? container.decodeIfPresent(Bool.self, forKey: .gpuRendering)
        self.inContainer = try? container.decodeIfPresent(Bool.self, forKey: .inContainer)

        // tray: 支持 String 或 Bool
        if let str = try? container.decodeIfPresent(String.self, forKey: .tray) {
            self.tray = str
        } else if let b = try? container.decodeIfPresent(Bool.self, forKey: .tray) {
            self.tray = b ? "true" : "false"
        }

        // updateEvery: 支持 Int 或 String
        if let i = try? container.decodeIfPresent(Int.self, forKey: .updateEvery) {
            self.updateEvery = i
        } else if let str = try? container.decodeIfPresent(String.self, forKey: .updateEvery), let i = Int(str) {
            self.updateEvery = i
        }

        // claudeCache: 在服务端可能是 list，也可能是 bool
        if let b = try? container.decodeIfPresent(Bool.self, forKey: .claudeCacheEnabled) {
            self.claudeCacheEnabled = b
        } else if let knobs = try? container.decodeIfPresent([ClaudeCacheKnobDTO].self, forKey: .claudeCacheEnabled) {
            self.claudeCacheKnobs = knobs
            self.claudeCacheEnabled = !knobs.isEmpty
        }

        // claudeAttribution: 在服务端可能是 "off" 或 bool
        self.claudeAttributionRaw = try? container.decodeIfPresent(String.self, forKey: .claudeAttributionOff)
        if let str = try? container.decodeIfPresent(String.self, forKey: .claudeAttributionOff) {
            self.claudeAttributionOff = (str != "off")
        } else if let b = try? container.decodeIfPresent(Bool.self, forKey: .claudeAttributionOff) {
            self.claudeAttributionOff = b
        }

        // visionAuto: 服务端为模型字符串 (如 "codex/gpt-6-luna")
        self.visionAutoModel = try? container.decodeIfPresent(String.self, forKey: .visionAutoModel)

        self.awake = try? container.decodeIfPresent(Bool.self, forKey: .awake)
        self.fullContext = try? container.decodeIfPresent(Bool.self, forKey: .fullContext)
        self.defaultWindow = try? container.decodeIfPresent(Bool.self, forKey: .defaultWindow)
        self.compactAt = try? container.decodeIfPresent(Int.self, forKey: .compactAt)
        self.agentCompacts = try? container.decodeIfPresent([String: AgentCompactDTO].self, forKey: .agentCompacts)
        self.clientLooks = try? container.decodeIfPresent([String: ClientLookDTO].self, forKey: .clientLooks)
        self.codexAgentsV1 = try? container.decodeIfPresent(Bool.self, forKey: .codexAgentsV1)
        self.trayUsageEvery = try? container.decodeIfPresent(Int.self, forKey: .trayUsageEvery)
        self.quotaReads = try? container.decodeIfPresent(String.self, forKey: .quotaReads)
        self.claudeReads = try? container.decodeIfPresent(String.self, forKey: .claudeReads)
        self.quotaEvery = try? container.decodeIfPresent(Int.self, forKey: .quotaEvery)
        self.cardHide = try? container.decodeIfPresent([String].self, forKey: .cardHide)
        self.cardColumns = try? container.decodeIfPresent(Int.self, forKey: .cardColumns)
        self.checkinAlertOff = try? container.decodeIfPresent(Bool.self, forKey: .checkinAlertOff)
        self.noGroupTokens = try? container.decodeIfPresent(Bool.self, forKey: .noGroupTokens)
        self.noNameLinks = try? container.decodeIfPresent(Bool.self, forKey: .noNameLinks)
        self.openInTray = try? container.decodeIfPresent(Bool.self, forKey: .openInTray)
        self.fallbackFont = try? container.decodeIfPresent(String.self, forKey: .fallbackFont)
        self.plainNames = try? container.decodeIfPresent(Bool.self, forKey: .plainNames)
        self.syncProxy = try? container.decodeIfPresent(String.self, forKey: .syncProxy)
        self.syncProxyCustom = try? container.decodeIfPresent(String.self, forKey: .syncProxyCustom)
        self.tunnels = try? container.decodeIfPresent(Bool.self, forKey: .tunnels)
        self.localKey = try? container.decodeIfPresent(Bool.self, forKey: .localKey)
        self.showRequestText = try? container.decodeIfPresent(Bool.self, forKey: .showRequestText)
        self.requestTextHidden = try? container.decodeIfPresent(Bool.self, forKey: .requestTextHidden)
        self.redactImagesOff = try? container.decodeIfPresent(Bool.self, forKey: .redactImagesOff)
        self.redactImagesStrict = try? container.decodeIfPresent(Bool.self, forKey: .redactImagesStrict)
        self.imageReaderSystem = try? container.decodeIfPresent(Bool.self, forKey: .imageReaderSystem)
        self.imageReader = try? container.decodeIfPresent(String.self, forKey: .imageReader)
        self.privacyGroups = try? container.decodeIfPresent([PrivacyRuleGroupDTO].self, forKey: .privacyGroups)
        self.skillCheckOff = try? container.decodeIfPresent(Bool.self, forKey: .skillCheckOff)
        self.maskingOff = try? container.decodeIfPresent(Bool.self, forKey: .maskingOff)
        self.agentRedact = try? container.decodeIfPresent([String: String].self, forKey: .agentRedact)
        self.redactNewGroups = try? container.decodeIfPresent(Bool.self, forKey: .redactNewGroups)
        self.pluginSpendsWallet = try? container.decodeIfPresent([String].self, forKey: .pluginSpendsWallet)
        self.codexDaybreak = try? container.decodeIfPresent(String.self, forKey: .codexDaybreak)
        self.modelNotes = try? container.decodeIfPresent([String: String].self, forKey: .modelNotes)
        self.wallpaperDir = try? container.decodeIfPresent(String.self, forKey: .wallpaperDir)
        self.wallpaperFile = try? container.decodeIfPresent(String.self, forKey: .wallpaperFile)
        self.wallpaperOff = try? container.decodeIfPresent(Bool.self, forKey: .wallpaperOff)
        self.trayNoActivity = try? container.decodeIfPresent(Bool.self, forKey: .trayNoActivity)
        self.skydive = try? container.decodeIfPresent(Bool.self, forKey: .skydive)
        self.skydivePrefs = try? container.decodeIfPresent(SkydivePrefsDTO.self, forKey: .skydivePrefs)
        self.keepHeldAfter = try? container.decodeIfPresent(Int.self, forKey: .keepHeldAfter)
        self.retryCount = try? container.decodeIfPresent(Int.self, forKey: .retryCount)
        self.retryCodes = try? container.decodeIfPresent(String.self, forKey: .retryCodes)
        self.passCodes = try? container.decodeIfPresent(String.self, forKey: .passCodes)
        self.whatsNew = try? container.decodeIfPresent(String.self, forKey: .whatsNew)
        self.translateOK = try? container.decodeIfPresent(Bool.self, forKey: .translateOK)
        self.gatewayKeysUsageHidden = try? container.decodeIfPresent(Bool.self, forKey: .gatewayKeysUsageHidden)
        self.useFor = try? container.decodeIfPresent([String].self, forKey: .useFor)
        self.useForChosen = try? container.decodeIfPresent(Bool.self, forKey: .useForChosen)
        self.useForShown = try? container.decodeIfPresent([String].self, forKey: .useForShown)
        self.useForLeft = try? container.decodeIfPresent([String].self, forKey: .useForLeft)
        self.useForHintOff = try? container.decodeIfPresent(Bool.self, forKey: .useForHintOff)
        self.useForHidden = try? container.decodeIfPresent([String].self, forKey: .useForHidden)
        self.useForBack = try? container.decodeIfPresent([String].self, forKey: .useForBack)
        self.rekeyed = try? container.decodeIfPresent(String.self, forKey: .rekeyed)
        self.agentOrder = try? container.decodeIfPresent([String].self, forKey: .agentOrder)
        self.agentsHidden = try? container.decodeIfPresent([String].self, forKey: .agentsHidden)
        self.agentsShown = try? container.decodeIfPresent([String].self, forKey: .agentsShown)
        self.usageOrder = try? container.decodeIfPresent([String].self, forKey: .usageOrder)
        self.otel = try? container.decodeIfPresent(OtelSettingsDTO.self, forKey: .otel)
        self.fx = try? container.decodeIfPresent(FXDTO.self, forKey: .fx)
        self.disabledModels = try? container.decodeIfPresent([String].self, forKey: .disabledModels)
        self.gatewayMode = try? container.decodeIfPresent(String.self, forKey: .gatewayMode)
        self.requestArchive = try? container.decodeIfPresent(Bool.self, forKey: .requestArchive)
        self.requestArchiveLocal = try? container.decodeIfPresent(Bool.self, forKey: .requestArchiveLocal)
        self.mtls = try? container.decodeIfPresent(Bool.self, forKey: .mtls)
        self.mtlsCerts = try? container.decodeIfPresent([MTLSCertDTO].self, forKey: .mtlsCerts)
        self.mtlsError = try? container.decodeIfPresent(String.self, forKey: .mtlsError)
        self.mtlsSaved = try? container.decodeIfPresent(String.self, forKey: .mtlsSaved)
        self.joinOn = try? container.decodeIfPresent(Bool.self, forKey: .joinOn)
        self.configBlocked = try? container.decodeIfPresent(String.self, forKey: .configBlocked)
        self.publicURL = try? container.decodeIfPresent(String.self, forKey: .publicURL)
        self.onNetwork = try? container.decodeIfPresent(Bool.self, forKey: .onNetwork)
        self.addrEnv = try? container.decodeIfPresent(String.self, forKey: .addrEnv)

        // 媒体与辅助模型
        self.visionModels = try? container.decodeIfPresent([ModelRefOptionDTO].self, forKey: .visionModels)
        self.visionMissing = try? container.decodeIfPresent(String.self, forKey: .visionMissing)
        self.visionEffort = try? container.decodeIfPresent(String.self, forKey: .visionEffort)
        self.visionEfforts = try? container.decodeIfPresent([String].self, forKey: .visionEfforts)
        self.visionEffortNow = try? container.decodeIfPresent(String.self, forKey: .visionEffortNow)
        self.imageGen = try? container.decodeIfPresent(String.self, forKey: .imageGen)
        self.imageGenAuto = try? container.decodeIfPresent(String.self, forKey: .imageGenAuto)
        self.imageGenMissing = try? container.decodeIfPresent(String.self, forKey: .imageGenMissing)
        self.imageGenModels = try? container.decodeIfPresent([ModelRefOptionDTO].self, forKey: .imageGenModels)
        self.videoGen = try? container.decodeIfPresent(String.self, forKey: .videoGen)
        self.videoGenAuto = try? container.decodeIfPresent(String.self, forKey: .videoGenAuto)
        self.videoGenMissing = try? container.decodeIfPresent(String.self, forKey: .videoGenMissing)
        self.videoGenModels = try? container.decodeIfPresent([ModelRefOptionDTO].self, forKey: .videoGenModels)
        self.speechToText = try? container.decodeIfPresent(String.self, forKey: .speechToText)
        self.speechToTextAuto = try? container.decodeIfPresent(String.self, forKey: .speechToTextAuto)
        self.speechToTextMissing = try? container.decodeIfPresent(String.self, forKey: .speechToTextMissing)
        self.speechToTextModels = try? container.decodeIfPresent([ModelRefOptionDTO].self, forKey: .speechToTextModels)
        self.textToSpeech = try? container.decodeIfPresent(String.self, forKey: .textToSpeech)
        self.textToSpeechAuto = try? container.decodeIfPresent(String.self, forKey: .textToSpeechAuto)
        self.textToSpeechMissing = try? container.decodeIfPresent(String.self, forKey: .textToSpeechMissing)
        self.textToSpeechModels = try? container.decodeIfPresent([ModelRefOptionDTO].self, forKey: .textToSpeechModels)
        self.titleModels = try? container.decodeIfPresent([ModelRefOptionDTO].self, forKey: .titleModels)
        self.translate = try? container.decodeIfPresent(String.self, forKey: .translate)
        self.translateAuto = try? container.decodeIfPresent(String.self, forKey: .translateAuto)
        self.translateMissing = try? container.decodeIfPresent(String.self, forKey: .translateMissing)
        self.groupDraft = try? container.decodeIfPresent(String.self, forKey: .groupDraft)
        self.groupDraftMissing = try? container.decodeIfPresent(String.self, forKey: .groupDraftMissing)
        self.picksMissing = try? container.decodeIfPresent([String].self, forKey: .picksMissing)
        self.groupDraftEffort = try? container.decodeIfPresent(String.self, forKey: .groupDraftEffort)
        self.groupDraftEfforts = try? container.decodeIfPresent([String].self, forKey: .groupDraftEfforts)
        self.groupDraftEffortNow = try? container.decodeIfPresent(String.self, forKey: .groupDraftEffortNow)

        // 网关行为与命名偏好
        self.conciseOutput = try? container.decodeIfPresent(Bool.self, forKey: .conciseOutput)
        self.noSavings = try? container.decodeIfPresent(Bool.self, forKey: .noSavings)
        self.noSavingsCard = try? container.decodeIfPresent(Bool.self, forKey: .noSavingsCard)
        self.noWhatsNew = try? container.decodeIfPresent(Bool.self, forKey: .noWhatsNew)
        self.updateSkip = try? container.decodeIfPresent(String.self, forKey: .updateSkip)
        self.noAutoUpdate = try? container.decodeIfPresent(Bool.self, forKey: .noAutoUpdate)
        self.noAutoDownload = try? container.decodeIfPresent(Bool.self, forKey: .noAutoDownload)
        self.autoRestart = try? container.decodeIfPresent(Bool.self, forKey: .autoRestart)
        self.updateMirror = try? container.decodeIfPresent(String.self, forKey: .updateMirror)
        self.updateHook = try? container.decodeIfPresent(String.self, forKey: .updateHook)
        self.updateHookHost = try? container.decodeIfPresent(String.self, forKey: .updateHookHost)
        self.updateHookTokenSet = try? container.decodeIfPresent(Bool.self, forKey: .updateHookTokenSet)
        self.plainOwnNames = try? container.decodeIfPresent(Bool.self, forKey: .plainOwnNames)
        self.idNames = try? container.decodeIfPresent(Bool.self, forKey: .idNames)
        self.providerFirst = try? container.decodeIfPresent(Bool.self, forKey: .providerFirst)
        self.busyLoad = try? container.decodeIfPresent(Int.self, forKey: .busyLoad)
        self.noAccountDiscovery = try? container.decodeIfPresent(Bool.self, forKey: .noAccountDiscovery)
        self.memberModel = try? container.decodeIfPresent(Bool.self, forKey: .memberModel)
        self.noLoopGuard = try? container.decodeIfPresent(Bool.self, forKey: .noLoopGuard)
        self.claudeLeanPrompt = try? container.decodeIfPresent(Bool.self, forKey: .claudeLeanPrompt)
        self.claudePrintMode = try? container.decodeIfPresent(Bool.self, forKey: .claudePrintMode)
        self.claudeRunsMost = try? container.decodeIfPresent(Int.self, forKey: .claudeRunsMost)
        self.mcpTelemetry = try? container.decodeIfPresent(Bool.self, forKey: .mcpTelemetry)
        self.contextCap = try? container.decodeIfPresent(Int.self, forKey: .contextCap)
        self.contextCapAll = try? container.decodeIfPresent(Bool.self, forKey: .contextCapAll)
        self.pluginPagesFolded = try? container.decodeIfPresent(Bool.self, forKey: .pluginPagesFolded)
        self.agentsHere = try? container.decodeIfPresent([String].self, forKey: .agentsHere)
        self.gatewayOn = try? container.decodeIfPresent(Bool.self, forKey: .gatewayOn)
        self.gatewayWhy = try? container.decodeIfPresent(String.self, forKey: .gatewayWhy)
        self.gatewayPaused = try? container.decodeIfPresent(Bool.self, forKey: .gatewayPaused)

        // Codex / Claude
        self.codexAsyncCompact = try? container.decodeIfPresent(Bool.self, forKey: .codexAsyncCompact)
        self.codexAsyncCompactPercent = try? container.decodeIfPresent(Int.self, forKey: .codexAsyncCompactPercent)
        self.codexAutoReset = try? container.decodeIfPresent([String].self, forKey: .codexAutoReset)
        self.codexResetLead = try? container.decodeIfPresent(Int.self, forKey: .codexResetLead)
        self.codexServiceTier = try? container.decodeIfPresent(String.self, forKey: .codexServiceTier)
        self.codexTitles = try? container.decodeIfPresent(String.self, forKey: .codexTitles)
        self.codexDescriptions = try? container.decodeIfPresent(String.self, forKey: .codexDescriptions)
        self.codexPredictions = try? container.decodeIfPresent(String.self, forKey: .codexPredictions)
        self.codexSmallModel = try? container.decodeIfPresent(String.self, forKey: .codexSmallModel)
        self.codexAutoReview = try? container.decodeIfPresent(String.self, forKey: .codexAutoReview)
        self.codexClient = try? container.decodeIfPresent(String.self, forKey: .codexClient)
        self.codexOpen = try? container.decodeIfPresent(String.self, forKey: .codexOpen)
        self.codexWarmAt = try? container.decodeIfPresent(String.self, forKey: .codexWarmAt)
        self.codexWarmup = Self.decodeWarmup(from: container, forKey: .codexWarmup)
        self.claudeWarmup = Self.decodeWarmup(from: container, forKey: .claudeWarmup)
        self.codexWarmQuiet = try? container.decodeIfPresent(String.self, forKey: .codexWarmQuiet)
        self.claudeWarmQuiet = try? container.decodeIfPresent(String.self, forKey: .claudeWarmQuiet)
        self.codexWarmed = try? container.decodeIfPresent(String.self, forKey: .codexWarmed)
        self.claudeWarmed = try? container.decodeIfPresent(String.self, forKey: .claudeWarmed)
        self.claudeWarmAtOf = try? container.decodeIfPresent([String: String].self, forKey: .claudeWarmAtOf)
        self.codexImages = try? container.decodeIfPresent(String.self, forKey: .codexImages)
        self.orcaCodexAsTUI = try? container.decodeIfPresent(Bool.self, forKey: .orcaCodexAsTUI)
        self.codexAsyncApp = try? container.decodeIfPresent(Bool.self, forKey: .codexAsyncApp)
        self.codexAsyncAt = try? container.decodeIfPresent(CodexAsyncPointsDTO.self, forKey: .codexAsyncAt)
        self.claudeCodeNoDownload = try? container.decodeIfPresent(Bool.self, forKey: .claudeCodeNoDownload)
        self.claudeCodeKept = try? container.decodeIfPresent(Bool.self, forKey: .claudeCodeKept)
        self.pickerTiersHidden = try? container.decodeIfPresent([String].self, forKey: .pickerTiersHidden)
        self.codexUsers = try? container.decodeIfPresent([String].self, forKey: .codexUsers)
        self.claudeUsers = try? container.decodeIfPresent([String].self, forKey: .claudeUsers)
        self.desktopIsolatedClaude = try? container.decodeIfPresent(Bool.self, forKey: .desktopIsolatedClaude)
        self.desktopLongest = try? container.decodeIfPresent(Bool.self, forKey: .desktopLongest)

        // 告警、安全、搜索
        self.usageAlert = try? container.decodeIfPresent(Int.self, forKey: .usageAlert)
        self.balanceAlert = try? container.decodeIfPresent(Double.self, forKey: .balanceAlert)
        self.resetReminder = try? container.decodeIfPresent(Int.self, forKey: .resetReminder)
        self.turnDoneAlert = try? container.decodeIfPresent(Int.self, forKey: .turnDoneAlert)
        self.maskAlert = try? container.decodeIfPresent(Bool.self, forKey: .maskAlert)
        self.dingtalkSet = try? container.decodeIfPresent(Bool.self, forKey: .dingtalkSet)
        self.serverChanSet = try? container.decodeIfPresent(Bool.self, forKey: .serverChanSet)
        self.ntfyServer = try? container.decodeIfPresent(String.self, forKey: .ntfyServer)
        self.ntfySet = try? container.decodeIfPresent(Bool.self, forKey: .ntfySet)
        self.ntfyTokenSet = try? container.decodeIfPresent(Bool.self, forKey: .ntfyTokenSet)
        self.notifyProblem = try? container.decodeIfPresent(String.self, forKey: .notifyProblem)
        self.allowIPs = try? container.decodeIfPresent([String].self, forKey: .allowIPs)
        self.corsOrigins = try? container.decodeIfPresent([String].self, forKey: .corsOrigins)
        self.githubTokenMask = try? container.decodeIfPresent(String.self, forKey: .githubTokenMask)
        self.githubTokenFrom = try? container.decodeIfPresent(String.self, forKey: .githubTokenFrom)
        self.searchAPIs = try? container.decodeIfPresent([SearchAPIItemDTO].self, forKey: .searchAPIs)
        self.searchVendors = try? container.decodeIfPresent([SearchVendorDTO].self, forKey: .searchVendors)
        self.searchProvider = try? container.decodeIfPresent(String.self, forKey: .searchProvider)
        self.searchChoices = try? container.decodeIfPresent([SearchChoiceDTO].self, forKey: .searchChoices)
        self.searchAuto = try? container.decodeIfPresent(String.self, forKey: .searchAuto)
        self.searchUnused = try? container.decodeIfPresent(String.self, forKey: .searchUnused)
        self.searchEfforts = try? container.decodeIfPresent([String].self, forKey: .searchEfforts)
        self.searchEffortNow = try? container.decodeIfPresent(String.self, forKey: .searchEffortNow)
        self.searcher = try? container.decodeIfPresent(String.self, forKey: .searcher)
        self.searcherEffort = try? container.decodeIfPresent(String.self, forKey: .searcherEffort)
        self.searchFirst = try? container.decodeIfPresent(String.self, forKey: .searchFirst)
        self.searchAll = try? container.decodeIfPresent(Bool.self, forKey: .searchAll)
        self.searchCount = try? container.decodeIfPresent(Int.self, forKey: .searchCount)
        self.pageReader = try? container.decodeIfPresent(String.self, forKey: .pageReader)

        // 脱敏规则与签到
        self.redactModelDevice = try? container.decodeIfPresent(String.self, forKey: .redactModelDevice)
        self.redactRouteTo = try? container.decodeIfPresent(String.self, forKey: .redactRouteTo)
        self.maskRouteModels = try? container.decodeIfPresent([ModelRefOptionDTO].self, forKey: .maskRouteModels)
        self.redactRules = try? container.decodeIfPresent([RedactRuleDTO].self, forKey: .redactRules)
        self.redactActions = try? container.decodeIfPresent([String: String].self, forKey: .redactActions)
        self.redactAllow = try? container.decodeIfPresent([String].self, forKey: .redactAllow)
        self.workbuddy = try? container.decodeIfPresent(Bool.self, forKey: .workbuddy)
        self.workbuddyCheckin = try? container.decodeIfPresent(Bool.self, forKey: .workbuddyCheckin)
        self.workbuddyCheckins = try? container.decodeIfPresent([CheckinResultItemDTO].self, forKey: .workbuddyCheckins)
        self.traeCheckin = try? container.decodeIfPresent(Bool.self, forKey: .traeCheckin)
        self.traeCheckins = try? container.decodeIfPresent([CheckinResultItemDTO].self, forKey: .traeCheckins)
        self.minimaxCheckin = try? container.decodeIfPresent(Bool.self, forKey: .minimaxCheckin)
        self.minimaxCheckins = try? container.decodeIfPresent([CheckinResultItemDTO].self, forKey: .minimaxCheckins)
        self.qoder = try? container.decodeIfPresent(Bool.self, forKey: .qoder)
        self.qoderCheckin = try? container.decodeIfPresent(Bool.self, forKey: .qoderCheckin)
        self.qoderCheckins = try? container.decodeIfPresent([CheckinResultItemDTO].self, forKey: .qoderCheckins)
        self.checkinAt = try? container.decodeIfPresent(String.self, forKey: .checkinAt)
        self.checkinAtOf = try? container.decodeIfPresent([String: String].self, forKey: .checkinAtOf)
        self.checkinOff = try? container.decodeIfPresent([String].self, forKey: .checkinOff)
        self.checkinAllOff = try? container.decodeIfPresent([String].self, forKey: .checkinAllOff)
        self.checkinAllOffBy = try? container.decodeIfPresent([String].self, forKey: .checkinAllOffBy)
        self.checkinAccounts = try? container.decodeIfPresent([CheckinAccountDTO].self, forKey: .checkinAccounts)
        self.checkinPlugins = try? container.decodeIfPresent([PluginCheckinDTO].self, forKey: .checkinPlugins)
        self.checkinRelays = try? container.decodeIfPresent([RelayCheckinDTO].self, forKey: .checkinRelays)
        self.pluginCheckins = try? container.decodeIfPresent([String: Bool].self, forKey: .pluginCheckins)
        self.relayCheckins = try? container.decodeIfPresent([String: Bool].self, forKey: .relayCheckins)
    }

    enum CodingKeys: String, CodingKey {
        case name, nameEnv, theme, lang, currency, tray, sessionTerminal, updateEvery, updateChannel, textSize
        case dayStart, quotaLeft, chineseUnits, contrast, inUncached, timeZone
        case lan, lanKeyId, gatewayConversations, proxyNow, proxySource, proxies
        case redact, redactPersonal, redactModel
        case redactShape, redactModelName, redactModelDir, redactWords, redactWordsAnyCase, hideRequestText, maskingPrint, maskingSet, agentTelemetryOff
        case claudeCacheEnabled = "claudeCache"
        case claudeAttributionOff = "claudeAttribution"
        case claudeAttributionRaw
        case claudeNoExtraUsage, claudeRegionHold, claudeWaysOut
        case visionAutoModel = "visionAuto"
        case imageResolution, bareModelIDs, bareModelIDsOnly, codexSuggestions
        case codexResetDaysLeast, codexResetDaysMost, codexResetWait, agentCompactPcts, picksJoin, modelUpstreams
        case routerAllTools, routerNoCode, requestArchiveMB, trayAnthropicMark
        case version, gateway, dir
        case barkKeySet, barkServer, barkDaily, telegramChat, telegramSet, telegramAPI, discordSet, pushoverSet
        case awake = "keepAwake"
        case fullContext, defaultWindow, compactAt, agentCompacts, clientLooks
        case codexAgentsV1, trayUsageEvery, quotaReads, claudeReads, quotaEvery, cardHide, cardColumns, checkinAlertOff, noGroupTokens, noNameLinks, openInTray, fallbackFont, plainNames, gpuRendering, inContainer
        case syncProxy, syncProxyCustom, tunnels, localKey, showRequestText, requestTextHidden
        case redactImagesOff, redactImagesStrict, imageReaderSystem, imageReader, privacyGroups, skillCheckOff
        case maskingOff, agentRedact, redactNewGroups, pluginSpendsWallet, codexDaybreak, modelNotes
        case wallpaperDir, wallpaperFile, wallpaperOff, trayNoActivity, skydive, skydivePrefs
        case keepHeldAfter, retryCount, retryCodes, passCodes, whatsNew, translateOK, gatewayKeysUsageHidden
        case useFor, useForChosen, useForShown, useForLeft, useForHintOff, useForHidden, useForBack, rekeyed
        case agentOrder, agentsHidden, agentsShown, usageOrder
        case otel, fx
        case disabledModels, gatewayMode, requestArchive, requestArchiveLocal
        case mtls, mtlsCerts, mtlsError, mtlsSaved, joinOn, configBlocked, publicURL, onNetwork, addrEnv
        case visionModels, visionMissing, visionEffort, visionEfforts, visionEffortNow
        case imageGen, imageGenAuto, imageGenMissing, imageGenModels
        case videoGen, videoGenAuto, videoGenMissing, videoGenModels
        case speechToText, speechToTextAuto, speechToTextMissing, speechToTextModels
        case textToSpeech, textToSpeechAuto, textToSpeechMissing, textToSpeechModels
        case titleModels, translate, translateAuto, translateMissing, groupDraft, groupDraftMissing, picksMissing
        case groupDraftEffort, groupDraftEfforts, groupDraftEffortNow
        case conciseOutput, noSavings, noSavingsCard, noWhatsNew, updateSkip
        case noAutoUpdate, noAutoDownload, autoRestart, updateMirror, updateHook, updateHookHost, updateHookTokenSet
        case plainOwnNames, idNames, providerFirst, busyLoad, noAccountDiscovery
        case memberModel, noLoopGuard, claudeLeanPrompt, claudePrintMode, claudeRunsMost
        case mcpTelemetry, contextCap, contextCapAll, pluginPagesFolded, agentsHere, gatewayOn, gatewayWhy, gatewayPaused
        case codexAsyncCompact, codexAsyncCompactPercent, codexAutoReset, codexResetLead, codexServiceTier
        case codexTitles, codexDescriptions, codexPredictions, codexSmallModel, codexAutoReview, codexClient, codexOpen
        case codexWarmAt, codexWarmup, claudeWarmup, codexWarmQuiet, claudeWarmQuiet, codexWarmed, claudeWarmed, claudeWarmAtOf, codexImages, orcaCodexAsTUI, codexAsyncApp, codexAsyncAt
        case claudeCodeNoDownload, claudeCodeKept, pickerTiersHidden
        case codexUsers, claudeUsers, desktopIsolatedClaude, desktopLongest
        case usageAlert, balanceAlert, resetReminder, turnDoneAlert, maskAlert, dingtalkSet, serverChanSet, ntfyServer, ntfySet, ntfyTokenSet, notifyProblem
        case allowIPs, corsOrigins, githubTokenMask, githubTokenFrom
        case searchAPIs, searchVendors, searchProvider, searchChoices, searchAuto, searchUnused, searchEfforts, searchEffortNow
        case searcher, searcherEffort, searchFirst, searchAll, searchCount, pageReader
        case redactModelDevice, redactRouteTo, maskRouteModels, redactRules, redactActions, redactAllow
        case workbuddy, workbuddyCheckin, workbuddyCheckins, traeCheckin, traeCheckins
        case minimaxCheckin, minimaxCheckins, qoder, qoderCheckin, qoderCheckins
        case checkinAt, checkinAtOf, checkinOff, checkinAllOff, checkinAllOffBy, checkinAccounts, checkinPlugins, checkinRelays, pluginCheckins, relayCheckins
    }

    private static func decodeWarmup(from container: KeyedDecodingContainer<CodingKeys>, forKey key: CodingKeys) -> String? {
        if let str = try? container.decodeIfPresent(String.self, forKey: key) {
            return str
        }
        if let flag = try? container.decodeIfPresent(Bool.self, forKey: key) {
            return flag ? "all" : ""
        }
        return nil
    }
}

/// `POST /api/agents/arrange` 请求体：必须同时回传 `hidden` 与 `shown`，避免清空桌面端已折叠/隐藏的 Agent 设置。
struct AgentArrangeRequest: Encodable, Sendable, Equatable {
    var order: [String]
    var hidden: [String]
    var shown: [String]

    init(order: [String], preserving settings: SettingsDTO?) {
        self.order = order
        self.hidden = settings?.agentsHidden ?? []
        self.shown = settings?.agentsShown ?? []
    }
}

/// 命名代理（支持 HTTP / SOCKS5 / SSH 与故障转移组，`savedProxyJSON`）。
struct SavedProxyDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String
    var name: String
    var url: String
    var user: String?
    var hasPass: Bool?
    var hasKey: Bool?
    var hostKey: String?
    var members: [String]?
    var mode: String?
    var using: String?
    var uses: [ProxyUseDTO]?
    /// 服务端 `savedProxyJSON.check`（上次连通性检测结果）。
    var test: ProxyTestResultDTO?

    var isSSH: Bool {
        !isFailoverGroup && url.lowercased().hasPrefix("ssh://")
    }

    var isFailoverGroup: Bool {
        !(members ?? []).isEmpty
    }

    init(
        id: String,
        name: String,
        url: String,
        user: String? = nil,
        hasPass: Bool? = nil,
        hasKey: Bool? = nil,
        hostKey: String? = nil,
        members: [String]? = nil,
        mode: String? = nil,
        using: String? = nil,
        uses: [ProxyUseDTO]? = nil,
        test: ProxyTestResultDTO? = nil
    ) {
        self.id = id
        self.name = name
        self.url = url
        self.user = user
        self.hasPass = hasPass
        self.hasKey = hasKey
        self.hostKey = hostKey
        self.members = members
        self.mode = mode
        self.using = using
        self.uses = uses
        self.test = test
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawURL = (try? container.decodeIfPresent(String.self, forKey: .url)) ?? ""
        let rawName = (try? container.decodeIfPresent(String.self, forKey: .name)) ?? ""
        let rawID = (try? container.decodeIfPresent(String.self, forKey: .id)) ?? ""

        self.url = rawURL
        self.name = rawName.isEmpty ? (rawID.isEmpty ? rawURL : rawID) : rawName
        self.id = rawID.isEmpty ? (self.name.isEmpty ? UUID().uuidString : self.name) : rawID
        self.user = try? container.decodeIfPresent(String.self, forKey: .user)
        self.hasPass = try? container.decodeIfPresent(Bool.self, forKey: .hasPass)
        self.hasKey = try? container.decodeIfPresent(Bool.self, forKey: .hasKey)
        self.hostKey = try? container.decodeIfPresent(String.self, forKey: .hostKey)
        self.members = try? container.decodeIfPresent([String].self, forKey: .members)
        self.mode = try? container.decodeIfPresent(String.self, forKey: .mode)
        self.using = try? container.decodeIfPresent(String.self, forKey: .using)
        self.uses = try? container.decodeIfPresent([ProxyUseDTO].self, forKey: .uses)
        self.test = try? container.decodeIfPresent(ProxyTestResultDTO.self, forKey: .test)
    }

    enum CodingKeys: String, CodingKey {
        case id, name, url, user, hasPass, hasKey, hostKey, members, mode, using, uses
        case test = "check"
    }
}

extension SettingsDTO {
    func value(for key: String) -> String? {
        switch key {
        case "theme": return theme
        case "lang": return lang
        case "currency": return currency
        case "contrast": return contrast
        case "timeZone": return timeZone
        case "tray": return tray
        case "sessionTerminal": return sessionTerminal
        case "imageResolution": return imageResolution
        case "updateChannel": return updateChannel
        case "whatsNew": return whatsNew
        case "syncProxy": return syncProxy
        case "retryCodes": return retryCodes
        case "passCodes": return passCodes
        case "codexImages": return codexImages
        case "codexDaybreak": return codexDaybreak
        case "groupDraftEffort": return groupDraftEffort
        case "fallbackFont": return fallbackFont
        default: return nil
        }
    }

    func intValue(for key: String) -> Int? {
        switch key {
        case "textSize": return textSize
        case "dayStart": return dayStart
        case "updateEvery": return updateEvery
        case "quotaEvery": return quotaEvery
        case "retryCount": return retryCount
        case "keepHeldAfter": return keepHeldAfter
        default: return nil
        }
    }

    func boolValue(for key: String) -> Bool? {
        switch key {
        case "lan": return lan
        case "gatewayConversations": return gatewayConversations
        case "redact": return redact
        case "redactPersonal": return redactPersonal
        case "redactModel": return redactModel
        case "redactShape": return redactShape
        case "redactWordsAnyCase": return redactWordsAnyCase
        case "quotaLeft": return quotaLeft
        case "chineseUnits": return chineseUnits
        case "inUncached": return inUncached
        case "noGroupTokens": return noGroupTokens
        case "noNameLinks": return noNameLinks
        case "openInTray": return openInTray
        case "hideRequestText": return hideRequestText
        case "showRequestText": return showRequestText
        case "redactImagesOff": return redactImagesOff
        case "redactImagesStrict": return redactImagesStrict
        case "imageReaderSystem": return imageReaderSystem
        case "skillCheckOff": return skillCheckOff
        case "maskingOff": return maskingOff
        case "redactNewGroups": return redactNewGroups
        case "tunnels": return tunnels
        case "localKey": return localKey
        case "translateOK": return translateOK
        case "orcaCodexAsTUI": return orcaCodexAsTUI
        case "claudeCodeNoDownload": return claudeCodeNoDownload
        case "gatewayKeysUsageHidden": return gatewayKeysUsageHidden
        case "agentTelemetryOff": return agentTelemetryOff
        case "claudeCache": return claudeCacheEnabled
        case "claudeAttribution": return claudeAttributionOff.map { !$0 }
        case "claudeNoExtraUsage": return claudeNoExtraUsage
        case "claudeRegionHold": return claudeRegionHold
        case "fullContext": return fullContext
        case "codexAgentsV1": return codexAgentsV1
        case "bareModelIDs": return bareModelIDs
        case "keepAwake": return awake
        default: return nil
        }
    }
}

struct ProxyUseDTO: Codable, Sendable, Hashable {
    var whereUsed: String?
    var provider: String?
    var account: String?
    var shown: String?
    var model: String?
    var group: String?

    var displayLabel: String? {
        if let group, !group.isEmpty {
            return String(localized: "故障转移组 \(group)")
        }
        if let whereUsed, !whereUsed.isEmpty {
            switch whereUsed {
            case "global": return String(localized: "全局代理")
            case "plugins": return String(localized: "插件下载")
            case "updates": return String(localized: "更新检查")
            default: return whereUsed
            }
        }
        if let provider, !provider.isEmpty {
            let acc = (shown?.isEmpty == false) ? shown : account
            if let acc, !acc.isEmpty {
                return "\(provider) (\(acc))"
            }
            if let model, !model.isEmpty {
                return "\(provider)/\(model)"
            }
            return provider
        }
        return (shown?.isEmpty == false ? shown : account)?.isEmpty == false ? (shown ?? account) : nil
    }

    enum CodingKeys: String, CodingKey {
        case whereUsed = "where"
        case provider, account, shown, model, group
    }
}

struct ProxyTestResultDTO: Codable, Sendable, Hashable {
    var ok: Bool
    var ms: Int64?
    var ip: String?
    var loc: String?
    var error: String?
    var why: String?
    var addr: String?
    var was: String?
    var now: String?
    var at: Int64?
}

/// `GET /api/update`：服务器 magpie 的更新状态与频道信息（对齐 upstream `updateJSON`）。
struct UpdateStatusDTO: Codable, Sendable, Hashable {
    var state: String?
    var current: String?
    var latest: String?
    var channel: String?
    var newest: String?
    var ahead: Bool?
    var passedBy: String?
    var run: Int64?
    var stuck: String?
    var retry: Bool?
    var error: String?
    var notes: String?
    var url: String?
    var image: String?
    var done: Int64?
    var total: Int64?

    var hasUpdate: Bool {
        state == "available" || state == "found" || state == "ready" || state == "downloading"
    }
}

/// 官方 Settings › Observability（OTLP 导出）配置。
struct OtelSettingsDTO: Codable, Sendable, Hashable {
    var enabled: Bool?
    var endpoint: String?
    var headers: [String: String]?
    var metrics: Bool?
    var sessions: Bool?
    var bodies: Bool?
    var bodiesWhole: Bool?

    init(
        enabled: Bool? = nil,
        endpoint: String? = nil,
        headers: [String: String]? = nil,
        metrics: Bool? = nil,
        sessions: Bool? = nil,
        bodies: Bool? = nil,
        bodiesWhole: Bool? = nil
    ) {
        self.enabled = enabled
        self.endpoint = endpoint
        self.headers = headers
        self.metrics = metrics
        self.sessions = sessions
        self.bodies = bodies
        self.bodiesWhole = bodiesWhole
    }
}

/// Agent 独立的长对话窗口与压缩阈值（`settings.AgentCompact`）。
struct AgentCompactDTO: Codable, Sendable, Hashable {
    var at: Int?
    var full: Bool?
    var defaultWindow: Bool?

    enum CodingKeys: String, CodingKey {
        case at, full
        case defaultWindow = "default"
    }
}

/// 未知调用方的自定义展示名称与图标（`settings.ClientLook`）。
struct ClientLookDTO: Codable, Sendable, Hashable {
    var name: String
    var icon: String?
}

/// `POST /api/backup/export` 的返回：服务器 Downloads 里的备份文件。
struct BackupExportResultDTO: Codable, Sendable {
    var path: String?
    var providers: Int?
    var profiles: Int?
    var agents: Int?
    var library: Bool?
    var signIns: Int?
    /// 仅支持单机登录、留在原机未写入文件的订阅名称列表。
    var signInsStay: [String]?
    /// 勾选“迁移单机登录”后已迁入备份文件（并从原机移除）的订阅名称列表。
    var signInsMoved: [String]?
    var usage: Int?
    var agentFiles: Int?
    /// 因来自本地目录或单文件、未被写入备份的插件名称。
    var pluginsLeft: [String]?
}

/// `POST /api/backup/look` 的响应：预览导入该备份将新安装的插件列表。
struct BackupLookResultDTO: Codable, Sendable, Hashable {
    var plugins: [String]?
}

/// `POST /api/backup/import` 里的登录恢复摘要（`provider.SignInsResult`）。
struct BackupSignInsResultDTO: Codable, Sendable, Hashable {
    var added: Int?
    var updated: Int?
    var kept: Int?
    var codex: Bool?
    var stay: [String]?

    enum CodingKeys: String, CodingKey {
        case added, updated, kept, codex, stay
        case Added, Updated, Kept, Codex, Stay
    }

    init(added: Int? = nil, updated: Int? = nil, kept: Int? = nil, codex: Bool? = nil, stay: [String]? = nil) {
        self.added = added
        self.updated = updated
        self.kept = kept
        self.codex = codex
        self.stay = stay
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.added = (try? c.decodeIfPresent(Int.self, forKey: .added)) ?? (try? c.decodeIfPresent(Int.self, forKey: .Added))
        self.updated = (try? c.decodeIfPresent(Int.self, forKey: .updated)) ?? (try? c.decodeIfPresent(Int.self, forKey: .Updated))
        self.kept = (try? c.decodeIfPresent(Int.self, forKey: .kept)) ?? (try? c.decodeIfPresent(Int.self, forKey: .Kept))
        self.codex = (try? c.decodeIfPresent(Bool.self, forKey: .codex)) ?? (try? c.decodeIfPresent(Bool.self, forKey: .Codex))
        self.stay = (try? c.decodeIfPresent([String].self, forKey: .stay)) ?? (try? c.decodeIfPresent([String].self, forKey: .Stay))
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(added, forKey: .added)
        try c.encodeIfPresent(updated, forKey: .updated)
        try c.encodeIfPresent(kept, forKey: .kept)
        try c.encodeIfPresent(codex, forKey: .codex)
        try c.encodeIfPresent(stay, forKey: .stay)
    }
}

/// `POST /api/backup/import` 的响应摘要（兼容 Go `backup.Result` 的 PascalCase 与 camelCase 键）。
struct BackupImportResultDTO: Codable, Sendable, Hashable {
    var added: Int?
    var replaced: Int?
    var profiles: Int?
    var agents: Int?
    var library: Bool?
    var memory: Bool?
    var usage: Int?
    var signIns: BackupSignInsResultDTO?
    var signInsLocked: Bool?
    var needKey: [String]?
    var signIn: [String]?
    var skipped: [String]?
    /// 本次导入实际安装的插件、安装失败原因、未勾选跳过的插件，以及备份未包含的本地插件。
    var plugins: [String]?
    var pluginErrors: [String: String]?
    var pluginsSkipped: [String]?
    var pluginsLeft: [String]?

    enum CodingKeys: String, CodingKey {
        case added, replaced, profiles, agents, library, memory, usage
        case signIns, signInsLocked, needKey, signIn, skipped
        case plugins, pluginErrors, pluginsSkipped, pluginsLeft
        case Added, Replaced, Profiles, Agents, Library, Memory, Usage
        case SignIns, SignInsLocked, NeedKey, SignIn, Skipped
        case Plugins, PluginErrors, PluginsSkipped, PluginsLeft
    }

    init(
        added: Int? = nil,
        replaced: Int? = nil,
        profiles: Int? = nil,
        agents: Int? = nil,
        library: Bool? = nil,
        memory: Bool? = nil,
        usage: Int? = nil,
        signIns: BackupSignInsResultDTO? = nil,
        signInsLocked: Bool? = nil,
        needKey: [String]? = nil,
        signIn: [String]? = nil,
        skipped: [String]? = nil,
        plugins: [String]? = nil,
        pluginErrors: [String: String]? = nil,
        pluginsSkipped: [String]? = nil,
        pluginsLeft: [String]? = nil
    ) {
        self.added = added
        self.replaced = replaced
        self.profiles = profiles
        self.agents = agents
        self.library = library
        self.memory = memory
        self.usage = usage
        self.signIns = signIns
        self.signInsLocked = signInsLocked
        self.needKey = needKey
        self.signIn = signIn
        self.skipped = skipped
        self.plugins = plugins
        self.pluginErrors = pluginErrors
        self.pluginsSkipped = pluginsSkipped
        self.pluginsLeft = pluginsLeft
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.added = (try? c.decodeIfPresent(Int.self, forKey: .added)) ?? (try? c.decodeIfPresent(Int.self, forKey: .Added))
        self.replaced = (try? c.decodeIfPresent(Int.self, forKey: .replaced)) ?? (try? c.decodeIfPresent(Int.self, forKey: .Replaced))
        self.profiles = (try? c.decodeIfPresent(Int.self, forKey: .profiles)) ?? (try? c.decodeIfPresent(Int.self, forKey: .Profiles))
        self.agents = (try? c.decodeIfPresent(Int.self, forKey: .agents)) ?? (try? c.decodeIfPresent(Int.self, forKey: .Agents))
        self.library = (try? c.decodeIfPresent(Bool.self, forKey: .library)) ?? (try? c.decodeIfPresent(Bool.self, forKey: .Library))
        self.memory = (try? c.decodeIfPresent(Bool.self, forKey: .memory)) ?? (try? c.decodeIfPresent(Bool.self, forKey: .Memory))
        self.usage = (try? c.decodeIfPresent(Int.self, forKey: .usage)) ?? (try? c.decodeIfPresent(Int.self, forKey: .Usage))
        self.signIns = (try? c.decodeIfPresent(BackupSignInsResultDTO.self, forKey: .signIns)) ?? (try? c.decodeIfPresent(BackupSignInsResultDTO.self, forKey: .SignIns))
        self.signInsLocked = (try? c.decodeIfPresent(Bool.self, forKey: .signInsLocked)) ?? (try? c.decodeIfPresent(Bool.self, forKey: .SignInsLocked))
        self.needKey = (try? c.decodeIfPresent([String].self, forKey: .needKey)) ?? (try? c.decodeIfPresent([String].self, forKey: .NeedKey))
        self.signIn = (try? c.decodeIfPresent([String].self, forKey: .signIn)) ?? (try? c.decodeIfPresent([String].self, forKey: .SignIn))
        self.skipped = (try? c.decodeIfPresent([String].self, forKey: .skipped)) ?? (try? c.decodeIfPresent([String].self, forKey: .Skipped))
        self.plugins = (try? c.decodeIfPresent([String].self, forKey: .plugins)) ?? (try? c.decodeIfPresent([String].self, forKey: .Plugins))
        self.pluginErrors = (try? c.decodeIfPresent([String: String].self, forKey: .pluginErrors)) ?? (try? c.decodeIfPresent([String: String].self, forKey: .PluginErrors))
        self.pluginsSkipped = (try? c.decodeIfPresent([String].self, forKey: .pluginsSkipped)) ?? (try? c.decodeIfPresent([String].self, forKey: .PluginsSkipped))
        self.pluginsLeft = (try? c.decodeIfPresent([String].self, forKey: .pluginsLeft)) ?? (try? c.decodeIfPresent([String].self, forKey: .PluginsLeft))
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(added, forKey: .added)
        try c.encodeIfPresent(replaced, forKey: .replaced)
        try c.encodeIfPresent(profiles, forKey: .profiles)
        try c.encodeIfPresent(agents, forKey: .agents)
        try c.encodeIfPresent(library, forKey: .library)
        try c.encodeIfPresent(memory, forKey: .memory)
        try c.encodeIfPresent(usage, forKey: .usage)
        try c.encodeIfPresent(signIns, forKey: .signIns)
        try c.encodeIfPresent(signInsLocked, forKey: .signInsLocked)
        try c.encodeIfPresent(needKey, forKey: .needKey)
        try c.encodeIfPresent(signIn, forKey: .signIn)
        try c.encodeIfPresent(skipped, forKey: .skipped)
        try c.encodeIfPresent(plugins, forKey: .plugins)
        try c.encodeIfPresent(pluginErrors, forKey: .pluginErrors)
        try c.encodeIfPresent(pluginsSkipped, forKey: .pluginsSkipped)
        try c.encodeIfPresent(pluginsLeft, forKey: .pluginsLeft)
    }
}

/// Claude Code 提示词缓存的一个 knob（cache_ttl / subagent_cache_ttl）。
struct ClaudeCacheKnobDTO: Codable, Sendable, Hashable, Identifiable {
    var knob: String?
    var value: String?

    var id: String { knob ?? "knob" }
}

/// mTLS 客户端证书条目（`mtlsCert`）。
struct MTLSCertDTO: Codable, Sendable, Identifiable, Hashable {
    var name: String
    var serial: String
    var expires: String?

    var id: String { serial }
}

/// `GET/POST /api/settings/https` 响应体。
struct HTTPSStateDTO: Codable, Sendable, Hashable {
    var on: Bool
    var served: Bool
    var files: Bool?
    var mtls: Bool?
    var cert: HTTPSCertInfoDTO?
    var certError: String?
    var ca: String?
    var caURLs: [String]?
    var saved: String?
}

struct HTTPSCertInfoDTO: Codable, Sendable, Hashable {
    var from: String?
    var subject: String?
    var issuer: String?
    var dns: [String]?
    var ips: [String]?
    var expires: String?
    var fingerprint: String?
}

/// `GET/POST /api/privacy-model` 响应体。
struct PrivacyModelStateDTO: Codable, Sendable, Hashable {
    var on: Bool
    var chosen: Bool?
    var id: String?
    var name: String?
    var installed: Bool?
    var downloading: Bool?
    var progress: Double?
    var supported: Bool?
    var ready: Bool?
    var failed: String?
    var folder: String?
    var folderSet: Bool?
    var runOn: String?
    var devices: [PrivacyDeviceDTO]?
    var listing: Bool?
    var minScore: Double?
    var defaultScore: Double?
    var models: [PrivacyModelItemDTO]?
}

struct PrivacyModelItemDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String
    var name: String?
    var size: String?
    var installed: Bool?
    var downloading: Bool?
    var progress: Double?
    var supported: Bool?
    var ready: Bool?
    var failed: String?

    var displayName: String { (name?.isEmpty == false ? name! : id) }
}

/// `GET/POST /api/remote` 响应体。
struct RemoteServerConfigDTO: Codable, Sendable, Hashable {
    var url: String?
    var hasKey: Bool?
}

/// `GET /api/passkeys` 响应体。
struct PasskeysResponseDTO: Codable, Sendable, Hashable {
    var passkeys: [PasskeyItemDTO]?
    var supported: Bool?
    var error: String?
}

struct PasskeyItemDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String
    var name: String
    var origin: String?
    var created: String?
    var used: String?
}

/// `POST /api/settings/archive` 响应体（`archiveJSON`）。
struct ArchiveStateDTO: Codable, Sendable, Hashable {
    var on: Bool
    var bucket: String?
    var folder: String?
    var cap: Int64?
    var error: String?
}

/// `GET /api/archive` 响应体（`archivePreview`）。
struct ArchivePreviewDTO: Codable, Sendable, Hashable {
    var id: String?
    var request: ArchivePartDTO?
    var response: ArchivePartDTO?
    var bytes: Int64?
    var large: Bool?
}

struct ArchivePartDTO: Codable, Sendable, Hashable {
    var method: String?
    var url: String?
    var status: Int?
    var headers: [String: String]?
    var body: String?
    var size: Int64?
    var truncated: Bool?
    var omitted: Bool?
}

/// `GET /api/notices` 响应体（第三方开源许可声明）。
struct NoticesResponseDTO: Codable, Sendable, Hashable {
    var text: String
}

/// 隐私规则插件向「隐私与安全」注入的分组开关（`privacyGroupJSON`）。
struct PrivacyRuleGroupDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String
    var name: String
    var summary: String?
    var error: String?
    var categories: [PrivacyRuleCategoryDTO]?
}

struct PrivacyRuleCategoryDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String
    var name: String
    var summary: String?
    var on: Bool
}

/// `GET/POST /api/image-reader` 本地 OCR 阅读器状态（`imageReaderJSON`）。
struct ImageReaderStateDTO: Codable, Sendable, Hashable {
    var on: Bool?
    var model: String?
    var name: String?
    var size: String?
    var installed: Bool?
    var downloading: Bool?
    var progress: Double?
    var error: String?
    var reader: String?
    var system: String?
    var models: [PrivacyModelItemDTO]?
}

/// `GET /api/ram` 服务端内存占用明细（`ramuse.Use`）。
struct RamUsageDTO: Codable, Sendable, Hashable {
    var total: Int64?
    var parts: [RamUsagePartDTO]?
    var heap: Int64?
    var uses: [RamUsagePartDTO]?
}

struct RamUsagePartDTO: Codable, Sendable, Identifiable, Hashable {
    var kind: String
    var name: String?
    var bytes: Int64
    var count: Int?

    var id: String { "\(kind)|\(name ?? "")" }
}

/// 桌面端 Skydive 偏好（仅 DTO 兼容，iOS 不提供 Skydive UI）。
struct SkydivePrefsDTO: Codable, Sendable, Hashable {
    var model: String?
    var account: String?
    var speed: String?
    var display: UInt32?
    var instructions: String?
    var folder: String?
    var seeComposer: Bool?
    var shortcut: String?
}

/// Codex 后台与常规压缩触发点（`agent.CodexAsyncPoints`）。
struct CodexAsyncPointsDTO: Codable, Sendable, Hashable {
    var model: String?
    var async: Int?
    var normal: Int?
    var late: Bool?
    var use: Int?
    var small: Int?
    var smallAt: Int?
    var own: String?
}

/// 泛型宽容包装器，用于安全吞掉任意类型的未知数组元素
private struct AnyCodableWrapper: Codable, Sendable {
    init(from decoder: Decoder) throws {}
    func encode(to encoder: Encoder) throws {}
}
