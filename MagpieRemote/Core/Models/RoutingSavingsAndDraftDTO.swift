import Foundation

// MARK: - 路由组节省汇总与明细分账（GET /api/groups/saved & /api/groups/saved/proof）

struct RoutingSavedDTO: Codable, Sendable, Hashable {
    var period: String
    var cost: Double
    var alone: Double
    var calls: Int
    var unpriced: Int?
    var groups: [GroupSavedItemDTO]
    var days: [DaySavedDTO]

    var saved: Double { max(0, alone - cost) }

    var savingsRatio: Double {
        guard alone > 0 else { return 0 }
        return max(0, min(1, saved / alone))
    }

    init(
        period: String = "30d",
        cost: Double = 0,
        alone: Double = 0,
        calls: Int = 0,
        unpriced: Int? = nil,
        groups: [GroupSavedItemDTO] = [],
        days: [DaySavedDTO] = []
    ) {
        self.period = period
        self.cost = cost
        self.alone = alone
        self.calls = calls
        self.unpriced = unpriced
        self.groups = groups
        self.days = days
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.period = (try? c.decode(String.self, forKey: .period)) ?? "30d"
        self.cost = (try? c.decode(Double.self, forKey: .cost)) ?? 0
        self.alone = (try? c.decode(Double.self, forKey: .alone)) ?? 0
        self.calls = (try? c.decode(Int.self, forKey: .calls)) ?? 0
        self.unpriced = try? c.decodeIfPresent(Int.self, forKey: .unpriced)
        self.groups = (try? c.decode([GroupSavedItemDTO].self, forKey: .groups)) ?? []
        self.days = (try? c.decode([DaySavedDTO].self, forKey: .days)) ?? []
    }
}

struct GroupSavedItemDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String
    var name: String
    var cost: Double
    var alone: Double
    var member: String
    var calls: Int
    var unpriced: Int?
    /// 对应 `days` 顺序，每日 `[cost, alone]`。
    var daily: [[Double]]?

    var saved: Double { max(0, alone - cost) }
    var displayName: String { name.isEmpty ? id : name }
}

struct DaySavedDTO: Codable, Sendable, Identifiable, Hashable {
    var day: String
    var cost: Double
    var alone: Double

    var id: String { day }
    var saved: Double { max(0, alone - cost) }
}

struct SavedProofDTO: Codable, Sendable, Hashable {
    var id: String
    var name: String
    var period: String
    var cost: Double
    var alone: Double
    var member: String
    var calls: Int
    var unpriced: Int?
    var memberName: String?
    var memberProvider: String?
    var price: ProofPriceDTO?
    var members: [ProofMemberDTO]
    var recent: [ProofCallDTO]

    var saved: Double { max(0, alone - cost) }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(String.self, forKey: .id)) ?? ""
        self.name = (try? c.decode(String.self, forKey: .name)) ?? ""
        self.period = (try? c.decode(String.self, forKey: .period)) ?? "30d"
        self.cost = (try? c.decode(Double.self, forKey: .cost)) ?? 0
        self.alone = (try? c.decode(Double.self, forKey: .alone)) ?? 0
        self.member = (try? c.decode(String.self, forKey: .member)) ?? ""
        self.calls = (try? c.decode(Int.self, forKey: .calls)) ?? 0
        self.unpriced = try? c.decodeIfPresent(Int.self, forKey: .unpriced)
        self.memberName = try? c.decodeIfPresent(String.self, forKey: .memberName)
        self.memberProvider = try? c.decodeIfPresent(String.self, forKey: .memberProvider)
        self.price = try? c.decodeIfPresent(ProofPriceDTO.self, forKey: .price)
        self.members = (try? c.decode([ProofMemberDTO].self, forKey: .members)) ?? []
        self.recent = (try? c.decode([ProofCallDTO].self, forKey: .recent)) ?? []
    }
}

struct ProofPriceDTO: Codable, Sendable, Hashable {
    var input: Double
    var output: Double
    var cacheRead: Double
    var cacheWrite: Double
    var cacheWrite1h: Double?

