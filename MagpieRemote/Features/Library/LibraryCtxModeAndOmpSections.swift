import SwiftUI

// MARK: - context-mode（`/api/library/ctxmode`）

struct LibraryCtxModeSection: View {
    @Environment(AppModel.self) private var app
    @Environment(PiRTKViewModel.self) private var viewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if viewModel.isLoading && viewModel.ctxMode == nil {
                ProgressView().frame(maxWidth: .infinity).padding(.vertical, 40)
            } else if let ctx = viewModel.ctxMode {
                headerCard(ctx)

                if let statsErr = ctx.statsErr, !statsErr.isEmpty {
                    Text(statsErr)
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.amber)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .magpieCard(padding: 12)
                } else if let stats = ctx.stats, stats.calls > 0 {
                    statsCard(stats)
                }

                agentsCard(ctx)
            } else if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .magpieCard(padding: 12)
            } else {
                Text(String(localized: "未读取到 context-mode 状态。"))
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.textMuted)
            }
        }
        .task {
            if viewModel.ctxMode == nil, let client = app.client {
                await viewModel.loadCtxMode(client: client)
            }
        }
        .refreshable {
            if let client = app.client {
                await viewModel.loadCtxMode(client: client)
            }
        }
    }

    private func headerCard(_ ctx: CtxModeViewDTO) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(MagpieTheme.accentSoft)
                        .frame(width: 32, height: 32)
                    Image(systemName: "shippingbox.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(MagpieTheme.accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("context-mode")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(MagpieTheme.textPrimary)
                    HStack(spacing: 6) {
                        if let node = ctx.node, !node.isEmpty {
                            MagpieStatusChip(
                                text: "Node \(node)",
                                color: ctx.nodeOK ? MagpieTheme.green : MagpieTheme.amber
                            )
                        } else {
                            MagpieStatusChip(
                                text: String(localized: "未检测到 Node.js"),
                                color: MagpieTheme.amber
                            )
                        }
                        if !ctx.nodeOK {
                            Text(String(localized: "需要 ≥ \(ctx.nodeMin)"))
                                .font(.caption2)
                                .foregroundStyle(MagpieTheme.amber)
                        }
                    }
                }

                Spacer()

                if !ctx.nodeOK {
                    Button(String(localized: "重新检查")) {
                        guard let client = app.client else { return }
                        Task { await viewModel.loadCtxMode(client: client) }
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(viewModel.isLoading || viewModel.isWorking)
                } else if let target = URL(string: ctx.url), !ctx.url.isEmpty {
                    Link(destination: target) {
                        Text(String(localized: "了解详情"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(MagpieTheme.accent)
                    }
                }
            }

            if let restart = ctx.restart, !restart.isEmpty {
                Text(String(localized: "请重启以下 Agent 使插件生效：\(restart.joined(separator: "、"))"))
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.amber)
            }
        }
        .magpieCard()
    }

    private func statsCard(_ stats: CtxModeStatsDTO) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String(localized: "已拦在沙盒外（不进上下文）"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(MagpieTheme.textMuted)
                Spacer()
                Text(String(localized: "\(stats.projects) 个项目"))
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.textMuted)
            }

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(UsageDTO.formatTokens(Int(clamping: stats.savedTokensEstimate)))
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(MagpieTheme.green)
                    Text(String(localized: "约省 Token"))
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int((stats.savedRatio * 100).rounded()))%")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(MagpieTheme.textPrimary)
                    Text(String(localized: "\(stats.calls) 次工具调用"))
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                }
            }

            if let byAgent = stats.agents, !byAgent.isEmpty {
                let sortedAgents = byAgent.sorted { $0.value.saved > $1.value.saved }
                Divider().background(MagpieTheme.borderSubtle)
                VStack(spacing: 4) {
                    ForEach(sortedAgents.prefix(5), id: \.key) { agentID, use in
                        HStack {
                            Text(agentID)
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundStyle(MagpieTheme.textSecondary)
                            Spacer()
                            Text(String(localized: "\(use.calls) 次 · 省 \(UsageDTO.formatTokens(Int(clamping: use.saved / 4)))"))
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(MagpieTheme.textMuted)
                        }
                    }
                }
            }

            if let days = stats.days, !days.isEmpty {
                Divider().background(MagpieTheme.borderSubtle)
                VStack(spacing: 4) {
                    ForEach(days.suffix(5).reversed()) { day in
                        HStack {
                            Text(day.date)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(MagpieTheme.textMuted)
                            Spacer()
                            Text(String(localized: "\(day.calls) 次 · 省 \(UsageDTO.formatTokens(Int(clamping: day.saved / 4)))"))
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(MagpieTheme.textSecondary)
                        }
                    }
                }
            }
        }
        .magpieCard()
    }

    private func agentsCard(_ ctx: CtxModeViewDTO) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(String(localized: "按 Agent 启用（各用原生插件命令安装/卸载）"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(MagpieTheme.textMuted)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

            if ctx.agents.isEmpty {
                Text(String(localized: "当前没有可启用 context-mode 的已安装 Agent。"))
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.textMuted)
                    .padding(14)
            } else {
                ForEach(Array(ctx.agents.enumerated()), id: \.element.id) { index, agent in
                    Divider().background(MagpieTheme.borderSubtle)
                    HStack(spacing: 10) {
                        MagpieIconView(icon: agent.icon ?? agent.id, name: agent.name, size: 24, cornerRadius: 5)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(agent.name)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(MagpieTheme.textPrimary)
                            if let err = agent.err, !err.isEmpty {
                                Text(err)
                                    .font(.caption2)
                                    .foregroundStyle(MagpieTheme.red)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { agent.on },
                            set: { on in
                                guard let client = app.client else { return }
                                Task { await viewModel.setCtxMode(client: client, agent: agent.id, on: on) }
                            }
                        ))
                        .labelsHidden()
                        .tint(MagpieTheme.green)
                        .disabled(viewModel.isWorking || agent.err != nil || (!agent.on && !ctx.nodeOK))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                }
            }
        }
        .magpieCard(padding: 0)
    }
}

