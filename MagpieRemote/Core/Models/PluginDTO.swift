import Foundation

/// magpie 插件系统响应体 (`GET /api/plugins`)
struct PluginsResponseDTO: Codable, Sendable {
    var plugins: [PluginEntryDTO]
    var bun: Bool?
    var bunVersion: String?
    var mirror: Bool?
    var picker: Bool?
    var registry: PluginRegistryDTO?
    var leftovers: [PluginLeftoverDTO]?
    var jsRoutings: [JSRoutingDTO]?
    /// 各插件当前正在等待响应的 registry/git 主机（`spec -> host`）。
    var waiting: [String: String]?
    var error: String?

    init(
        plugins: [PluginEntryDTO] = [],
        bun: Bool? = nil,
        bunVersion: String? = nil,
        mirror: Bool? = nil,
        picker: Bool? = nil,
        registry: PluginRegistryDTO? = nil,
        leftovers: [PluginLeftoverDTO]? = nil,
        jsRoutings: [JSRoutingDTO]? = nil,
        waiting: [String: String]? = nil,
        error: String? = nil
    ) {
        self.plugins = plugins
        self.bun = bun
        self.bunVersion = bunVersion
        self.mirror = mirror
        self.picker = picker
        self.registry = registry
        self.leftovers = leftovers
        self.jsRoutings = jsRoutings
        self.waiting = waiting
        self.error = error
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.plugins = (try? container.decode([PluginEntryDTO].self, forKey: .plugins)) ?? []
        self.bun = try? container.decodeIfPresent(Bool.self, forKey: .bun)
        self.bunVersion = try? container.decodeIfPresent(String.self, forKey: .bunVersion)
        self.mirror = try? container.decodeIfPresent(Bool.self, forKey: .mirror)
        self.picker = try? container.decodeIfPresent(Bool.self, forKey: .picker)
        self.registry = try? container.decodeIfPresent(PluginRegistryDTO.self, forKey: .registry)
        self.leftovers = try? container.decodeIfPresent([PluginLeftoverDTO].self, forKey: .leftovers)
        self.jsRoutings = try? container.decodeIfPresent([JSRoutingDTO].self, forKey: .jsRoutings)
        self.waiting = try? container.decodeIfPresent([String: String].self, forKey: .waiting)
        self.error = try? container.decodeIfPresent(String.self, forKey: .error)
    }

    enum CodingKeys: String, CodingKey {
        case plugins, bun, bunVersion, mirror, picker, registry, leftovers, jsRoutings, waiting, error
    }
}

/// 残留的未注册依赖包（`plugin.Leftover`）：曾安装失败残留，可通过 `/api/plugins/leftover` 清理。
struct PluginLeftoverDTO: Codable, Sendable, Identifiable, Hashable {
    var name: String
    var spec: String
    var version: String?
    var missing: Bool?

    var id: String { spec.isEmpty ? name : spec }
}

/// npm registry 的来源（`plugin.RegistryInUse`）。
struct PluginRegistryDTO: Codable, Sendable, Hashable {
    var url: String?
    var from: String?
    var envVar: String?
    var path: String?

    enum CodingKeys: String, CodingKey {
        case url, from
        case envVar = "var"
        case path
    }
}