    enum CodingKeys: String, CodingKey {
        case input, output
        case cacheRead = "cache_read"
        case cacheWrite = "cache_write"
        case cacheWrite1h = "cache_write_1h"
    }
}

struct ProofMemberDTO: Codable, Sendable, Identifiable, Hashable {
    var member: String
    var name: String?
    var provider: String?
    var calls: Int
    var unpriced: Int?
    var inputTokens: Int
    var outputTokens: Int
    var cacheRead: Int
    var cacheWrite: Int
    var cacheWrite1h: Int?
    var cost: Double
    var alone: Double
    var price: ProofPriceDTO?

    var id: String { member }
    var saved: Double { max(0, alone - cost) }
    var displayName: String { (name?.isEmpty == false ? name! : member) }

    enum CodingKeys: String, CodingKey {
        case member, name, provider, calls, unpriced
        case inputTokens = "in"
        case outputTokens = "out"
        case cacheRead = "cache_read"
        case cacheWrite = "cache_write"
        case cacheWrite1h = "cache_write_1h"
        case cost, alone, price
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.member = (try? c.decode(String.self, forKey: .member)) ?? ""
        self.name = try? c.decodeIfPresent(String.self, forKey: .name)
        self.provider = try? c.decodeIfPresent(String.self, forKey: .provider)
        self.calls = (try? c.decode(Int.self, forKey: .calls)) ?? 0
        self.unpriced = try? c.decodeIfPresent(Int.self, forKey: .unpriced)
        self.inputTokens = (try? c.decode(Int.self, forKey: .inputTokens)) ?? 0
        self.outputTokens = (try? c.decode(Int.self, forKey: .outputTokens)) ?? 0
        self.cacheRead = (try? c.decode(Int.self, forKey: .cacheRead)) ?? 0
        self.cacheWrite = (try? c.decode(Int.self, forKey: .cacheWrite)) ?? 0
        self.cacheWrite1h = try? c.decodeIfPresent(Int.self, forKey: .cacheWrite1h)
        self.cost = (try? c.decode(Double.self, forKey: .cost)) ?? 0
        self.alone = (try? c.decode(Double.self, forKey: .alone)) ?? 0
        self.price = try? c.decodeIfPresent(ProofPriceDTO.self, forKey: .price)
    }
}

struct ProofCallDTO: Codable, Sendable, Identifiable, Hashable {
    var time: String?
    var agent: String?
    var member: String?
    var name: String?
    var inputTokens: Int?
    var outputTokens: Int?
    var cacheRead: Int?
    var cacheWrite: Int?
    var cacheWrite1h: Int?
    var priced: Bool?
    var cost: Double?
    var alone: Double?

    var id: String { "\(time ?? "")|\(member ?? "")|\(inputTokens ?? 0)|\(outputTokens ?? 0)" }
    var saved: Double { max(0, (alone ?? 0) - (cost ?? 0)) }

    enum CodingKeys: String, CodingKey {
        case time, agent, member, name
        case inputTokens = "in"
        case outputTokens = "out"
        case cacheRead = "cache_read"
        case cacheWrite = "cache_write"
        case cacheWrite1h = "cache_write_1h"
        case priced
        case cost, alone
    }
}

// MARK: - 路由组 14 天 Token 用量图表（GET /api/usage/groups）

struct GroupTokensResponseDTO: Codable, Sendable, Hashable {
    var days: [String]
    var groups: [String: [Int64]]

    init(days: [String] = [], groups: [String: [Int64]] = [:]) {
        self.days = days
        self.groups = groups
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.days = (try? c.decode([String].self, forKey: .days)) ?? []
        self.groups = (try? c.decode([String: [Int64]].self, forKey: .groups)) ?? [:]
    }

    func last7DaysTotal(for groupID: String) -> Int64 {
        guard let series = groups[groupID], !series.isEmpty else { return 0 }
        return series.suffix(7).reduce(0, +)
    }
}

