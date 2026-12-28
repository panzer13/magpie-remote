import Foundation

/// 整体用量统计摘要
struct UsageDTO: Codable, Sendable {
    var period: String?
    var since: String?
    var calls: Int?
    var errors: Int?
    var retried: Int?
    var canceled: Int?
    var input: Int?
    var output: Int?
    var cache_read: Int?
    var cache_write: Int?
    var reasoning: Int?
    var cost: Double?
    var unpriced: Int?
    var agents: [UsageGroupDTO]?
    var models: [UsageGroupDTO]?
    var accounts: [UsageGroupDTO]?
    var callerKeys: [UsageGroupDTO]?
    var path: String?

    var totalTokens: Int {
        (input ?? 0) + (output ?? 0) + (cache_read ?? 0)
    }

    func formattedCost(in currency: MagpieCurrency) -> String {
        currency.formatSummary(cost)
    }

    var formattedCost: String {
        formattedCost(in: .usd)
    }

    var formattedCalls: String {
        guard let calls else { return "0" }
        return NumberFormatter.localizedString(from: NSNumber(value: calls), number: .decimal)
    }

    static func formatTokens(_ count: Int) -> String {
        if count >= 1_000_000_000 {
            return String(format: "%.2f B", Double(count) / 1_000_000_000.0)
        } else if count >= 1_000_000 {
            return String(format: "%.2f M", Double(count) / 1_000_000.0)
        } else if count >= 1_000 {
            return String(format: "%.1f K", Double(count) / 1_000.0)
        }
        return "\(count)"
    }
}

/// `GET /api/usage/traffic`：网关累计收发字节与进行中的请求数。
struct UsageTrafficDTO: Codable, Sendable {
    var up: Int64?
    var down: Int64?
    var requests: Int?
}

/// `POST /api/usage/requests/export` 的返回：服务器 Downloads 里的 CSV 路径。
struct UsageExportResultDTO: Codable, Sendable {
    var path: String?
    var rows: Int?
}

/// `POST /api/usage/plugin-action` 的返回。
struct UsagePluginActionResponseDTO: Codable, Sendable {
    var message: String?
    var url: String?
}

/// 配额项详情
struct QuotaItemDTO: Codable, Sendable, Identifiable, Hashable {
    var provider: String
    var name: String
    var user: String?
    var icon: String?
    var balance: String?
    /// 与同账号其他 Key 共享同一余额时，首个展示该余额的卡片名称（`#4413`）。
    var sharedBalance: String?
    /// 可能与其他卡片共享同一账号余额，汇总时不应重复相加（`#4413`）。
    var maybeShared: Bool?
    /// 多个 ChatGPT 账号共享同一个 Workspace 积分池时的首个卡片名称。
    var creditsPool: String?
    var readError: String?
    var windows: [QuotaWindowDTO]?
    var actions: [QuotaActionDTO]?

    /// 同一 Provider 可能有多个账号，账号名必须参与标识，否则 ForEach 会收到重复 ID。
    var id: String { "\(provider)-\(name)-\(user ?? "")" }

    struct QuotaActionDTO: Codable, Sendable, Identifiable, Hashable {
        var id: String
        var label: String
        var confirm: String?
    }

    struct QuotaWindowDTO: Codable, Sendable, Identifiable, Hashable {
        var name: String
        var used: Double?
        var remaining: Double?
        var resetsAt: String?
        var startsAt: String?
        var period: Int64?
        var limit: Double?
        var unit: String?
        var runsOut: Double?
        var runsOutAt: String?
        var display: String?
        var text: Bool?
        var balance: Double?
        var balanceText: String?
        var marker: Double?
        var aside: Bool?
        var credits: Bool?

        var id: String { name }

        /// 钱包/积分型余额窗口（`Balance` 或 `BalanceText` 有值时直接显示余额而非 0% 进度条，c0c382e1）。
        var isWalletWindow: Bool {
            balance != nil || !(balanceText ?? "").isEmpty
        }

        var formattedWalletBalance: String? {
            if let balanceText, !balanceText.isEmpty { return balanceText }
            guard let balance else { return nil }
            let nf = NumberFormatter()
            nf.numberStyle = .decimal
            nf.maximumFractionDigits = abs(balance.rounded() - balance) < 0.005 ? 0 : 2
            let numStr = nf.string(from: NSNumber(value: balance)) ?? String(format: "%.2f", balance)
            if let unit, !unit.isEmpty {
                if unit == "$" || unit == "¥" || unit == "€" {
                    return "\(unit)\(numStr)"
                }
                return "\(numStr) \(unit)"
            }
            return numStr
        }