// MARK: - omp 插件（`/api/library/omp`）

struct LibraryOmpSection: View {
    @Environment(AppModel.self) private var app
    @Environment(PiRTKViewModel.self) private var viewModel

    @State private var installTargetOmp: OmpHereDTO?
    @State private var installSource = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if viewModel.isLoading && viewModel.ompView == nil {
                ProgressView().frame(maxWidth: .infinity).padding(.vertical, 40)
            } else if let omps = viewModel.ompView?.omps, !omps.isEmpty {
                ForEach(omps) { omp in
                    ompCard(omp)
                }
            } else if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .magpieCard(padding: 12)
            } else {
                Text(String(localized: "还没有检测到 omp 实例或配置文件。"))
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.textMuted)
            }
        }
        .task {
            if viewModel.ompView == nil, let client = app.client {
                await viewModel.loadOmp(client: client)
            }
        }
        .refreshable {
            if let client = app.client {
                await viewModel.loadOmp(client: client)
            }
        }
        .alert(
            String(localized: "安装 omp 插件"),
            isPresented: Binding(
                get: { installTargetOmp != nil },
                set: { if !$0 { installTargetOmp = nil; installSource = "" } }
            )
        ) {
            TextField(String(localized: "npm 包名 / Git 地址 / 插件标识"), text: $installSource)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button(String(localized: "取消"), role: .cancel) {
                installTargetOmp = nil
                installSource = ""
            }
            Button(String(localized: "安装")) {
                guard let target = installTargetOmp, let client = app.client else { return }
                let src = installSource.trimmingCharacters(in: .whitespacesAndNewlines)
                installTargetOmp = nil
                installSource = ""
                guard !src.isEmpty else { return }
                Task { _ = await viewModel.installOmpPlugin(client: client, omp: target.id, source: src) }
            }
        } message: {
            if let target = installTargetOmp {
                Text(String(localized: "将为 \(target.name) 执行 omp plugin install。"))
            }
        }
    }

    private func ompCard(_ omp: OmpHereDTO) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                MagpieIconView(icon: "omp", name: omp.name, size: 28, cornerRadius: 6)
                VStack(alignment: .leading, spacing: 2) {
                    Text(omp.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(MagpieTheme.textPrimary)
                    if !omp.dir.isEmpty {
                        Text(omp.dir)
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(MagpieTheme.textMuted)
                            .lineLimit(1)
                    }
                }
                Spacer()
                if omp.cli == true {
                    Button {
                        installTargetOmp = omp
                    } label: {
                        Label(String(localized: "安装"), systemImage: "plus.circle")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(viewModel.isWorking)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)

            if let err = omp.err, !err.isEmpty {
                Text(err)
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.red)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
            } else if omp.plugins.isEmpty {
                Divider().background(MagpieTheme.borderSubtle)
                Text(String(localized: "暂无已安装插件。"))
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.textMuted)
                    .padding(14)
            } else {
                ForEach(omp.plugins) { plug in
                    Divider().background(MagpieTheme.borderSubtle)
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 5) {
                                Text(plug.id)
                                    .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(MagpieTheme.textPrimary)
                                    .lineLimit(1)
                                if let ver = plug.version, !ver.isEmpty {
                                    MagpieStatusChip(text: ver, color: MagpieTheme.textSecondary)
                                }
                                if plug.marketplace == true {
                                    MagpieStatusChip(text: String(localized: "市场"), color: MagpieTheme.accent)
                                }
                                if plug.linked == true {
                                    MagpieStatusChip(text: String(localized: "链接"), color: MagpieTheme.cyan)
                                }
                            }
                            if let about = plug.about, !about.isEmpty {
                                Text(about)
                                    .font(.caption2)
                                    .foregroundStyle(MagpieTheme.textSecondary)
                                    .lineLimit(2)
                            }
                        }

                        Spacer(minLength: 4)

                        if omp.cli == true {
                            Button {
                                guard let client = app.client else { return }
                                Task { await viewModel.removeOmpPlugin(client: client, omp: omp.id, id: plug.id) }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 11))
                                    .foregroundStyle(MagpieTheme.red.opacity(0.85))
                            }
                            .buttonStyle(.plain)
                            .disabled(viewModel.isWorking)
                        }

                        Toggle("", isOn: Binding(
                            get: { plug.on },
                            set: { on in
                                guard let client = app.client else { return }
                                Task { await viewModel.setOmpPlugin(client: client, omp: omp.id, id: plug.id, on: on) }
                            }
                        ))
                        .labelsHidden()
                        .tint(MagpieTheme.green)
                        .disabled(viewModel.isWorking)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                }
            }
        }
        .magpieCard(padding: 0)
    }
}