// MARK: - 智能创建 / 智能编辑路由组（POST/GET /api/groups/draft）

struct GroupDraftRequest: Encodable, Sendable {
    var prompt: String
    var lang: String?
    var current: GroupSaveRequest?
    var job: String?
}

struct GroupDraftReplyDTO: Decodable, Sendable {
    var group: GroupDTO?
    var note: String?
    var roles: [String: String]?
    var unmet: [String]?
    var model: String?
    var picked: String?
    var auto: String?
    var missing: Bool?
}

struct GroupDraftStepDTO: Decodable, Sendable {
    var model: String?
    var tryCount: Int?

    enum CodingKeys: String, CodingKey {
        case model
        case tryCount = "try"
    }
}

// MARK: - 路由组近 7 日历史请求回放（POST /api/groups/replay）

struct GroupReplayRequest: Encodable, Sendable {
    var group: GroupSaveRequest
    var of: String?
}

struct GroupReplayResultDTO: Codable, Sendable, Hashable {
    var requests: Int
    var scope: String?
    var members: [GroupReplayCountDTO]
    var fallback: Int?
    var fallbackTo: String?
    var routing: String?
    var unsure: Int?
    var paused: Int?
    var rows: [GroupReplayRowDTO]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.requests = (try? c.decode(Int.self, forKey: .requests)) ?? 0
        self.scope = try? c.decodeIfPresent(String.self, forKey: .scope)
        self.members = (try? c.decode([GroupReplayCountDTO].self, forKey: .members)) ?? []
        self.fallback = try? c.decodeIfPresent(Int.self, forKey: .fallback)
        self.fallbackTo = try? c.decodeIfPresent(String.self, forKey: .fallbackTo)
        self.routing = try? c.decodeIfPresent(String.self, forKey: .routing)
        self.unsure = try? c.decodeIfPresent(Int.self, forKey: .unsure)
        self.paused = try? c.decodeIfPresent(Int.self, forKey: .paused)
        self.rows = (try? c.decode([GroupReplayRowDTO].self, forKey: .rows)) ?? []
    }
}

struct GroupReplayCountDTO: Codable, Sendable, Identifiable, Hashable {
    var member: String
    var n: Int
    var id: String { member }
}

struct GroupReplayRowDTO: Codable, Sendable, Identifiable, Hashable {
    var time: String?
    var agent: String?
    var tokens: Int?
    var images: Bool?
    var effort: String?
    var compact: Bool?
    var sub: Bool?
    var rule: Int?
    var use: String?
    var named: String?
    var held: Bool?
    var grown: Bool?
    var small: [String]?
    var unsure: String?
    var intents: [String]?
    var by: String?
    var said: Bool?
    var paused: Bool?

    var id: String { "\(time ?? "")|\(agent ?? "")|\(tokens ?? 0)|\(use ?? "")|\(rule ?? 0)" }
}

// MARK: - 路由组版本历史与回滚（POST /api/groups/history & /api/groups/restore）

struct GroupHistoryResponseDTO: Codable, Sendable {
    var versions: [GroupVersionDTO]

    init(versions: [GroupVersionDTO] = []) {
        self.versions = versions
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.versions = (try? c.decode([GroupVersionDTO].self, forKey: .versions)) ?? []
    }
}

struct GroupVersionDTO: Codable, Sendable, Identifiable, Hashable {
    var v: Int
    var at: String?
    var kind: String
    var from: Int?
    var group: GroupDTO

    var id: Int { v }

    var kindLabel: String {
        switch kind {
        case "created": return String(localized: "新建")
        case "changed": return String(localized: "修改")
        case "renamed": return String(localized: "重命名")
        case "restored": return from.map { String(localized: "回滚自 v\($0)") } ?? String(localized: "已回滚")
        case "before": return String(localized: "初始快照")
        case "removed": return String(localized: "已删除")
        default: return kind
        }
    }
}

// MARK: - 路由组实时试算预览（POST /api/groups/plan）

struct GroupPlanRequest: Encodable, Sendable {
    var group: GroupSaveRequest
}

