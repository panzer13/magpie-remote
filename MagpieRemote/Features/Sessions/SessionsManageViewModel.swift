import Foundation
import Observation

/// Sessions › 管理：录制开关、读取来源、按 Agent 删除、回收站恢复。
@Observable
@MainActor
final class SessionsManageViewModel {
    var data: SessionsManageDTO?
    var selectedAgent: String?
    var relocationPreview: ClaudeRelocationResultDTO?
    var relocationCompleted: ClaudeRelocationResultDTO?
    var searchHits: [SessionManageSearchHitDTO] = []
    var searchUnread = false
    var searchOnlyTyped = false
    var isSearching = false
    var pageSize = 500
    var hasMore: Bool { data?.more == true }
    var totalCount: Int { data?.total ?? sessions.count }
    var codexMigrateResult: CodexProviderMigrateResultDTO?
    var isLoading = false
    var isSaving = false
    var errorMessage: String?

    var agents: [SessionManageAgentDTO] { data?.agents ?? [] }
    var canShowAllAgents: Bool { agents.filter { ($0.count ?? 0) > 0 }.count >= 2 }
    var allAgentsTotalCount: Int { agents.reduce(0) { $0 + ($1.count ?? 0) } }
    var sessions: [SessionManageItemDTO] { data?.sessions ?? [] }
    var trash: [SessionTrashDTO] { data?.trash ?? [] }
    var recording: Bool { data?.recording ?? false }
    var reads: SessionReadsDTO? { data?.reads }

