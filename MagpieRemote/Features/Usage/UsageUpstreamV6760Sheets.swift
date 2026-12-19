import SwiftUI

// MARK: - 年度回顾（GET /api/usage/recap?year=）

struct UsageRecapSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let viewModel: UsageViewModel

    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var recap: UsageRecapDTO?
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let years = recap?.years, years.count > 1 {
                        Picker(String(localized: "年份"), selection: $selectedYear) {
                            ForEach(years, id: \.self) { year in
                                Text("\(String(year))").tag(year)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: selectedYear) { _, newYear in
                            Task { await load(year: newYear) }
                        }
                    }

                    if let error = errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(MagpieTheme.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(MagpieTheme.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    if isLoading && recap == nil {
                        ProgressView()
                            .padding(.top, 40)
                    } else if let recap, (recap.calls ?? 0) > 0 {
                        heroCard(recap)
                        if let models = recap.models, !models.isEmpty {
                            rankingCard(title: String(localized: "高频模型"), icon: "cpu.fill", tint: MagpieTheme.purple, items: models)
                        }
                        if let agents = recap.agents, !agents.isEmpty {
                            rankingCard(title: String(localized: "高频 Agent"), icon: "terminal.fill", tint: MagpieTheme.accent, items: agents)
                        }
                        if let providers = recap.providers, !providers.isEmpty {
                            rankingCard(title: String(localized: "高频提供商"), icon: "building.2.fill", tint: MagpieTheme.cyan, items: providers)
                        }
                    } else {
                        ContentUnavailableView(
                            String(localized: "暂无年度用量数据"),
                            systemImage: "calendar",
                            description: Text(String(localized: "该年份未记录到模型调用。"))
                        )
                    }
                }
                .padding(16)
                .magpieReadableContent()
            }
            .magpiePageBackground()
            .navigationTitle(String(localized: "年度回顾"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "关闭")) { dismiss() }
                }
            }
            .task { await load(year: selectedYear) }
        }
    }

    private func heroCard(_ recap: UsageRecapDTO) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(localized: "\(String(recap.year ?? selectedYear)) 年回顾"))
                    .font(.title2.bold())
                    .foregroundStyle(MagpieTheme.textPrimary)
                Spacer()
                if let from = recap.from, !from.isEmpty, let to = recap.to, !to.isEmpty {
                    Text("\(from) → \(to)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(MagpieTheme.textMuted)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                statTile(label: String(localized: "总调用"), value: "\(recap.calls ?? 0)", tint: MagpieTheme.accent)
                statTile(label: String(localized: "总 Token"), value: UsageDTO.formatTokens(recap.totalTokens), tint: MagpieTheme.purple)
                statTile(label: String(localized: "估算费用"), value: app.currency.formatSummary(recap.cost), tint: MagpieTheme.green)
                statTile(label: String(localized: "活跃天数"), value: "\(recap.days ?? 0)", tint: MagpieTheme.amber)
            }

            if let busiest = recap.busiest {
                HStack {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(MagpieTheme.amber)
                    Text(String(localized: "最忙一天：\(busiest.displayDate)"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(MagpieTheme.textSecondary)
                    Spacer()
                    Text(UsageDTO.formatTokens(busiest.tokens ?? 0))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(MagpieTheme.textPrimary)
                }
                .padding(.top, 4)
            }
        }
        .padding(16)
        .magpieCard()
    }

    private func statTile(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(MagpieTheme.textSecondary)
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func rankingCard(title: String, icon: String, tint: Color, items: [UsageRecapShareDTO]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            ForEach(items, id: \.stableID) { item in
                HStack(spacing: 10) {
                    MagpieIconView(icon: item.icon, name: item.displayName, size: 22, cornerRadius: 5)
                    Text(item.displayName)
                        .font(.subheadline)
                        .foregroundStyle(MagpieTheme.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Text(UsageDTO.formatTokens(item.tokens ?? 0))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(MagpieTheme.textSecondary)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .magpieCard()
    }

    private func load(year: Int) async {
        guard let client = app.client else { return }
        isLoading = true
        errorMessage = nil
        recap = await viewModel.loadRecap(client: client, year: year)
        if recap == nil {
            errorMessage = viewModel.errorMessage
        }
        isLoading = false
    }
}

// MARK: - 花费上限与预算卡片（GET /api/usage/spendcaps）

struct UsageSpendCapsCard: View {
    let cards: [SpendCapCardDTO]
    var currency: MagpieCurrency

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(String(localized: "花费上限与预算"), systemImage: "gauge.with.dots.needle.67percent")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MagpieTheme.textPrimary)

            ForEach(cards) { card in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        MagpieIconView(icon: card.icon, name: card.name, size: 20, cornerRadius: 5)
                        Text(card.key?.isEmpty == false ? "\(card.name) · \(card.key!)" : card.name)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(MagpieTheme.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        if card.held == true {
                            MagpieStatusChip(text: String(localized: "已暂停"), color: MagpieTheme.red)
                        } else if card.unknown == true {
                            MagpieStatusChip(text: String(localized: "未知"), color: MagpieTheme.amber)
                        }
                    }

                    ProgressView(value: min(card.ratio, 1.0))
                        .tint(card.held == true ? MagpieTheme.red : (card.ratio >= 0.85 ? MagpieTheme.amber : MagpieTheme.accent))

                    HStack {
                        Text("\(currency.formatSummary(card.spent)) / \(currency.formatSummary(card.amount))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(MagpieTheme.textSecondary)
                        Spacer()
                        if let period = card.period, !period.isEmpty {
                            Text(period)
                                .font(.caption2)
                                .foregroundStyle(MagpieTheme.textMuted)
                        }
                    }
                }
                .padding(12)
                .background(MagpieTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .magpieCard()
    }
}