struct GroupPlanDTO: Codable, Sendable, Hashable {
    var routing: String
    var depends: String?
    var rows: [GroupPlanRowDTO]
    var out: [GroupPlanRowDTO]?

    init(routing: String = "", depends: String? = nil, rows: [GroupPlanRowDTO] = [], out: [GroupPlanRowDTO]? = nil) {
        self.routing = routing
        self.depends = depends
        self.rows = rows
        self.out = out
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.routing = (try? c.decodeIfPresent(String.self, forKey: .routing)) ?? ""
        self.depends = try? c.decodeIfPresent(String.self, forKey: .depends)
        self.rows = (try? c.decodeIfPresent([GroupPlanRowDTO].self, forKey: .rows)) ?? []
        self.out = try? c.decodeIfPresent([GroupPlanRowDTO].self, forKey: .out)
    }
}

struct GroupPlanSeatPriceDTO: Codable, Sendable, Hashable {
    var input: Double?
    var output: Double?
}

struct GroupPlanRestDTO: Codable, Sendable, Hashable {
    var until: String?
    var why: String?
}

struct GroupPlanRowDTO: Codable, Sendable, Identifiable, Hashable {
    var rawID: String?
    var provider: String?
    var name: String?
    var icon: String?
    var who: String?
    var user: String?
    var kind: String?
    var model: String?
    var fixed: String?
    var fast: Bool?
    var ultra: Bool?
    var routing: String?
    var known: Bool?
    var used: Double?
    var amount: Double?
    var limit: Double?
    var unit: String?
    var balance: Double?
    var renews: [String]?
    var pace: Double?
    var due: String?
    var tokens: Double?
    var free: Bool?
    var expires: String?
    var lateTtft: Double?
    var lateTps: Double?
    var price: GroupPlanSeatPriceDTO?
    var context: Int?
    var turn: Bool?
    var rest: GroupPlanRestDTO?
    var capped: Int?
    var pastCap: Bool?
    var budget: Bool?
    var budgetTokens: Double?
    var tokensUsed: Double?
    var tokensFlight: Double?
    var spendCap: Double?
    var spendAmount: Double?
    var spendCur: String?
    var spendRate: Double?
    var spent: Double?
    var spendFlight: Double?
    var spendPeriod: String?
    var spendUnread: Bool?
    var capBack: String?
    var noCredits: Bool?
    var unread: String?
    var member: String?
    var share: Double?
    var paused: Bool?

    var id: String {
        "\(member ?? "")|\(provider ?? "")|\(who ?? "")|\(model ?? "")|\(rawID ?? "")"
    }

    var displayProvider: String {
        (name?.isEmpty == false) ? name! : (provider ?? "—")
    }

    var displaySeat: String {
        if let user, !user.isEmpty { return user }
        if let who, !who.isEmpty { return who }
        return model ?? member ?? "—"
    }

    /// 上游 `Weighed.Used` / `routes.Seat.Used` 已是 0–100 百分比，直接裁剪，不做 0–1 缩放。
    var percentUsed: Double? {
        used.map { min(max($0, 0.0), 100.0) }
    }