    func load(client: MagpieAPIClient, agent: String? = nil, offset: Int = 0, append: Bool = false) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        let target = agent ?? selectedAgent ?? agents.first?.agent
        selectedAgent = target
        var query: [URLQueryItem] = [
            URLQueryItem(name: "limit", value: "\(pageSize)"),
            URLQueryItem(name: "offset", value: "\(offset)"),
            URLQueryItem(name: "effort", value: "0")
        ]
        if let target {
            query.append(URLQueryItem(name: "agent", value: target))
        }
        do {
            let res = try await client.send(.get("/api/sessions/manage", query: query), as: SessionsManageDTO.self)
            if append, var existing = data {
                existing.sessions = (existing.sessions ?? []) + (res.sessions ?? [])
                existing.total = res.total
                existing.more = res.more
                data = existing
            } else {
                data = res
            }
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func loadMore(client: MagpieAPIClient) async {
        guard hasMore, !isLoading else { return }
        await load(client: client, agent: selectedAgent, offset: sessions.count, append: true)
    }

    func setRecording(client: MagpieAPIClient, on: Bool) async {
        await post(client, path: "/api/sessions/recording", body: ["on": on])
    }

    func clearRecording(client: MagpieAPIClient) async {
        await post(client, path: "/api/sessions/recording", body: ["clear": true])
    }

    func setReads(client: MagpieAPIClient, all: Bool, agents: [String]) async {
        await post(client, path: "/api/sessions/reads", body: ["all": all, "agents": agents])
    }

    /// 添加或移除会话自定义标签（`POST /api/sessions/labels`）。
    @discardableResult
    func setLabel(
        client: MagpieAPIClient,
        sessions items: [SessionManageItemDTO],
        label: String,
        on: Bool
    ) async -> Bool {
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !items.isEmpty, !trimmed.isEmpty else { return false }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        struct SessionRef: Encodable { let agent: String; let id: String }
        struct Body: Encodable { let sessions: [SessionRef]; let label: String; let on: Bool }
        struct Response: Decodable { let label: String?; let labels: [SessionLabelCountDTO]? }
        do {
            let refs = items.map { SessionRef(agent: $0.agent ?? selectedAgent ?? "", id: $0.id) }
            let res = try await client.send(
                .post("/api/sessions/labels", body: Body(sessions: refs, label: trimmed, on: on)),
                as: Response.self
            )
            let finalLabel = res.label ?? trimmed
            let keys = Set(items.map(\.selectionKey))
            if var list = data?.sessions {
                for idx in list.indices where keys.contains(list[idx].selectionKey) {
                    var current = (list[idx].labels ?? []).filter { $0 != finalLabel }
                    if on { current.append(finalLabel) }
                    list[idx].labels = current.isEmpty ? nil : current
                }
                data?.sessions = list
            }
            if let updatedLabels = res.labels {
                data?.labels = updatedLabels
            }
            MagpieHaptics.light()
            return true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    func delete(client: MagpieAPIClient, agent: String, ids: [String]) async {
        guard !ids.isEmpty else { return }
        await post(client, path: "/api/sessions/delete", body: ["agent": agent, "ids": ids])
    }

    /// 按 `(agent, id)` 选择键分组删除，兼容「全部」跨 Agent 视图。
    func deleteSelected(client: MagpieAPIClient, keys: [String]) async {
        var grouped: [String: [String]] = [:]
        for key in keys {
            let parts = key.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { continue }
            let agent = parts[0].isEmpty ? (selectedAgent ?? "") : String(parts[0])
            let id = String(parts[1])
            guard !agent.isEmpty, agent != "*", !id.isEmpty else { continue }
            grouped[agent, default: []].append(id)
        }
        for (agent, ids) in grouped {
            await delete(client: client, agent: agent, ids: ids)
        }
        await load(client: client, agent: selectedAgent)
    }

    func purgeAll(client: MagpieAPIClient) async {
        await post(client, path: "/api/sessions/purge", body: ["all": true])
    }

    func purge(client: MagpieAPIClient, keys: [String]) async {
        guard !keys.isEmpty else { return }
        await post(client, path: "/api/sessions/purge", body: ["keys": keys])
    }

    func restore(client: MagpieAPIClient, key: String) async {
        await post(client, path: "/api/sessions/restore", body: ["key": key])
    }

    /// 预览或执行 Claude Code 项目会话路径迁移（`POST /api/sessions/relocate-claude`）。
    /// `token == nil` 时只做安全预览；传入预览返回的 `token` 则正式执行迁移并自动生成备份。
    func relocateClaude(
        client: MagpieAPIClient,
        from: String,
        to: String,
        wsl: String = "",
        token: String? = nil
    ) async -> ClaudeRelocationResultDTO? {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            let req = ClaudeRelocationRequestDTO(
                from: from.trimmingCharacters(in: .whitespacesAndNewlines),
                to: to.trimmingCharacters(in: .whitespacesAndNewlines),
                wsl: wsl.isEmpty ? nil : wsl,
                token: token
            )
            let res = try await client.send(
                try Endpoint.post("/api/sessions/relocate-claude", body: req),
                as: ClaudeRelocationResultDTO.self,
                timeout: 60
            )
            if token == nil {
                relocationPreview = res
                relocationCompleted = nil
            } else {
                relocationCompleted = res
                relocationPreview = nil
                MagpieHaptics.success()
            }
            return res
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return nil
        }
    }

    /// 按当前选中的 Agent 在服务端搜索会话内容（`GET /api/sessions/search`，可选 `only=typed` 仅搜用户输入）。
    func searchSessions(client: MagpieAPIClient, agent: String, query: String, onlyTyped: Bool? = nil) async {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !agent.isEmpty, q.count >= 2 else {
            searchHits = []
            searchUnread = false
            return
        }
        isSearching = true
        defer { isSearching = false }
        do {
            var items = [
                URLQueryItem(name: "agent", value: agent),
                URLQueryItem(name: "q", value: q)
            ]
            if onlyTyped ?? searchOnlyTyped {
                items.append(URLQueryItem(name: "only", value: "typed"))
            }
            let res: SessionManageSearchResponseDTO = try await client.send(
                .get("/api/sessions/search", query: items),
                as: SessionManageSearchResponseDTO.self,
                timeout: 30
            )
            searchHits = res.hits
            searchUnread = res.unread == true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    /// 迁移 Codex 会话记录的提供方归属（`POST /api/sessions/codex-provider`）。
    func migrateCodexProvider(client: MagpieAPIClient, ids: [String], to targetProvider: String) async -> CodexProviderMigrateResultDTO? {
        guard !ids.isEmpty else { return nil }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            struct Move: Encodable { let id: String; let to: String }
            struct Body: Encodable { let moves: [Move] }
            let moves = ids.map { Move(id: $0, to: targetProvider) }
            let res: CodexProviderMigrateResultDTO = try await client.send(
                .post("/api/sessions/codex-provider", body: Body(moves: moves)),
                as: CodexProviderMigrateResultDTO.self,
                timeout: 60
            )
            codexMigrateResult = res
            if !res.moved.isEmpty {
                MagpieHaptics.success()
            }
            return res
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return nil
        }
    }

    @discardableResult
    private func post(_ client: MagpieAPIClient, path: String, body: [String: Any]) async -> Bool {
        isSaving = true
        defer { isSaving = false }
        do {
            let res = try await client.sendData(
                Endpoint(path: path, method: .post, body: try JSONSerialization.data(withJSONObject: body))
            )
            if let updated = try? JSONDecoder().decode(SessionsManageDTO.self, from: res),
               updated.agents != nil || updated.sessions != nil {
                data = updated
            }
            MagpieHaptics.light()
            return true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }
}