/// 单个扩展插件条目
struct PluginEntryDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String { spec }
    var spec: String
    var name: String?
    var ownName: String?
    var version: String?
    var latest: String?
    var icon: String?
    var error: String?
    var off: Bool?
    var providers: [String]?
    var tools: [PluginToolDTO]?
    /// 插件提供的联网搜索 API 名称列表（仅含搜索工具且无供应商时归类为工具插件，`v0.1.8129`）。
    var searches: [String]?
    var isGateway: Bool?
    var isMiddleware: Bool?
    var isAgent: Bool?
    var isPage: Bool?
    var isPrivacy: Bool?
    var hooks: Bool?
    var readsSkills: Bool?
    var packageName: String?
    var serves: [String]?
    var moved: [String]?
    var commit: String?
    var head: String?
    var named: Bool?
    var gatewayOnly: Bool?
    var middlewareOnly: Bool?
    var inMagpieOnly: Bool?
    /// 自动更新当前实际状态（禁用时为 false）、用户偏好与版本锁定标记。
    var auto: Bool?
    var autoWanted: Bool?
    var pinned: Bool?
    /// 30 天未用 / 未登录提示（`pluginIdleJSON`）。
    var idle: PluginIdleDTO?
    /// 封号风险声明（`risk` / `riskNote`）。
    var risk: Bool?
    var riskNote: String?
    /// 恶意软件安全公告阻断标记（`plugin.Malware`）。
    var malware: PluginMalwareDTO?
    /// 修复已知安全漏洞的最低安全版本；设置后 magpie 在更新前暂停向该插件转发请求。
    var safeFrom: String?
    /// 供应商申请 API Key 的链接（部分订阅插件返回）。
    var keysUrl: String?
    var autoUpdated: PluginUpdatedDTO?
    var clashes: [PluginClashDTO]?
    var panelReads: [String]?
    /// 插件的运行选项（`/api/plugins/options`）。
    var options: JSONValue?
    /// 其包建议的示例选项。
    var optionsExample: JSONValue?

    /// 有可编辑选项（非 middleware/gateway 且已有 options 或示例）。
    var hasEditableOptions: Bool {
        !(isMiddleware ?? false) && !(isGateway ?? false) && (options != nil || optionsExample != nil)
    }

    var displayName: String {
        if let ownName, !ownName.isEmpty { return ownName }
        if let name, !name.isEmpty { return name }
        return spec
    }

    var isOff: Bool { off ?? false }

    /// 是否有可用更新（npm 或 git commit）。
    var hasUpdate: Bool {
        if let version, let latest, !latest.isEmpty, latest != version { return true }
        if let commit, let head, !head.isEmpty, commit != head { return true }
        return false
    }

    enum CodingKeys: String, CodingKey {
        case spec, name, ownName, version, latest, icon, error, off, providers, tools, searches
        case isGateway, isMiddleware, isAgent, isPage, isPrivacy, hooks, readsSkills
        case packageName = "package", serves, moved, commit, head, named
        case gatewayOnly, middlewareOnly, inMagpieOnly, auto, autoWanted, pinned, idle, risk, riskNote, malware, safeFrom, keysUrl
        case autoUpdated, clashes, panelReads
        case options, optionsExample
    }
}

/// 插件 30 天未使用或未登录状态（`pluginIdleJSON`）。
struct PluginIdleDTO: Codable, Sendable, Hashable {
    var reason: String?
    var days: Int?
    var lastUsed: String?
}

/// `GET /api/plugins/scan` 单插件或汇总扫描结果。
struct PluginScanSummaryDTO: Codable, Sendable, Hashable {
    var warns: Int?
    var notes: Int?
    var more: Int?
    var off: Bool?
}

/// 被上游安全公告标记为恶意软件的插件包信息（`plugin.Malware`）。
struct PluginMalwareDTO: Codable, Sendable, Hashable {
    var package: String
    var version: String
    var id: String?
    var url: String?
    var title: String?

    var referenceLabel: String {
        if let id, !id.isEmpty { return id }
        return url ?? ""
    }
}

/// 插件声明的冲突警告（`pluginClashJSON`）。
struct PluginClashDTO: Codable, Sendable, Identifiable, Hashable {
    var kind: String?
    var name: String?
    var other: String?
    var note: String?

    var id: String { "\(kind ?? "")|\(name ?? "")|\(other ?? "")" }
}

/// 插件所暴露的 MCP 工具定义
struct PluginToolDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String { name }
    var name: String
    var description: String?
    var mcp: String?
}

// MARK: - 插件商店
/// `GET /api/plugins/market`：推荐插件 + 已安装状态。
struct PluginMarketResponseDTO: Codable, Sendable {
    var listings: [PluginListingDTO]
    var state: PluginsResponseDTO?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.listings = (try? c.decode([PluginListingDTO].self, forKey: .listings)) ?? []
        self.state = try? c.decodeIfPresent(PluginsResponseDTO.self, forKey: .state)
    }

    enum CodingKeys: String, CodingKey { case listings, state }
}

/// `GET /api/plugins/listings`。
struct PluginListingsResponseDTO: Codable, Sendable {
    var listings: [PluginListingDTO]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.listings = (try? c.decode([PluginListingDTO].self, forKey: .listings)) ?? []
    }

    enum CodingKeys: String, CodingKey { case listings }
}

/// 市场推荐的一个插件（plugin.Listing + npm 信息）。
struct PluginListingDTO: Codable, Sendable, Identifiable {
    var packageName: String
    var name: String
    var icon: String?
    var providers: [String]?
    var community: Bool?
    var replaces: String?
    var kind: String?
    var summary: [String: String]?
    var npm: PluginNPMDTO?
    var homepage: String?
    var stars: Int?
    var risk: Bool?
    var riskNote: String?
    var malware: PluginMalwareDTO?