        /// 上游 `QuotaWindow.Used` 已是 0–100 百分比（部分上游未裁剪，如 `readZhipuPlan`），与 Web 控制台 `to100` 一致，不做 0–1 缩放。
        var percentUsed: Double {
            guard let used else { return 0.0 }
            return min(max(used, 0.0), 100.0)
        }

        var periodLabel: String? {
            guard let period, period > 0 else { return nil }
            if period % 86400 == 0 {
                return "\(period / 86400)d"
            }
            if period % 3600 == 0 {
                return "\(period / 3600)h"
            }
            if period >= 60 {
                return "\(period / 60)m"
            }
            return "\(period)s"
        }
    }
}

// MARK: - Overview 分组
/// `/api/usage` 的 agents / models / accounts / callerKeys 行。
/// upstream `usage.Rates`：2% 步长对数直方图，用于计算中位输出速度（`Totals.Speed`）。
struct UsageRatesDTO: Codable, Sendable, Hashable {
    var s: [String: Int]?
    var f: [String: Int]?

    /// 对齐 upstream `speedHist.median()`（`histStep = 1.02`, `histZero = 400`）。
    static func median(of hist: [String: Int]?) -> Double? {
        guard let hist, !hist.isEmpty else { return nil }
        let bins = hist.compactMap { (k, v) -> (bin: Int, count: Int)? in
            guard let b = Int(k), v > 0 else { return nil }
            return (b, v)
        }.sorted { $0.bin < $1.bin }
        let total = bins.reduce(0) { $0 + $1.count }
        guard total > 0 else { return nil }
        let lo = (total - 1) / 2
        let hi = total / 2
        let histLog = log(1.02)
        var seen = 0
        var sum = 0.0
        var got = 0
        for item in bins {
            let next = seen + item.count
            let val = exp((Double(item.bin) - 400.0 + 0.5) * histLog)
            if lo >= seen && lo < next {
                sum += val
                got += 1
            }
            if hi >= seen && hi < next {
                sum += val
                got += 1
            }
            seen = next
        }
        return got > 0 ? sum / Double(got) : nil
    }
}

struct UsageGroupDTO: Codable, Sendable, Identifiable {
    var rawID: String?
    var name: String?
    var sub: String?
    var icon: String?
    var model: String?
    var provider: String?
    var account: String?
    var callerKeyId: String?
    var calls: Int?
    var input: Int?
    var output: Int?
    var cacheRead: Int?
    var cacheWrite: Int?
    var cost: Double?
    var unpriced: Int?
    var tokens: Int?
    var tps: Double?
    var decodeMs: Int64?
    var decodeOut: Int?
    var decodeN: Int?
    var rates: UsageRatesDTO?
    var last: String?

    var id: String {
        [rawID, name, model, account, callerKeyId, provider]
            .compactMap { $0 }
            .joined(separator: "|")
    }

    var totalTokens: Int {
        tokens ?? ((input ?? 0) + (output ?? 0) + (cacheRead ?? 0) + (cacheWrite ?? 0))
    }

    /// 缓存命中率（`cache_read / (cache_read + input)`）；上游在调用 ≥ 5 次且命中率 < 50% 时标红（dc1b73a9）。
    var cacheHitRate: Double? {
        let read = cacheRead ?? 0
        let inp = input ?? 0
        let sum = read + inp
        guard sum > 0 else { return nil }
        return Double(read) / Double(sum)
    }

    var isLowCacheHit: Bool {
        guard (calls ?? 0) >= 5, let rate = cacheHitRate else { return false }
        return rate < 0.5
    }

    /// 对齐 upstream `usage.Totals.Speed()`：优先使用单条精确值或 2% 直方图中位速度。
    var effectiveTPS: Double? {
        if let tps, tps > 0 { return tps }
        if decodeN == 1, let ms = decodeMs, ms > 0, let out = decodeOut, out > 0 {
            return Double(out) / (Double(ms) / 1000.0)
        }
        if let med = UsageRatesDTO.median(of: rates?.s), med > 0 {
            return med
        }
        if let ms = decodeMs, ms > 0, let out = decodeOut, out > 0 {
            return Double(out) / (Double(ms) / 1000.0)
        }
        return nil
    }

