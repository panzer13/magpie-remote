import SwiftUI

// MARK: - 订阅账号实际应答模型检测（POST /api/served/stats & /api/served/check）

struct ProviderServedCheckSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let viewModel: ProvidersViewModel
    let provider: ProviderDTO

    @State private var stats: ServedStatsResponseDTO?
    @State private var probeResult: ServedCheckResponseDTO?
    @State private var selectedModel = ""
    @State private var isLoadingStats = true
    @State private var isChecking = false
    @State private var errorMessage: String?

    private var availableModels: [String] {
        var list = stats?.models ?? []
        if list.isEmpty {
            list = (provider.models ?? []).filter { $0.on != false }.map(\.id)
        }
        return list
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let error = errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(MagpieTheme.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(MagpieTheme.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    probeControlsCard

                    if let probeResult, let rows = probeResult.accounts, !rows.isEmpty {
                        probeResultsCard(rows)
                    }

                    if isLoadingStats && stats == nil {
                        ProgressView()
                            .padding(.vertical, 20)
                    } else if let accounts = stats?.accounts, !accounts.isEmpty {
                        statsHistoryCard(accounts)
                    } else {
                        Text(String(localized: "近 7 天暂无可比对的账号应答记录"))
                            .font(.subheadline)
                            .foregroundStyle(MagpieTheme.textSecondary)
                            .padding(.vertical, 12)
                    }
                }
                .padding(16)
                .magpieReadableContent()
            }
            .magpiePageBackground()
            .navigationTitle(String(localized: "账号实际模型检测"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "关闭")) { dismiss() }
                }
            }
            .task { await loadStats() }
        }
    }

    private var probeControlsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "主动探测"))
                .font(.headline)
                .foregroundStyle(MagpieTheme.textPrimary)
            Text(String(localized: "向该提供商下所有启用账号发送一次极短请求，核对响应头返回模型与输出速度是否存在降级。"))
                .font(.caption)
                .foregroundStyle(MagpieTheme.textSecondary)

            if !availableModels.isEmpty {
                Picker(String(localized: "探测模型"), selection: $selectedModel) {
                    ForEach(availableModels, id: \.self) { m in
                        Text(m).tag(m)
                    }
                }
                .pickerStyle(.menu)
            }

            Button {
                Task { await runProbe() }
            } label: {
                HStack(spacing: 8) {
                    if isChecking {
                        ProgressView().scaleEffect(0.8)
                    } else {
                        Image(systemName: "checkmark.seal.fill")
                    }
                    Text(String(localized: "立即检测全部账号"))
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(MagpieTheme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(isChecking || selectedModel.isEmpty)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .magpieCard()
    }

    private func probeResultsCard(_ rows: [ServedProbeDTO]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "探测结果"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MagpieTheme.textSecondary)
            ForEach(rows) { row in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.account)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(MagpieTheme.textPrimary)
                        if let served = row.served, !served.isEmpty {
                            Text(String(localized: "实际应答：\(served)"))
                                .font(.caption2.monospaced())
                                .foregroundStyle(row.moved == true ? MagpieTheme.amber : MagpieTheme.textSecondary)
                        }
                        if let err = row.error, !err.isEmpty {
                            Text(err)
                                .font(.caption2)
                                .foregroundStyle(MagpieTheme.red)
                        }
                    }
                    Spacer()
                    if row.ok {
                        if let tps = row.tps, tps > 0 {
                            Text(String(format: "%.1f tok/s", tps))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(row.unlike?.isEmpty == false ? MagpieTheme.amber : MagpieTheme.green)
                        } else {
                            MagpieStatusChip(text: String(localized: "正常"), color: MagpieTheme.green)
                        }
                    } else {
                        MagpieStatusChip(text: String(localized: "失败"), color: MagpieTheme.red)
                    }
                }
                .padding(12)
                .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .magpieCard()
    }

    private func statsHistoryCard(_ accounts: [ServedAccountDTO]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "近 7 天实际调用统计"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MagpieTheme.textSecondary)
            ForEach(accounts) { row in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(row.account) · \(row.model)")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(MagpieTheme.textPrimary)
                        HStack(spacing: 6) {
                            Text(String(localized: "\(row.n ?? 0) 次调用"))
                            if let moved = row.moved, moved > 0 {
                                Text(String(localized: "\(moved) 次被切换"))
                                    .foregroundStyle(MagpieTheme.amber)
                            }
                            if let served = row.served, !served.isEmpty {
                                Text(served)
                                    .font(.caption2.monospaced())
                            }
                        }
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textSecondary)
                    }
                    Spacer()
                    if let tps = row.tps, tps > 0 {
                        Text(String(format: "%.1f/s", tps))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(MagpieTheme.textPrimary)
                    }
                }
                .padding(12)
                .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .magpieCard()
    }

    private func loadStats() async {
        guard let client = app.client else { return }
        isLoadingStats = true
        stats = await viewModel.loadServedStats(client: client, providerID: provider.id)
        if selectedModel.isEmpty {
            selectedModel = availableModels.first ?? ""
        }
        isLoadingStats = false
    }

    private func runProbe() async {
        guard let client = app.client, !selectedModel.isEmpty else { return }
        isChecking = true
        errorMessage = nil
        probeResult = await viewModel.checkServed(client: client, providerID: provider.id, model: selectedModel)
        if probeResult == nil {
            errorMessage = viewModel.errorMessage
        }
        isChecking = false
    }
}