    var id: String { packageName }

    var displayName: String { name.isEmpty ? packageName : name }

    var summaryText: String {
        if let zh = summary?["zh"], !zh.isEmpty { return zh }
        if let en = summary?["en"], !en.isEmpty { return en }
        if let description = npm?.description, !description.isEmpty { return description }
        return ""
    }

    private static let xingchiRiskNote = String(localized: "星驰官方公告提醒勿通过 magpie 等本地网关接入，协议转换、轮换密钥或省略会话 ID 可能触发自动封号，请使用可承受损失的账号。")

    /// 对齐上游 `riskmark.js` 与 `plugin_risk.go` 的安装前封号风险提示：内置已知插件即使服务端未返回 `risk: true` 也标注风险。
    private static let knownRiskyPackages: [String: String] = [
        "opencode-teleagent-auth": String(localized: "TeleAgent 曾封禁通过插件反代使用的账号，请使用可承受损失的账号。"),
        "@johorion/magpie-teleagent": String(localized: "TeleAgent 曾封禁通过插件反代使用的账号，请使用可承受损失的账号。"),
        "magpie-plugin-freemodel": xingchiRiskNote,
        "magpie-plugin-gateways": xingchiRiskNote,
        "magpie-plugin-juhe": xingchiRiskNote,
        "magpie-plugin-xin-om": xingchiRiskNote,
        "@magpie-community/opencode-agy-cli-auth": String(localized: "Google 可能封禁在其他 Agent 中使用的 Antigravity 账号，请使用可承受损失的账号。"),
        "@magpie-community/opencode-agy-tui-auth": String(localized: "Google 可能封禁在其他 Agent 中使用的 Antigravity 账号，请使用可承受损失的账号。"),
        "@magpie-community/opencode-commandcode-auth": String(localized: "Go 计划通过非公开接口接入，可能被视为违反条款而封号，请使用可承受损失的账号。"),
        "@magpie-community/opencode-factory-auth": String(localized: "Factory 仅向自家 Droid CLI 提供该服务，模拟客户端调用可能触发封号。"),
        "@magpie-community/opencode-mimo-auth": String(localized: "小米仅向自家 MiMo 应用提供该服务，模拟客户端调用可能触发封号。"),
        "@magpie-community/opencode-qoder-auth": String(localized: "Qoder 无公开 API，模拟桌面端签名请求可能被视为第三方调用而封号。"),
        "@magpie-community/opencode-workbuddy-auth": String(localized: "腾讯可能封禁在 WorkBuddy 之外使用的账号，请使用可承受损失的账号。"),
        "@magpie-community/opencode-zcode-auth": String(localized: "智谱可能封禁在 ZCode 应用之外使用的 Start Plan 账号（405 / 3012）。"),
        "@magpie-community/opencode-zed-auth": String(localized: "Zed 仅向自家编辑器提供该模型服务，模拟编辑器请求可能触发封号。")
    ]

    var effectiveRiskNote: String? {
        if packageName.lowercased().contains("xingchi") { return Self.xingchiRiskNote }
        if let known = Self.knownRiskyPackages[packageName] { return known }
        if risk == true {
            if let riskNote, !riskNote.isEmpty { return riskNote }
            return String(localized: "插件作者提示该服务商可能封禁在官方应用外使用的账号。")
        }
        return nil
    }

    var kindLabel: String? {
        switch kind {
        case "middleware": return String(localized: "网关中间件")
        case "agent": return String(localized: "Agent")
        case "tools": return String(localized: "工具")
        case "page": return String(localized: "页面")
        case "privacy": return String(localized: "隐私模型")
        case "hooks": return String(localized: "Hooks")
        default: return nil
        }
    }

    enum CodingKeys: String, CodingKey {
        case packageName = "package", name, icon, providers, community, replaces, kind, summary, npm
        case homepage, stars, risk, riskNote, malware
    }
}

/// npm 对一个包的描述（plugin.NPM）。
struct PluginNPMDTO: Codable, Sendable, Hashable {
    var version: String?
    var description: String?
    var publisher: String?
    var license: String?
    var homepage: String?
    var repository: String?
    var weekly: Int?
    var icon: String?
}

