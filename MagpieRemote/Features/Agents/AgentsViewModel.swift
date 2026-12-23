import Foundation
import Observation

/// Agents 页 ViewModel：选模型、页面面板与行操作。
@Observable
@MainActor
final class AgentsViewModel {
    var isSaving = false
    var saveError: String?

    var quotas: [QuotaItemDTO] = []
    var groups: [GroupDTO] = []
    var usageAgents: [UsageGroupDTO] = []
    var modelSpeeds: [String: ModelSpeedDTO] = [:]
    var modelLoads = ModelLoadsSnapshot()
    var isLoadingPanels = false
    var clis: [String: AgentCLIDTO] = [:]
    var clisPending = false
    var isLoadingCLIs = false
    var installs: [AgentInstallDTO] = []
    var drifts: [String: AgentDriftDetailDTO] = [:]

    /// 为某 Agent 的某字段选值（核心「选模型」动作），成功后应用返回的最新 state。
    func pick(
        client: MagpieAPIClient,
        app: AppModel,
        agentID: String,
        fieldKey: String,
        value: String
    ) async -> Bool {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            let body = SetRequest(agent: agentID, field: fieldKey, value: value)
            let newState = try await client.send(.post("/api/set", body: body), as: StateDTO.self)
            app.apply(newState)
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    /// 将被隐藏/未选入列表的路由组重新放回该 Agent 的模型列表（`POST /api/agent-models/{id}`），再设为当前值。
    func showAndPick(
        client: MagpieAPIClient,
        app: AppModel,
        agentID: String,
        fieldKey: String,
        ref: String,
        value: String
    ) async -> Bool {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            if !ref.isEmpty {
                struct ShowBody: Encodable { let Show: String }
                _ = try await client.sendData(
                    try Endpoint.post("/api/agent-models/\(agentID)", body: ShowBody(Show: ref))
                )
            }
            let body = SetRequest(agent: agentID, field: fieldKey, value: value)
            let newState = try await client.send(.post("/api/set", body: body), as: StateDTO.self)
            app.apply(newState)
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    // MARK: - 面板
    func loadPanels(client: MagpieAPIClient) async {
        isLoadingPanels = true
        defer { isLoadingPanels = false }

        do {
            let usage: UsageDTO = try await client.send(
                .get("/api/usage", query: [URLQueryItem(name: "period", value: "30d")]),
                as: UsageDTO.self,
                timeout: 60
            )
            usageAgents = usage.agents ?? []
        } catch {
            // 用量面板失败不影响 Agents
        }

        do {
            quotas = try await client.send(.get("/api/usage/quotas"), as: [QuotaItemDTO].self, timeout: 60)
        } catch {
            // 配额面板失败不影响 Agents
        }

        do {
            let response: GroupsResponseDTO = try await client.send(.get("/api/groups"), as: GroupsResponseDTO.self)
            groups = response.groups
        } catch {
            // 路由面板失败不影响 Agents
        }
    }

    // MARK: - 行操作
    func openAgent(client: MagpieAPIClient, id: String) async -> Bool {
        do {
            struct Body: Encodable { var agent: String }
            _ = try await client.sendData(try Endpoint.post("/api/agents/open", body: Body(agent: id)))
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    func restartAgent(client: MagpieAPIClient, id: String) async -> Bool {
        await stateAction(client: client, path: "/api/agents/restart/\(id)")
    }

    func disconnectOffline(client: MagpieAPIClient, id: String) async -> Bool {
        await stateAction(client: client, path: "/api/agents/disconnect-offline/\(id)")
    }

    /// 切换单个 Agent 的遥测开关（`POST /api/agents/telemetry/{id}`）。
    func setTelemetry(
        client: MagpieAPIClient,
        app: AppModel,
        agentID: String,
        off: Bool
    ) async -> Bool {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            struct Body: Encodable { let off: Bool }
            let newState: StateDTO = try await client.send(
                .post("/api/agents/telemetry/\(agentID)", body: Body(off: off)),
                as: StateDTO.self
            )
            app.apply(newState)
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    /// 单独覆盖指定 Agent 的请求脱敏策略（`POST /api/settings/agent-redact`）。
    func setAgentRedact(
        client: MagpieAPIClient,
        app: AppModel,
        agentID: String,
        mode: String
    ) async -> Bool {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            struct Body: Encodable {
                let Agent: String
                let Mode: String
            }
            let newState: StateDTO = try await client.send(
                .post("/api/settings/agent-redact", body: Body(Agent: agentID, Mode: mode)),
                as: StateDTO.self
            )
            app.apply(newState)
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    /// 切换 Claude Desktop 独立应用隔离模式（`POST /api/settings/desktop-isolated`）。
    func setDesktopIsolated(
        client: MagpieAPIClient,
        app: AppModel,
        on: Bool
    ) async -> Bool {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            struct Body: Encodable { let on: Bool }
            let newState: StateDTO = try await client.send(
                .post("/api/settings/desktop-isolated", body: Body(on: on)),
                as: StateDTO.self
            )
            app.apply(newState)
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    /// 加载模型近 7 日实测速度（`/api/model-speeds`）与插件实时负载（`/api/model-loads`）。
    func loadSpeedsAndLoads(client: MagpieAPIClient) async {
        async let speedsTask: [String: ModelSpeedDTO]? = try? client.send(
            .get("/api/model-speeds"),
            as: [String: ModelSpeedDTO].self,
            timeout: 15
        )
        async let loadsTask: [String: JSONValue]? = try? client.send(
            .get("/api/model-loads"),
            as: [String: JSONValue].self,
            timeout: 15
        )
        if let speeds = await speedsTask {
            self.modelSpeeds = speeds
        }
        if let rawLoads = await loadsTask {
            self.modelLoads = ModelLoadsSnapshot.parse(from: rawLoads)
        }
    }

    /// 切换某个 Agent 模型的 Fast / UltraFast 优先级档位（`POST /api/agent-fast`）。
    func setAgentFast(
        client: MagpieAPIClient,
        app: AppModel,
        forAgent: String,
        ref: String,
        fast: Bool,
        ultra: Bool
    ) async -> Bool {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            struct FastBody: Encodable {
                let For: String
                let Ref: String
                let Fast: Bool
                let Ultra: Bool
            }
            _ = try await client.sendData(
                try Endpoint.post("/api/agent-fast", body: FastBody(For: forAgent, Ref: ref, Fast: fast, Ultra: ultra))
            )
            await app.refresh()
            MagpieHaptics.light()
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    // MARK: - 上游 Agent CLI / 安装 / 漂移 / 预览 / 仅本机

    func loadCLIs(client: MagpieAPIClient) async {
        isLoadingCLIs = true
        defer { isLoadingCLIs = false }
        do {
            let res: AgentCLIsResponseDTO = try await client.send(
                .get("/api/agents/cli"),
                as: AgentCLIsResponseDTO.self,
                timeout: 20
            )
            clis = res.agents
            clisPending = res.pending
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func updateCLI(client: MagpieAPIClient, id: String) async -> AgentCLIDTO? {
        saveError = nil
        do {
            let updated: AgentCLIDTO = try await client.send(
                .post("/api/agents/cli/\(id)"),
                as: AgentCLIDTO.self,
                timeout: 180
            )
            clis[id] = updated
            return updated
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return nil
        }
    }

    func loadInstalls(client: MagpieAPIClient) async {
        if let list = try? await client.send(.get("/api/agents/install"), as: [AgentInstallDTO].self, timeout: 15) {
            installs = list
        }
    }

    func loadDrifts(client: MagpieAPIClient) async {
        if let map = try? await client.send(.get("/api/drift"), as: [String: AgentDriftDetailDTO].self, timeout: 15) {
            drifts = map
        }
    }

    func fetchDisconnectPreview(client: MagpieAPIClient, id: String) async -> AgentDisconnectPreviewDTO {
        do {
            return try await client.send(
                .get("/api/agents/preview/\(id)"),
                as: AgentDisconnectPreviewDTO.self,
                timeout: 30
            )
        } catch {
            return AgentDisconnectPreviewDTO(
                changes: [],
                error: (error as? APIError)?.errorDescription ?? error.localizedDescription
            )
        }
    }

    /// 将指定 Agent 的选型锁定在本机，不参与云同步（`POST /api/agents/here`）。
    func setAgentHere(client: MagpieAPIClient, app: AppModel, agentID: String, on: Bool) async -> Bool {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            struct Body: Encodable {
                let Agent: String
                let On: Bool
            }
            let updated: SettingsDTO = try await client.send(
                .post("/api/agents/here", body: Body(Agent: agentID, On: on)),
                as: SettingsDTO.self
            )
            app.syncSettings(updated)
            MagpieHaptics.light()
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    /// 显式离线写入原生 Agent 的待生效模型设置（`POST /api/agents/stage/{id}`）。
    func stageModel(
        client: MagpieAPIClient,
        app: AppModel,
        agentID: String,
        field: String,
        value: String
    ) async -> Bool {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            struct Body: Encodable {
                let Field: String
                let Value: String
            }
            let newState: StateDTO = try await client.send(
                .post("/api/agents/stage/\(agentID)", body: Body(Field: field, Value: value)),
                as: StateDTO.self
            )
            app.apply(newState)
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    /// 切换或遗忘 Agent 桌面端自带登录账号（`POST /api/agents/signin/{id}`）。
    func appSignIn(
        client: MagpieAPIClient,
        app: AppModel,
        agentID: String,
        action: String,
        uid: String
    ) async -> Bool {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            struct Body: Encodable {
                let Action: String
                let UID: String
            }
            let newState: StateDTO = try await client.send(
                .post("/api/agents/signin/\(agentID)", body: Body(Action: action, UID: uid)),
                as: StateDTO.self
            )
            app.apply(newState)
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    /// 创建另一个独立配置目录的 Claude Code（`~/.claude-<name>`，`POST /api/agents/claude-folder`）。
    func createClaudeFolder(
        client: MagpieAPIClient,
        app: AppModel,
        name: String
    ) async -> String? {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            struct Body: Encodable { let Name: String }
            let newState: StateDTO = try await client.send(
                .post("/api/agents/claude-folder", body: Body(Name: name)),
                as: StateDTO.self
            )
            app.apply(newState)
            MagpieHaptics.success()
            return newState.added ?? "claude#\(name)"
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return nil
        }
    }

    private func stateAction(client: MagpieAPIClient, path: String) async -> Bool {
        do {
            _ = try await client.sendData(Endpoint.post(path))
            return true
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    /// 获取近 30 天来自其他电脑的远程 Agent 与上报设备（`GET /api/agents/remote`）。
    func loadRemoteAgents(client: MagpieAPIClient) async -> RemoteAgentsResponseDTO? {
        do {
            return try await client.send(.get("/api/agents/remote"), as: RemoteAgentsResponseDTO.self, timeout: 20)
        } catch {
            saveError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return nil
        }
    }

    /// 获取当前正在运行的 CLI 更新命令、输出行与耗时（`GET /api/agents/cli/running`）。
    func loadRunningCLIUpdates(client: MagpieAPIClient) async -> [String: AgentCLIUpdateRunDTO] {
        (try? await client.send(.get("/api/agents/cli/running"), as: [String: AgentCLIUpdateRunDTO].self, timeout: 10)) ?? [:]
    }
}

/// 校验新增 Claude Code 独立目录名称（对齐上游 `internal/agent/claude_dirs.go`）。
enum ClaudeFolderValidator {
    static let reserved: Set<String> = ["default", "launch", "magpie-desktop"]

    static func normalized(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func validationError(for raw: String) -> String? {
        let name = normalized(raw)
        if name.isEmpty { return nil }
        if reserved.contains(name) {
            return String(localized: "该名称已被保留，请换一个名称。")
        }
        let range = NSRange(name.startIndex..<name.endIndex, in: name)
        guard let regex = try? NSRegularExpression(pattern: "^[a-z0-9][a-z0-9_-]{0,31}$"),
              regex.firstMatch(in: name, range: range) != nil else {
            return String(localized: "仅支持小写字母、数字、- 和 _，须以字母或数字开头（最多 32 位）。")
        }
        return nil
    }

    static func isValid(_ raw: String) -> Bool {
        let name = normalized(raw)
        return !name.isEmpty && validationError(for: name) == nil
    }
}
