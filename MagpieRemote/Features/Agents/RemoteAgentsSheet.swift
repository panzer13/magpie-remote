import SwiftUI

// MARK: - 远程 Agent DTO（GET /api/agents/remote）

struct RemoteAgentsResponseDTO: Codable, Sendable, Hashable {
    var agents: [RemoteAgentItemDTO]
    var unknown: String?
    var devices: [ReportedDeviceDTO]
    var devicesUnknown: String?

    init(
        agents: [RemoteAgentItemDTO] = [],
        unknown: String? = nil,
        devices: [ReportedDeviceDTO] = [],
        devicesUnknown: String? = nil
    ) {
        self.agents = agents
        self.unknown = unknown
        self.devices = devices
        self.devicesUnknown = devicesUnknown
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.agents = (try? c.decode([RemoteAgentItemDTO].self, forKey: .agents)) ?? []
        self.unknown = try? c.decodeIfPresent(String.self, forKey: .unknown)
        self.devices = (try? c.decode([ReportedDeviceDTO].self, forKey: .devices)) ?? []
        self.devicesUnknown = try? c.decodeIfPresent(String.self, forKey: .devicesUnknown)
    }

    enum CodingKeys: String, CodingKey {
        case agents, unknown, devices, devicesUnknown
    }
}

struct RemoteAgentItemDTO: Codable, Sendable, Identifiable, Hashable {
    var device: String
    var name: String
    var icon: String?
    var readOnly: Bool?
    var reported: String?
    var agent: String?
    var keyId: String?
    var keyName: String?
    var last: String?
    var model: String?
    var provider: String?
    var calls: Int?
    var via: String?
    var addr: String?
    var fwd: String?

    var id: String { "\(device)|\(agent ?? name)|\(keyId ?? "")" }
}

struct ReportedDeviceDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String
    var name: String?
    var keyName: String?
    var at: String?
    var agents: [ReportedAgentDTO]

    init(id: String, name: String? = nil, keyName: String? = nil, at: String? = nil, agents: [ReportedAgentDTO] = []) {
        self.id = id
        self.name = name
        self.keyName = keyName
        self.at = at
        self.agents = agents
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        self.name = try? c.decodeIfPresent(String.self, forKey: .name)
        self.keyName = try? c.decodeIfPresent(String.self, forKey: .keyName)
        self.at = try? c.decodeIfPresent(String.self, forKey: .at)
        self.agents = (try? c.decode([ReportedAgentDTO].self, forKey: .agents)) ?? []
    }

    enum CodingKeys: String, CodingKey { case id, name, keyName, at, agents }
}

struct ReportedAgentDTO: Codable, Sendable, Identifiable, Hashable {
    var id: String?
    var name: String
    var icon: String?
    var model: String?

    var stableID: String { id ?? name }
}

/// `GET /api/agents/cli/running` 单个正在进行的 CLI 更新进度（`agent.UpdateRun`）。
struct AgentCLIUpdateRunDTO: Codable, Sendable, Hashable {
    var command: String
    var line: String?
    var elapsed: Int64?
}

// MARK: - 其他电脑上的 Agent 视图

struct RemoteAgentsSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let viewModel: AgentsViewModel

    @State private var data: RemoteAgentsResponseDTO?
    @State private var runningUpdates: [String: AgentCLIUpdateRunDTO] = [:]
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if !runningUpdates.isEmpty {
                        runningSection
                    }

                    if isLoading && data == nil {
                        ProgressView()
                            .padding(.top, 40)
                    } else if let data {
                        if let unknown = data.unknown, !unknown.isEmpty {
                            Text(unknown)
                                .font(.caption)
                                .foregroundStyle(MagpieTheme.amber)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .magpieCard()
                        }

                        if !data.devices.isEmpty {
                            devicesSection(data.devices)
                        }

                        if !data.agents.isEmpty {
                            callersSection(data.agents)
                        } else if data.devices.isEmpty {
                            ContentUnavailableView(
                                String(localized: "暂无远程 Agent 记录"),
                                systemImage: "desktopcomputer",
                                description: Text(String(localized: "最近 30 天内未检测到来自其他电脑的调用或上报设备。"))
                            )
                        }
                    }
                }
                .padding(16)
                .magpieReadableContent()
            }
            .magpiePageBackground()
            .navigationTitle(String(localized: "其他电脑上的 Agent"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "关闭")) { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(isLoading)
                }
            }
            .task { await refresh() }
        }
    }

    private var runningSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(String(localized: "正在执行的 CLI 更新"), systemImage: "arrow.down.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MagpieTheme.accent)
            ForEach(runningUpdates.keys.sorted(), id: \.self) { agentID in
                if let run = runningUpdates[agentID] {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(agentID)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            if let elapsed = run.elapsed {
                                Text("\(max(1, elapsed / 1000))s")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(MagpieTheme.textMuted)
                            }
                        }
                        Text(run.command)
                            .font(.caption2.monospaced())
                            .foregroundStyle(MagpieTheme.textSecondary)
                        if let line = run.line, !line.isEmpty {
                            Text(line)
                                .font(.caption2.monospaced())
                                .foregroundStyle(MagpieTheme.textMuted)
                                .lineLimit(2)
                        }
                    }
                    .padding(12)
                    .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(16)
        .magpieCard()
    }

    private func devicesSection(_ devices: [ReportedDeviceDTO]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "已上报设备"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MagpieTheme.textSecondary)
            ForEach(devices) { dev in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(dev.name?.isEmpty == false ? dev.name! : dev.id)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(MagpieTheme.textPrimary)
                        Spacer()
                        if let kn = dev.keyName, !kn.isEmpty {
                            MagpieStatusChip(text: kn, color: MagpieTheme.cyan)
                        }
                    }
                    ForEach(dev.agents, id: \.stableID) { ag in
                        HStack(spacing: 8) {
                            MagpieIconView(icon: ag.icon ?? ag.id, name: ag.name, size: 20, cornerRadius: 5)
                            Text(ag.name)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(MagpieTheme.textPrimary)
                            Spacer()
                            if let m = ag.model, !m.isEmpty {
                                Text(m)
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(MagpieTheme.textSecondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                .padding(12)
                .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .magpieCard()
    }

    private func callersSection(_ agents: [RemoteAgentItemDTO]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "近 30 天远程调用"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MagpieTheme.textSecondary)
            ForEach(agents) { item in
                HStack(spacing: 10) {
                    MagpieIconView(icon: item.icon ?? item.agent, name: item.name, size: 24, cornerRadius: 6)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(item.name) · \(item.device)")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(MagpieTheme.textPrimary)
                            .lineLimit(1)
                        HStack(spacing: 6) {
                            if let model = item.model, !model.isEmpty {
                                Text(model).font(.caption2.monospaced())
                            }
                            if let key = item.keyName ?? item.keyId, !key.isEmpty {
                                Text(key).font(.caption2)
                            }
                        }
                        .foregroundStyle(MagpieTheme.textSecondary)
                    }
                    Spacer()
                    if let calls = item.calls {
                        Text("\(calls)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(MagpieTheme.textMuted)
                    }
                }
                .padding(12)
                .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .magpieCard()
    }

    private func refresh() async {
        guard let client = app.client else { return }
        isLoading = true
        data = await viewModel.loadRemoteAgents(client: client)
        runningUpdates = await viewModel.loadRunningCLIUpdates(client: client)
        isLoading = false
    }
}