// MARK: - npm 搜索
/// `GET /api/plugins/search?q=`：npm 上匹配的插件包。
struct PluginSearchResponseDTO: Codable, Sendable {
    var hits: [PluginSearchHitDTO]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.hits = (try? c.decode([PluginSearchHitDTO].self, forKey: .hits)) ?? []
    }

    enum CodingKeys: String, CodingKey { case hits }
}

struct PluginSearchHitDTO: Codable, Sendable, Identifiable {
    var packageName: String
    var version: String?
    var description: String?
    var publisher: String?
    var license: String?
    var homepage: String?
    var repository: String?
    var weekly: Int?
    var icon: String?

    var id: String { packageName }

    enum CodingKeys: String, CodingKey {
        case packageName = "package", version, description, publisher, license, homepage, repository, weekly, icon
    }
}

// MARK: - 插件更新
/// `GET /api/plugins/updates`。
struct PluginUpdatesDTO: Codable, Sendable {
    var checked: String?
    var waiting: [PluginWaitingDTO]?
    var updated: [PluginUpdatedDTO]?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.checked = try? c.decodeIfPresent(String.self, forKey: .checked)
        self.waiting = try? c.decodeIfPresent([PluginWaitingDTO].self, forKey: .waiting)
        self.updated = try? c.decodeIfPresent([PluginUpdatedDTO].self, forKey: .updated)
    }

    enum CodingKeys: String, CodingKey { case checked, waiting, updated }
}

struct PluginWaitingDTO: Codable, Sendable, Identifiable, Hashable {
    var spec: String
    var packageName: String
    var version: String?
    var latest: String?
    var git: Bool?

    var id: String { spec }

    enum CodingKeys: String, CodingKey {
        case spec, packageName = "package", version, latest, git
    }
}

struct PluginUpdatedDTO: Codable, Sendable, Identifiable, Hashable {
    var packageName: String
    var from: String?
    var to: String?
    var at: String?

    var id: String { packageName + (at ?? "") }

    enum CodingKeys: String, CodingKey {
        case packageName = "package", from, to, at
    }
}

/// `POST /api/plugins/check` 的回答。
struct PluginCheckResponseDTO: Codable, Sendable {
    var at: String?
    var plugins: PluginUpdatesDTO?
    var state: PluginsResponseDTO?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.at = try? c.decodeIfPresent(String.self, forKey: .at)
        self.plugins = try? c.decodeIfPresent(PluginUpdatesDTO.self, forKey: .plugins)
        self.state = try? c.decodeIfPresent(PluginsResponseDTO.self, forKey: .state)
    }

    enum CodingKeys: String, CodingKey { case at, plugins, state }
}

/// 单个插件版本的变更日志条目（`GET /api/plugins/changes`）。
struct PluginChangeDTO: Codable, Sendable, Identifiable, Hashable {
    var version: String
    var date: String?
    var text: String

    var id: String { version }
}

/// `GET /api/plugins/changes?names=...` 的响应。
struct PluginChangesResponseDTO: Codable, Sendable {
    var changes: [String: [PluginChangeDTO]]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.changes = (try? c.decode([String: [PluginChangeDTO]].self, forKey: .changes)) ?? [:]
    }

    enum CodingKeys: String, CodingKey { case changes }
}

/// 内置插件状态（`GET/POST /api/plugins/builtin`）。
struct BuiltinPluginDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String
    var name: String
    var sub: String?
    var about: String?
    var optional: Bool?
    var on: Bool
    var chosen: Bool?
    var state: String?
    var why: String?
    var inUse: Int?
    var use: String?
    var broken: String?
    var searches: [String]?
}

/// 插件社区用户数与点赞数（`GET /api/plugins/counts`）。
struct PluginStatCountDTO: Codable, Sendable, Hashable {
    var users: Int?
    var likes: Int?
}

struct PluginCountsResponseDTO: Codable, Sendable {
    var plugins: [String: PluginStatCountDTO]?
    var servers: [String: PluginStatCountDTO]?
    var liked: [String]?
    var error: String?
}

/// 插件提供的自定义页面（`GET /api/plugin-pages`）。
struct PluginPageDTO: Codable, Sendable, Identifiable, Hashable {
    var spec: String
    var name: String
    var key: String
    var title: String
    var titles: [String: String]?
    var url: String
    var icon: String?
    var replaces: String?
    var reads: [String]?
    var service: String?
    var keepAlive: Bool?
    var hooks: Bool?