    enum CodingKeys: String, CodingKey {
        case rawID = "id"
        case provider, name, icon, who, user, kind, model, fixed, fast, ultra, routing, known
        case used, amount, limit, unit, balance, renews, pace, due, tokens, free, expires
        case lateTtft, lateTps, price, context, turn, rest, capped, pastCap, noCredits, unread
        case budget, budgetTokens, tokensUsed, tokensFlight
        case spendCap, spendAmount, spendCur, spendRate, spent, spendFlight, spendPeriod, spendUnread, capBack
        case member, share, paused
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.rawID = try? c.decodeIfPresent(String.self, forKey: .rawID)
        self.provider = try? c.decodeIfPresent(String.self, forKey: .provider)
        self.name = try? c.decodeIfPresent(String.self, forKey: .name)
        self.icon = try? c.decodeIfPresent(String.self, forKey: .icon)
        self.who = try? c.decodeIfPresent(String.self, forKey: .who)
        self.user = try? c.decodeIfPresent(String.self, forKey: .user)
        self.kind = try? c.decodeIfPresent(String.self, forKey: .kind)
        self.model = try? c.decodeIfPresent(String.self, forKey: .model)
        self.fixed = try? c.decodeIfPresent(String.self, forKey: .fixed)
        self.fast = try? c.decodeIfPresent(Bool.self, forKey: .fast)
        self.ultra = try? c.decodeIfPresent(Bool.self, forKey: .ultra)
        self.routing = try? c.decodeIfPresent(String.self, forKey: .routing)
        self.known = try? c.decodeIfPresent(Bool.self, forKey: .known)
        self.used = try? c.decodeIfPresent(Double.self, forKey: .used)
        self.amount = try? c.decodeIfPresent(Double.self, forKey: .amount)
        self.limit = try? c.decodeIfPresent(Double.self, forKey: .limit)
        self.unit = try? c.decodeIfPresent(String.self, forKey: .unit)
        self.balance = try? c.decodeIfPresent(Double.self, forKey: .balance)
        self.renews = try? c.decodeIfPresent([String].self, forKey: .renews)
        self.pace = try? c.decodeIfPresent(Double.self, forKey: .pace)
        self.due = try? c.decodeIfPresent(String.self, forKey: .due)
        self.tokens = try? c.decodeIfPresent(Double.self, forKey: .tokens)
        self.free = try? c.decodeIfPresent(Bool.self, forKey: .free)
        self.expires = try? c.decodeIfPresent(String.self, forKey: .expires)
        self.lateTtft = try? c.decodeIfPresent(Double.self, forKey: .lateTtft)
        self.lateTps = try? c.decodeIfPresent(Double.self, forKey: .lateTps)
        self.price = try? c.decodeIfPresent(GroupPlanSeatPriceDTO.self, forKey: .price)
        self.context = try? c.decodeIfPresent(Int.self, forKey: .context)
        self.turn = try? c.decodeIfPresent(Bool.self, forKey: .turn)
        self.rest = try? c.decodeIfPresent(GroupPlanRestDTO.self, forKey: .rest)
        self.capped = try? c.decodeIfPresent(Int.self, forKey: .capped)
        self.pastCap = try? c.decodeIfPresent(Bool.self, forKey: .pastCap)
        self.budget = try? c.decodeIfPresent(Bool.self, forKey: .budget)
        self.budgetTokens = try? c.decodeIfPresent(Double.self, forKey: .budgetTokens)
        self.tokensUsed = try? c.decodeIfPresent(Double.self, forKey: .tokensUsed)
        self.tokensFlight = try? c.decodeIfPresent(Double.self, forKey: .tokensFlight)
        self.spendCap = try? c.decodeIfPresent(Double.self, forKey: .spendCap)
        self.spendAmount = try? c.decodeIfPresent(Double.self, forKey: .spendAmount)
        self.spendCur = try? c.decodeIfPresent(String.self, forKey: .spendCur)
        self.spendRate = try? c.decodeIfPresent(Double.self, forKey: .spendRate)
        self.spent = try? c.decodeIfPresent(Double.self, forKey: .spent)
        self.spendFlight = try? c.decodeIfPresent(Double.self, forKey: .spendFlight)
        self.spendPeriod = try? c.decodeIfPresent(String.self, forKey: .spendPeriod)
        self.spendUnread = try? c.decodeIfPresent(Bool.self, forKey: .spendUnread)
        self.capBack = try? c.decodeIfPresent(String.self, forKey: .capBack)
        self.noCredits = try? c.decodeIfPresent(Bool.self, forKey: .noCredits)
        self.unread = try? c.decodeIfPresent(String.self, forKey: .unread)
        self.member = try? c.decodeIfPresent(String.self, forKey: .member)
        self.share = try? c.decodeIfPresent(Double.self, forKey: .share)
        self.paused = try? c.decodeIfPresent(Bool.self, forKey: .paused)
    }
}