    var displayName: String {
        if let name, !name.isEmpty { return name }
        if let model, !model.isEmpty { return model }
        if let account, !account.isEmpty { return account }
        return rawID ?? "—"
    }

    func formattedCost(in currency: MagpieCurrency) -> String {
        currency.formatDetail(cost)
    }

    var formattedCost: String {
        formattedCost(in: .usd)
    }

    enum CodingKeys: String, CodingKey {
        case rawID = "id"
        case name, sub, icon, model, provider, account, callerKeyId
        case calls, input, output
        case cacheRead = "cache_read"
        case cacheWrite = "cache_write"
        case cost, unpriced, tokens, tps, rates, last
        case decodeMs = "decode_ms"
        case decodeOut = "decode_out"
        case decodeN = "decode_n"
    }
}

// MARK: - Requests 账本
struct UsageModelSpeedDTO: Codable, Sendable, Identifiable, Hashable {
    var model: String
    var name: String?
    var requests: Int?
    var tps: Double?
    var tpsN: Int?
    var ttftMs: Int64?

    var id: String { model }
    var displayName: String { (name?.isEmpty == false) ? name! : model }

    enum CodingKeys: String, CodingKey {
        case model, name, requests, tps
        case tpsN = "tps_n"
        case ttftMs = "ttft_ms"
    }
}

struct UsageProviderSpeedDTO: Codable, Sendable, Identifiable, Hashable {
    var model: String
    var name: String?
    var provider: String
    var providerName: String?
    var icon: String?
    var requests: Int?
    var tps: Double?
    var tpsN: Int?
    var ttftMs: Int64?
    var tries: Int?
    var failed: Int?
    var swapped: Int?

    var id: String { "\(model)|\(provider)" }
    var displayName: String { (name?.isEmpty == false) ? name! : model }
    var displayProvider: String { (providerName?.isEmpty == false) ? providerName! : provider }

    enum CodingKeys: String, CodingKey {
        case model, name, provider
        case providerName = "provider_name"
        case icon, requests, tps
        case tpsN = "tps_n"
        case ttftMs = "ttft_ms"
        case tries, failed, swapped
    }
}

struct UsageToolCallsDTO: Codable, Sendable, Identifiable, Hashable {
    var server: String
    var tool: String
    var calls: Int
    var failed: Int?
    var last: String?
    var perDay: Double?

    var id: String { "\(server)|\(tool)" }

    enum CodingKeys: String, CodingKey {
        case server, tool, calls, failed, last
        case perDay = "per_day"
    }
}

struct UsageLedgerDTO: Codable, Sendable {
    var rows: [UsageLedgerRowDTO]?
    var total: Int?
    var offset: Int?
    var bucket: String?
    var day: String?
    var period: String?
    var calls: Int?
    var input: Int?
    var output: Int?
    var cacheRead: Int?
    var cacheWrite: Int?
    var cost: Double?
    var unpriced: Int?
    var agents: [UsageNamedDTO]?
    var providers: [UsageNamedDTO]?
    var accounts: [UsageAccountDTO]?
    var callerKeys: [UsageGroupDTO]?
    var speeds: [UsageModelSpeedDTO]?
    var providerSpeeds: [UsageProviderSpeedDTO]?
    var tools: [UsageToolCallsDTO]?
    /// 远端 magpie 计算机状态（`#6211`）与会话标签汇总。
    var remotes: [UsageRemoteStateDTO]?
    var labels: [SessionLabelCountDTO]?

    enum CodingKeys: String, CodingKey {
        case rows, total, offset, bucket, day, period
        case calls, input, output
        case cacheRead = "cache_read"
        case cacheWrite = "cache_write"
        case cost, unpriced, agents, providers, accounts, callerKeys
        case speeds
        case providerSpeeds = "provider_speeds"
        case tools, remotes, labels
    }
}

struct UsageRemoteStateDTO: Codable, Sendable, Identifiable, Hashable {
    var provider: String
    var name: String
    var key: String?
    var computer: String?
    var state: String
    var at: String?
    var reading: Bool?

    var id: String { provider }
}

