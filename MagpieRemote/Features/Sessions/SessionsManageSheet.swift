import SwiftUI

/// Sessions › 管理：录制、读取来源、按 Agent 删除会话、回收站恢复。
struct SessionsManageSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var app
    @State private var viewModel = SessionsManageViewModel()

    @State private var selectedIDs: Set<String> = []
    @State private var confirmingPurgeAll = false
    @State private var confirmingDelete = false
    @State private var primed = false
    @State private var relocateFrom = ""
    @State private var relocateTo = ""
    @State private var relocateWSL = ""
    @State private var sessionSearchText = ""
    @State private var showingCodexMigrate = false
    @State private var codexTargetProvider = "magpie"
    @State private var labelTargetSession: SessionManageItemDTO?
    @State private var newLabelDraft = ""
    @State private var groupByFolder = false
    @State private var collapsedFolders: Set<String> = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    recordingCard
                    readsCard
                    relocateClaudeCard
                    agentsPicker
                    sessionsCard
                    trashCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .padding(.bottom, 40)
            }
            .magpiePageBackground()
            .navigationTitle(String(localized: "会话管理"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "完成")) { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    if viewModel.isSaving {
                        ProgressView().controlSize(.small)
                    }
                }
            }
            .task {
                guard !primed else { return }
                primed = true
                guard let client = app.client else { return }
                await viewModel.load(client: client)
            }
            .confirmationDialog(
                String(localized: "删除选中的 \(selectedIDs.count) 个会话？"),
                isPresented: $confirmingDelete,
                titleVisibility: .visible
            ) {
                Button(String(localized: "删除"), role: .destructive) {
                    deleteSelected()
                }
                Button(String(localized: "取消"), role: .cancel) {}
            } message: {
                Text(String(localized: "会话会移入 magpie 的回收站，可以再恢复。"))
            }
            .confirmationDialog(
                String(localized: "清空所有会话？"),
                isPresented: $confirmingPurgeAll,
                titleVisibility: .visible
            ) {
                Button(String(localized: "全部清空"), role: .destructive) {
                    guard let client = app.client else { return }
                    Task { await viewModel.purgeAll(client: client) }
                }
                Button(String(localized: "取消"), role: .cancel) {}
            } message: {
                Text(String(localized: "所有 Agent 的会话都会被移入回收站。"))
            }
            .alert(String(localized: "迁移 Codex 会话提供方"), isPresented: $showingCodexMigrate) {
                TextField(String(localized: "目标 provider ID（如 magpie / openai）"), text: $codexTargetProvider)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Button(String(localized: "开始迁移")) {
                    migrateSelectedCodexSessions()
                }
                Button(String(localized: "取消"), role: .cancel) {}
            } message: {
                Text(String(localized: "Codex 历史列表仅展示当前提供方归属的会话。将选中的 \(selectedIDs.count) 个会话迁移到指定提供方（自动保留备份）。"))
            }
            .alert(
                String(localized: "添加会话标签"),
                isPresented: Binding(
                    get: { labelTargetSession != nil },
                    set: { if !$0 { labelTargetSession = nil; newLabelDraft = "" } }
                )
            ) {
                TextField(String(localized: "标签名称"), text: $newLabelDraft)
                    .autocorrectionDisabled()
                Button(String(localized: "添加")) {
                    let trimmed = newLabelDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard let client = app.client, let target = labelTargetSession, !trimmed.isEmpty else { return }
                    labelTargetSession = nil
                    newLabelDraft = ""
                    Task { await viewModel.setLabel(client: client, sessions: [target], label: trimmed, on: true) }
                }
                Button(String(localized: "取消"), role: .cancel) {
                    labelTargetSession = nil
                    newLabelDraft = ""
                }
            } message: {
                Text(String(localized: "标签会随配置同步到其他电脑。"))
            }
        }
    }

    // MARK: - 录制

    private var recordingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "record.circle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(MagpieTheme.red)
                    .frame(width: 34, height: 34)
                    .background(MagpieTheme.red.opacity(0.13), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "记录会话"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(MagpieTheme.textPrimary)
                    Text(String(localized: "记录各 Agent 的对话用于统计与回看"))
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                }

                Spacer(minLength: 8)

                Toggle("", isOn: Binding(
                    get: { viewModel.recording },
                    set: { on in
                        guard let client = app.client else { return }
                        Task { await viewModel.setRecording(client: client, on: on) }
                    }
                ))
                .labelsHidden()
                .tint(MagpieTheme.red)
            }

            if viewModel.data?.recorded == true {
                Button(String(localized: "清除已记录的数据")) {
                    guard let client = app.client else { return }
                    Task { await viewModel.clearRecording(client: client) }
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.plain)
                .foregroundStyle(MagpieTheme.red)
            }
        }
        .magpieCard(padding: 14, cornerRadius: 18)
    }

    // MARK: - 读取来源

    @ViewBuilder
    private var readsCard: some View {
        let reads = viewModel.reads
        let found = reads?.found ?? []
        if !found.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(MagpieTheme.cyan)
                        .frame(width: 34, height: 34)
                        .background(MagpieTheme.cyan.opacity(0.13), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "读取会话的 Agent"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(MagpieTheme.textPrimary)
                        Text(String(localized: "关闭后该 Agent 的会话不出现在统计里"))
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.textMuted)
                    }

                    Spacer(minLength: 8)

                    Toggle("", isOn: Binding(
                        get: { reads?.all ?? true },
                        set: { all in
                            guard let client = app.client else { return }
                            Task {
                                await viewModel.setReads(
                                    client: client,
                                    all: all,
                                    agents: found.filter { $0.on == true }.compactMap(\.agent)
                                )
                            }
                        }
                    ))
                    .labelsHidden()
                    .tint(MagpieTheme.cyan)
                }

                if reads?.all != true {
                    ForEach(found) { source in
                        HStack(spacing: 8) {
                            MagpieIconView(icon: source.icon, name: source.displayName, size: 20, cornerRadius: 5)
                            Text(source.displayName)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(MagpieTheme.textPrimary)
                            if source.isNew == true {
                                MagpieStatusChip(text: String(localized: "新检测"), color: MagpieTheme.amber)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { source.on ?? false },
                                set: { on in
                                    guard let client = app.client else { return }
                                    var agents = found.filter { $0.on == true }.compactMap(\.agent)
                                    if let id = source.agent {
                                        if on {
                                            if !agents.contains(id) { agents.append(id) }
                                        } else {
                                            agents.removeAll { $0 == id }
                                        }
                                    }
                                    Task {
                                        await viewModel.setReads(client: client, all: false, agents: agents)
                                    }
                                }
                            ))
                            .labelsHidden()
                            .tint(MagpieTheme.cyan)
                            .scaleEffect(0.85)
                        }
                    }
                }
            }
            .magpieCard(padding: 14, cornerRadius: 18)
        }
    }

    // MARK: - Claude 项目路径迁移

    private var relocateClaudeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            MagpieSectionLabel(
                title: String(localized: "Claude 项目目录迁移"),
                detail: String(localized: "重定位历史会话路径")
            )

            TextField(String(localized: "原项目路径（如 /Users/me/old-repo）"), text: $relocateFrom)
                .font(.system(size: 12, design: .monospaced))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 8))

            TextField(String(localized: "新项目路径（如 /Users/me/new-repo）"), text: $relocateTo)
                .font(.system(size: 12, design: .monospaced))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 8))

            HStack(spacing: 8) {
                Button {
                    guard let client = app.client else { return }
                    Task {
                        _ = await viewModel.relocateClaude(
                            client: client,
                            from: relocateFrom,
                            to: relocateTo,
                            wsl: relocateWSL,
                            token: nil
                        )
                    }
                } label: {
                    Text(String(localized: "预览迁移"))
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(
                    relocateFrom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    relocateTo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    viewModel.isSaving
                )

                if let preview = viewModel.relocationPreview {
                    Button {
                        guard let client = app.client else { return }
                        Task {
                            _ = await viewModel.relocateClaude(
                                client: client,
                                from: preview.from,
                                to: preview.to,
                                wsl: preview.wsl ?? "",
                                token: preview.token
                            )
                        }
                    } label: {
                        Text(String(localized: "确认迁移 (\(preview.sessions) 会话)"))
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(viewModel.isSaving)
                }
            }

            if let preview = viewModel.relocationPreview {
                Text(String(localized: "将迁移 \(preview.sessions) 个会话（\(preview.files) 个文件），执行前请先关闭 Claude Code。"))
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.amber)
            } else if let done = viewModel.relocationCompleted {
                Text(String(localized: "已迁移 \(done.sessions) 个会话，备份位于：\(done.backup ?? "—")"))
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.green)
            }
        }
        .magpieCard(padding: 14, cornerRadius: 18)
    }

    // MARK: - Agent 选择

    private var agentsPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if viewModel.canShowAllAgents {
                    Button {
                        selectedIDs = []
                        sessionSearchText = ""
                        viewModel.searchHits = []
                        viewModel.codexMigrateResult = nil
                        guard let client = app.client else { return }
                        Task { await viewModel.load(client: client, agent: "*") }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "square.grid.2x2")
                                .font(.system(size: 12, weight: .semibold))
                            Text(String(localized: "全部"))
                                .font(.caption.weight(.medium))
                            Text("\(viewModel.allAgentsTotalCount)")
                                .font(.system(size: 9.5, design: .monospaced))
                                .foregroundStyle(MagpieTheme.textMuted)
                        }
                        .magpieChip(isSelected: viewModel.selectedAgent == "*")
                    }
                    .buttonStyle(.plain)
                }

                ForEach(viewModel.agents) { agent in
                    Button {
                        selectedIDs = []
                        sessionSearchText = ""
                        viewModel.searchHits = []
                        viewModel.codexMigrateResult = nil
                        guard let client = app.client else { return }
                        Task { await viewModel.load(client: client, agent: agent.agent) }
                    } label: {
                        HStack(spacing: 5) {
                            MagpieIconView(icon: agent.icon, name: agent.displayName, size: 16, cornerRadius: 4)
                            Text(agent.displayName)
                                .font(.caption.weight(.medium))
                            Text("\(agent.count ?? 0)")
                                .font(.system(size: 9.5, design: .monospaced))
                                .foregroundStyle(MagpieTheme.textMuted)
                        }
                        .magpieChip(isSelected: viewModel.selectedAgent == agent.agent)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 2)
        }
        .scrollClipDisabled()
    }

    // MARK: - 会话

    private var sessionsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                MagpieSectionLabel(
                    title: String(localized: "会话"),
                    detail: String(localized: "\(viewModel.sessions.count) 个")
                )
                Spacer()
                if !viewModel.sessions.isEmpty {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            groupByFolder.toggle()
                        }
                        MagpieHaptics.light()
                    } label: {
                        Label(
                            groupByFolder ? String(localized: "目录") : String(localized: "平铺"),
                            systemImage: groupByFolder ? "folder.fill" : "list.bullet"
                        )
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(MagpieTheme.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(MagpieTheme.pill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                if !viewModel.sessions.isEmpty && viewModel.selectedAgent != "*" {
                    Button(selectedIDs.count == viewModel.sessions.count
                           ? String(localized: "取消全选")
                           : String(localized: "全选")) {
                        if selectedIDs.count == viewModel.sessions.count {
                            selectedIDs = []
                        } else {
                            selectedIDs = Set(viewModel.sessions.map(\.selectionKey))
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.plain)
                    .foregroundStyle(MagpieTheme.accent)
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.textMuted)
                TextField(
                    viewModel.selectedAgent == "*"
                        ? String(localized: "跨全部 Agent 搜索会话全文（至少 2 个字）…")
                        : String(localized: "按当前 Agent 搜索会话全文（至少 2 个字）…"),
                    text: $sessionSearchText
                )
                    .font(.caption)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onSubmit { runSessionSearch() }
                if viewModel.isSearching {
                    ProgressView().controlSize(.mini)
                } else if !sessionSearchText.isEmpty {
                    Button {
                        sessionSearchText = ""
                        viewModel.searchHits = []
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(MagpieTheme.textMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Toggle(
                String(localized: "仅搜索用户输入"),
                isOn: Binding(
                    get: { viewModel.searchOnlyTyped },
                    set: { on in
                        viewModel.searchOnlyTyped = on
                        if sessionSearchText.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 {
                            runSessionSearch()
                        }
                    }
                )
            )
            .font(.caption)
            .foregroundStyle(MagpieTheme.textSecondary)

            if !viewModel.searchHits.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text(String(localized: "全文命中 \(viewModel.searchHits.count) 个会话"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(MagpieTheme.accent)
                    ForEach(viewModel.searchHits.prefix(15), id: \.selectionKey) { hit in
                        Button {
                            if selectedIDs.contains(hit.selectionKey) {
                                selectedIDs.remove(hit.selectionKey)
                            } else {
                                selectedIDs.insert(hit.selectionKey)
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: selectedIDs.contains(hit.selectionKey) ? "checkmark.circle.fill" : "circle")
                                    .font(.caption)
                                    .foregroundStyle(selectedIDs.contains(hit.selectionKey) ? MagpieTheme.accent : MagpieTheme.border)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(hit.agent.map { "\($0) · \(hit.id)" } ?? hit.id)
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(MagpieTheme.textMuted)
                                    Text("\(hit.before ?? "")\(hit.match ?? "")\(hit.after ?? "")")
                                        .font(.caption2)
                                        .foregroundStyle(MagpieTheme.textSecondary)
                                        .lineLimit(2)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(8)
                            .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let migrate = viewModel.codexMigrateResult {
                VStack(alignment: .leading, spacing: 4) {
                    if !migrate.moved.isEmpty {
                        Text(String(localized: "已迁移 \(migrate.moved.count) 个 Codex 会话。"))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(MagpieTheme.green)
                    }
                    if !migrate.refused.isEmpty {
                        Text(String(localized: "\(migrate.refused.count) 个会话未能迁移：\(migrate.refused.first?.error ?? "")"))
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.amber)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .magpieCard(padding: 10)
            }

            if viewModel.isLoading && viewModel.sessions.isEmpty {
                ProgressView(String(localized: "读取会话…"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
            } else if viewModel.sessions.isEmpty {
                Text(String(localized: "这个 Agent 没有可管理的会话。"))
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            } else {
                if groupByFolder {
                    ForEach(groupedSessionsByFolder(), id: \.folder) { group in
                        let isCollapsed = collapsedFolders.contains(group.folder)
                        VStack(alignment: .leading, spacing: 6) {
                            Button {
                                withAnimation(.snappy(duration: 0.2)) {
                                    if isCollapsed {
                                        collapsedFolders.remove(group.folder)
                                    } else {
                                        collapsedFolders.insert(group.folder)
                                    }
                                }
                                MagpieHaptics.light()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(MagpieTheme.textMuted)
                                    Image(systemName: "folder")
                                        .font(.caption)
                                        .foregroundStyle(MagpieTheme.accent)
                                    Text(folderDisplayName(group.folder))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(MagpieTheme.textPrimary)
                                        .lineLimit(1)
                                    Spacer()
                                    Text("\(group.items.count)")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(MagpieTheme.textMuted)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            if !isCollapsed {
                                ForEach(group.items, id: \.selectionKey) { session in
                                    sessionRow(session)
                                }
                            }
                        }
                    }
                } else {
                    ForEach(viewModel.sessions, id: \.selectionKey) { session in
                        sessionRow(session)
                    }
                }

                if viewModel.hasMore {
                    Button {
                        guard let client = app.client else { return }
                        Task { await viewModel.loadMore(client: client) }
                    } label: {
                        HStack(spacing: 6) {
                            if viewModel.isLoading {
                                ProgressView().controlSize(.mini)
                            }
                            Text(String(localized: "加载更多会话（\(viewModel.sessions.count) / \(viewModel.totalCount)）"))
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(MagpieTheme.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(MagpieTheme.accentSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isLoading)
                }

                if !selectedIDs.isEmpty {
                    HStack(spacing: 10) {
                        Text(String(localized: "已选 \(selectedIDs.count) 个"))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(MagpieTheme.textSecondary)
                        Spacer()
                        if viewModel.selectedAgent == "codex" {
                            Button(String(localized: "迁移提供方…")) {
                                showingCodexMigrate = true
                            }
                            .font(.caption.weight(.semibold))
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        Button(String(localized: "删除")) {
                            confirmingDelete = true
                        }
                        .buttonStyle(MagpiePrimaryButtonStyle(tint: MagpieTheme.red))
                    }
                    .padding(.top, 4)
                }

                Button(String(localized: "清空所有会话…")) {
                    confirmingPurgeAll = true
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.plain)
                .foregroundStyle(MagpieTheme.red)
                .padding(.top, 4)
            }
        }
    }

    private func folderDisplayName(_ folder: String) -> String {
        if folder.isEmpty { return String(localized: "未知目录") }
        let last = (folder as NSString).lastPathComponent
        return last.isEmpty ? folder : last
    }

    private func groupedSessionsByFolder() -> [(folder: String, items: [SessionManageItemDTO])] {
        var buckets: [String: [SessionManageItemDTO]] = [:]
        var order: [String] = []
        for session in viewModel.sessions {
            let key = (session.cwd ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if buckets[key] == nil { order.append(key) }
            buckets[key, default: []].append(session)
        }
        return order.map { (folder: $0, items: buckets[$0] ?? []) }
    }

    private func sessionRow(_ session: SessionManageItemDTO) -> some View {
        Button {
            if selectedIDs.contains(session.selectionKey) {
                selectedIDs.remove(session.selectionKey)
            } else {
                selectedIDs.insert(session.selectionKey)
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: selectedIDs.contains(session.selectionKey) ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 17))
                    .foregroundStyle(selectedIDs.contains(session.selectionKey) ? MagpieTheme.accent : MagpieTheme.border)

                VStack(alignment: .leading, spacing: 3) {
                    Text(session.title?.isEmpty == false ? session.title! : String(localized: "未命名会话"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(MagpieTheme.textPrimary)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        if viewModel.selectedAgent == "*", let agentID = session.agent, !agentID.isEmpty {
                            let agentInfo = viewModel.agents.first { $0.agent == agentID }
                            MagpieIconView(icon: agentInfo?.icon ?? agentID, name: agentInfo?.displayName ?? agentID, size: 13, cornerRadius: 3)
                            Text(agentInfo?.displayName ?? agentID)
                            Text("·")
                        }
                        if let last = session.last {
                            Text(SessionDate.short(last))
                        }
                        if let messages = session.messages, messages > 0 {
                            Text("· \(messages) 条消息")
                        }
                        if let size = session.size, size > 0 {
                            Text("· " + ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file))
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.textMuted)
                    .lineLimit(1)
                    if let labels = session.labels, !labels.isEmpty {
                        HStack(spacing: 4) {
                            ForEach(labels, id: \.self) { label in
                                Text(label)
                                    .font(.system(size: 9, weight: .semibold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(MagpieTheme.accentSoft, in: Capsule())
                                    .foregroundStyle(MagpieTheme.accent)
                            }
                        }
                    }
                }

                Spacer(minLength: 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .magpieCard(padding: 12, cornerRadius: 16)
        }
        .buttonStyle(MagpiePressableStyle())
        .contextMenu {
            Button {
                newLabelDraft = ""
                labelTargetSession = session
            } label: {
                Label(String(localized: "新建并添加标签…"), systemImage: "plus.circle")
            }
            if let existing = viewModel.data?.labels, !existing.isEmpty {
                Divider()
                ForEach(existing) { item in
                    let has = session.labels?.contains(item.name) == true
                    Button {
                        guard let client = app.client else { return }
                        Task { await viewModel.setLabel(client: client, sessions: [session], label: item.name, on: !has) }
                    } label: {
                        Label(
                            has ? String(localized: "移除标签：\(item.name)") : String(localized: "添加标签：\(item.name)"),
                            systemImage: has ? "tag.slash" : "tag"
                        )
                    }
                }
            }
        }
        .disabled(session.deletable == false)
        .opacity(session.deletable == false ? 0.5 : 1)
    }

    // MARK: - 回收站

    @ViewBuilder
    private var trashCard: some View {
        let trash = viewModel.trash
        if !trash.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                MagpieSectionLabel(
                    title: String(localized: "回收站"),
                    detail: trash.count > 20
                        ? String(localized: "\(trash.count) 个，显示最近 20 个")
                        : String(localized: "\(trash.count) 个可恢复")
                )

                ForEach(trash.prefix(20), id: \.key) { item in
                    HStack(spacing: 10) {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(MagpieTheme.textMuted)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title?.isEmpty == false ? item.title! : String(localized: "未命名会话"))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(MagpieTheme.textPrimary)
                                .lineLimit(1)
                            Text([item.agent, item.last.map(SessionDate.short)]
                                .compactMap { $0 }
                                .joined(separator: " · "))
                                .font(.caption2)
                                .foregroundStyle(MagpieTheme.textMuted)
                        }

                        Spacer(minLength: 4)

                        Button(String(localized: "恢复")) {
                            guard let client = app.client else { return }
                            Task { await viewModel.restore(client: client, key: item.key) }
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.plain)
                        .foregroundStyle(MagpieTheme.green)
                    }
                    .magpieCard(padding: 12, cornerRadius: 16)
                }
            }
        }
    }

    private func deleteSelected() {
        guard let client = app.client else { return }
        let keys = Array(selectedIDs)
        selectedIDs = []
        Task {
            await viewModel.deleteSelected(client: client, keys: keys)
        }
    }

    private func runSessionSearch() {
        guard let client = app.client, let agent = viewModel.selectedAgent else { return }
        Task {
            await viewModel.searchSessions(client: client, agent: agent, query: sessionSearchText)
        }
    }

    private func migrateSelectedCodexSessions() {
        guard let client = app.client else { return }
        let ids = selectedIDs.compactMap { key -> String? in
            let parts = key.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { return key }
            return String(parts[1])
        }
        let target = codexTargetProvider.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !ids.isEmpty, !target.isEmpty else { return }
        Task {
            _ = await viewModel.migrateCodexProvider(client: client, ids: ids, to: target)
            selectedIDs = []
            await viewModel.load(client: client, agent: "codex")
        }
    }
}

/// 会话时间戳的展示格式（服务端为 ISO8601 字符串）。
private enum SessionDate {
    static func short(_ iso: String) -> String {
        String(iso.prefix(16)).replacingOccurrences(of: "T", with: " ")
    }
}