    var id: String { key.isEmpty ? spec : key }

    var displayTitle: String {
        PluginPageURLHelper.localizedTitle(titles: titles, fallback: title, name: name)
    }

    func resolvedURL(relativeTo baseURL: URL) -> URL? {
        PluginPageURLHelper.sameOriginURL(from: url, relativeTo: baseURL)
    }

    func framedURL(relativeTo baseURL: URL) -> URL? {
        PluginPageURLHelper.framedURL(from: url, relativeTo: baseURL)
    }
}

/// 插件嵌入到现有页面插槽的面板（`GET /api/plugin-panels`）。
struct PluginPanelDTO: Codable, Sendable, Identifiable, Hashable {
    var spec: String
    var name: String
    var key: String
    var slot: String
    var title: String
    var titles: [String: String]?
    var url: String
    var reads: [String]?
    var providers: [String]?

    var id: String { key.isEmpty ? "\(spec)|\(slot)" : key }

    var displayTitle: String {
        PluginPageURLHelper.localizedTitle(titles: titles, fallback: title, name: name)
    }

    func resolvedURL(relativeTo baseURL: URL) -> URL? {
        PluginPageURLHelper.sameOriginURL(from: url, relativeTo: baseURL)
    }

    func framedURL(relativeTo baseURL: URL) -> URL? {
        PluginPageURLHelper.framedURL(from: url, relativeTo: baseURL)
    }
}

enum PluginPageURLHelper {
    static func localizedTitle(titles: [String: String]?, fallback: String, name: String) -> String {
        if let titles, !titles.isEmpty {
            let preferred = Locale.preferredLanguages.first ?? "en"
            let base = preferred.split(separator: "-").first.map(String.init) ?? preferred
            if let exact = titles[preferred], !exact.isEmpty { return exact }
            if base == "zh", preferred.contains("Hant"), let tw = titles["zh-TW"], !tw.isEmpty { return tw }
            if let lang = titles[base], !lang.isEmpty { return lang }
            if let zh = titles["zh"], !zh.isEmpty { return zh }
        }
        if !fallback.isEmpty { return fallback }
        return name
    }

    static func originString(for baseURL: URL) -> String? {
        guard let comps = URLComponents(url: baseURL, resolvingAgainstBaseURL: false),
              let scheme = comps.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = comps.host?.lowercased(), !host.isEmpty else {
            return nil
        }
        if let port = comps.port {
            let isDefault = (scheme == "http" && port == 80) || (scheme == "https" && port == 443)
            return isDefault ? "\(scheme)://\(host)" : "\(scheme)://\(host):\(port)"
        }
        return "\(scheme)://\(host)"
    }

    /// 仅允许解析到当前连接 `baseURL` 同源的 http(s) 地址，防止跳转到外部来源或携带凭据。
    static func sameOriginURL(from raw: String, relativeTo baseURL: URL) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let resolved = URL(string: trimmed, relativeTo: baseURL)?.absoluteURL,
              let comps = URLComponents(url: resolved, resolvingAgainstBaseURL: false),
              comps.user == nil,
              comps.password == nil,
              let expectedOrigin = originString(for: baseURL),
              let actualOrigin = originString(for: resolved),
              expectedOrigin == actualOrigin else {
            return nil
        }
        return resolved
    }

    /// 附加 `_o=<origin>` 查询参数，匹配上游反代下 CSP 的 `browserOrigin` 校验。
    static func framedURL(from raw: String, relativeTo baseURL: URL) -> URL? {
        guard let resolved = sameOriginURL(from: raw, relativeTo: baseURL),
              let origin = originString(for: baseURL),
              var comps = URLComponents(url: resolved, resolvingAgainstBaseURL: false) else {
            return nil
        }
        var items = comps.queryItems ?? []
        if !items.contains(where: { $0.name == "_o" }) {
            items.append(URLQueryItem(name: "_o", value: origin))
        }
        comps.queryItems = items
        return comps.url
    }

    /// 校验外部链接：仅允许无凭据的 http(s) 且非当前服务端同源地址。
    static func externalURL(from raw: String, excludingOriginOf baseURL: URL) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 4096,
              let url = URL(string: trimmed),
              let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
              comps.user == nil,
              comps.password == nil,
              let scheme = comps.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let targetOrigin = originString(for: url),
              let baseOrigin = originString(for: baseURL),
              targetOrigin != baseOrigin else {
            return nil
        }
        return url
    }
}