struct UsageLedgerRowDTO: Codable, Sendable, Identifiable {
    var routeId: Int64?
    var time: String?
    var agent: String?
    var agentName: String?
    var icon: String?
    var provider: String?
    var providerName: String?
    var model: String?
    var requested: String?
    /// 实际发往上游厂商的模型 ID（upstream `usage.Record.Wire`）。
    var wire: String?
    var session: String?
    var input: Int?
    var output: Int?
    var cacheRead: Int?
    var cacheWrite: Int?
    var cost: Double?
    var priced: Bool?
    var status: Int?
    var upstreamStatus: Int?
    var usageUnknown: Bool?
    var askedEffort: String?
    var requestType: String?
    var tierSent: String?
    var tierServed: String?
    var error: String?
    var millis: Int64?
    var ttft: Int64?
    var source: String?
    var callerKeyId: String?
    var callerKeyLabel: String?
    var access: String?
    var canceled: Bool?
    var labels: [String]?
    var title: String?

    var id: String {
        "\(routeId ?? 0)-\(time ?? "")-\(model ?? "")-\(input ?? 0)"
    }

    var isError: Bool {
        (!(error ?? "").isEmpty && canceled != true)
            || ((status ?? 0) >= 400 && canceled != true)
    }

    var totalTokens: Int {
        (input ?? 0) + (output ?? 0) + (cacheRead ?? 0) + (cacheWrite ?? 0)
    }

    /// 闪电标数量：1 = Fast / Priority，2 = Ultrafast，0 = 非加速或仅请求未实际发送。
    var fastBoltCount: Int {
        let sent = (tierSent ?? "").lowercased()
        let served = (tierServed ?? "").lowercased()
        if sent == "ultrafast" || served == "ultrafast" { return 2 }
        if sent == "priority" || sent == "fast" || served == "priority" || served == "fast" { return 1 }
        return 0
    }

    var displayAgent: String { agentName ?? agent ?? "—" }

    var displayProvider: String { providerName ?? provider ?? "—" }

    func formattedCost(in currency: MagpieCurrency) -> String {
        currency.formatDetail(cost)
    }

    var formattedCost: String {
        formattedCost(in: .usd)
    }

    enum CodingKeys: String, CodingKey {
        case routeId = "route_id"
        case time = "t"
        case agent, agentName, icon, provider, providerName, model
        case requested = "req"
        case wire
        case session
        case input = "in"
        case output = "out"
        case cacheRead = "cache_read"
        case cacheWrite = "cache_write"
        case cost, priced, status
        case upstreamStatus = "upstream_status"
        case usageUnknown = "usage_unknown"
        case askedEffort = "asked_effort"
        case requestType = "request_type"
        case tierSent = "tier_sent"
        case tierServed = "tier_served"
        case error = "err"
        case millis = "ms"
        case ttft = "ttft_ms"
        case source
        case callerKeyId, callerKeyLabel, access, canceled
        case labels, title
    }
}

/// `GET /api/usage/recap?year=` 年度回顾报告（`usageapi.Recap`）。
struct UsageRecapDTO: Codable, Sendable, Hashable {
    var year: Int?
    var from: String?
    var to: String?
    var years: [Int]?
    var calls: Int?
    var input: Int?
    var output: Int?
    var cacheRead: Int?
    var cacheWrite: Int?
    var reasoning: Int?
    var cost: Double?
    var days: Int?
    var busiest: UsageRecapDayDTO?
    var models: [UsageRecapShareDTO]?
    var agents: [UsageRecapShareDTO]?
    var providers: [UsageRecapShareDTO]?

    var totalTokens: Int {
        (input ?? 0) + (output ?? 0) + (cacheRead ?? 0) + (cacheWrite ?? 0)
    }

    enum CodingKeys: String, CodingKey {
        case year, from, to, years, calls, input, output
        case cacheRead = "cache_read"
        case cacheWrite = "cache_write"
        case reasoning, cost, days, busiest, models, agents, providers
    }
}

struct UsageRecapDayDTO: Codable, Sendable, Hashable {
    var day: String?
    var date: String?
    var calls: Int?
    var tokens: Int?
    var cost: Double?

    var displayDate: String { day ?? date ?? "—" }
}

struct UsageRecapShareDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String?
    var name: String?
    var icon: String?
    var calls: Int?
    var tokens: Int?
    var cost: Double?
    var share: Double?

    var stableID: String { id ?? name ?? UUID().uuidString }
    var displayName: String { (name?.isEmpty == false ? name! : (id ?? "—")) }
}

/// `GET /api/usage/spendcaps` API Key 花费上限与提供商预算卡片（`spendCap`）。
struct SpendCapCardDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String
    var provider: String
    var name: String
    var icon: String?
    var key: String?
    var period: String?
    var amount: Double?
    var currency: String?
    var spent: Double?
    var used: Int64?
    var reset: String?
    var held: Bool?
    var unknown: Bool?

    var ratio: Double {
        guard let amount, amount > 0, let spent else { return 0 }
        return min(max(spent / amount, 0), 1.5)
    }
}

/// `POST /api/warm-all` 的返回：每个账号的一键预热结果。
struct WarmAllResponseDTO: Codable, Sendable {
    var results: [WarmAllResultDTO]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.results = (try? c.decode([WarmAllResultDTO].self, forKey: .results)) ?? []
    }

    enum CodingKeys: String, CodingKey { case results }
}

struct WarmAllResultDTO: Codable, Sendable, Identifiable, Hashable {
    var user: String
    var skip: String?
    var error: String?

    var id: String { user }

    var isWarmed: Bool { (skip ?? "").isEmpty && (error ?? "").isEmpty }
}

struct UsageNamedDTO: Codable, Sendable, Identifiable {
    var id: String
    var name: String?
    var icon: String?

    var displayName: String { (name?.isEmpty == false ? name! : id) }
}

struct UsageAccountDTO: Codable, Sendable, Identifiable {
    var id: String
    var name: String?
    var providers: [String]?

    var displayName: String { (name?.isEmpty == false ? name! : id) }
}

/// `GET /api/usage/quotas/history` 单账号配额历史（upstream `provider.QuotaHistory`）。
struct QuotaHistoryDTO: Codable, Sendable, Identifiable, Hashable {
    var provider: String
    var user: String?
    var lines: [QuotaHistoryLineDTO]?

    var id: String { "\(provider)-\(user ?? "")" }
}

struct QuotaHistoryLineDTO: Codable, Sendable, Identifiable, Hashable {
    var name: String
    var points: [QuotaHistoryPointDTO]?

    var id: String { name }
}

struct QuotaHistoryPointDTO: Codable, Sendable, Hashable {
    var at: String?
    var left: Double?

    /// 上游 `QuotaPoint.Left` 已是 0–100 剩余百分比，直接裁剪，不做 0–1 缩放。
    var percentLeft: Double? {
        left.map { min(max($0, 0.0), 100.0) }
    }
}

// MARK: - Heatmap
struct UsageHeatmapDTO: Codable, Sendable {
    var from: String?
    var to: String?
    var days: [UsageHeatDayDTO]?

    enum CodingKeys: String, CodingKey { case from, to, days }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.from = try? c.decodeIfPresent(String.self, forKey: .from)
        self.to = try? c.decodeIfPresent(String.self, forKey: .to)
        self.days = (try? c.decode([UsageHeatDayDTO].self, forKey: .days)) ?? []
    }
}

struct UsageHeatDayDTO: Codable, Sendable, Identifiable {
    var date: String
    var calls: Int?
    var tokens: Int?
    var cost: Double?
    var unpriced: Int?

    var id: String { date }
}

// MARK: - Context
struct UsageContextDTO: Codable, Sendable {
    var days: Int?
    var agents: [UsageContextAgentDTO]?

    enum CodingKeys: String, CodingKey { case days, agents }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.days = try? c.decodeIfPresent(Int.self, forKey: .days)
        self.agents = (try? c.decode([UsageContextAgentDTO].self, forKey: .agents)) ?? []
    }
}

struct UsageContextAgentDTO: Codable, Sendable, Identifiable {
    var agent: String
    var requests: Int?
    var sessions: Int?
    var errors: Int?
    var calls: Int?
    var median: Int?
    var p90: Int?
    var baseline: Int?
    var window: Int?
    var cache: Double?
    var growth: Int?
    var peakFill: Double?
    var compacts: Int?
    var score: Int?
    var models: [String]?
    var tags: [UsageContextTagDTO]?
    var latestId: Int64?

    var id: String { agent }

    enum CodingKeys: String, CodingKey {
        case agent, requests, sessions, errors, calls, median, p90, baseline, window
        case cache, growth, peakFill, compacts, score, models, tags, latestId
    }
}

struct UsageContextTagDTO: Codable, Sendable, Identifiable, Hashable {
    var key: String
    var tone: String?
    var value: Double?

    var id: String { key + (tone ?? "") }
}


