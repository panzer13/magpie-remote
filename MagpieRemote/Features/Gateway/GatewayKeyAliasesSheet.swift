import SwiftUI

/// 为网关密钥配置自定义模型别名（`/v1/models` 暴露别名并路由到对应真实模型）。
/// 仅从该 Key 自身允许使用的模型列表挑选，并预填该 Key 已显式挑选的模型行。
struct GatewayKeyAliasesSheet: View {
    let keyID: String
    var viewModel: GatewayViewModel

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    private struct AliasRow: Identifiable, Hashable {
        let id = UUID()
        var alias: String
        var target: String
        var isSeed: Bool
    }

    @State private var rows: [AliasRow] = []
    @State private var allowedModels: [GatewayModelDTO] = []
    @State private var isLoading = true
    @State private var isSaving = false
    @State private var localError: String?
    @State private var primed = false

    private var key: GatewayKeyDTO? {
        viewModel.keys.first { $0.id == keyID }
    }

    private var hasIncompleteRow: Bool {
        rows.contains { row in
            let hasAlias = !row.alias.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let hasTarget = !row.target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if row.isSeed && !hasAlias { return false }
            return hasAlias != hasTarget
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                if let localError {
                    Section {
                        Text(localError)
                            .font(.caption)
                            .foregroundStyle(MagpieTheme.red)
                    }
                }

                Section {
                    if isLoading && allowedModels.isEmpty {
                        ProgressView(String(localized: "加载可用模型…"))
                            .frame(maxWidth: .infinity)
                    } else if rows.isEmpty {
                        Text(String(localized: "点击下方「添加别名」为该 Key 允许的模型映射对外名称。"))
                            .font(.caption)
                            .foregroundStyle(MagpieTheme.textMuted)
                    } else {
                        ForEach($rows) { $row in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    TextField(String(localized: "对外模型名（如 my-gpt）"), text: $row.alias)
                                        .font(.system(size: 13, design: .monospaced))
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                    Button {
                                        rows.removeAll { $0.id == row.id }
                                    } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .foregroundStyle(MagpieTheme.red)
                                    }
                                    .buttonStyle(.plain)
                                }

                                Picker(String(localized: "映射到"), selection: $row.target) {
                                    Text(String(localized: "选择模型")).tag("")
                                    if !row.target.isEmpty,
                                       !allowedModels.contains(where: { $0.id == row.target }) {
                                        Text(row.target).tag(row.target)
                                    }
                                    ForEach(allowedModels) { m in
                                        Text(m.displayName).tag(m.id)
                                    }
                                }
                                .onChange(of: row.target) { _, _ in
                                    row.isSeed = false
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    Button {
                        rows.append(AliasRow(alias: "", target: "", isSeed: false))
                    } label: {
                        Label(String(localized: "添加别名"), systemImage: "plus.circle")
                    }
                    .disabled(allowedModels.isEmpty)
                } header: {
                    Text(String(localized: "模型别名映射"))
                } footer: {
                    Text(String(localized: "仅可从该 Key 有权访问的模型中选取目标；未填写别名的预置行不会保存。"))
                }
            }
            .navigationTitle(key.map { String(localized: "模型名称 · \($0.displayName)") } ?? String(localized: "模型名称"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        save()
                    } label: {
                        if isSaving {
                            ProgressView().controlSize(.small)
                        } else {
                            Text(String(localized: "保存")).fontWeight(.semibold)
                        }
                    }
                    .disabled(isSaving || hasIncompleteRow)
                }
            }
            .task {
                await loadInitial()
            }
        }
    }

    private func loadInitial() async {
        if !primed {
            primed = true
            var initial: [AliasRow] = (key?.aliases ?? [:])
                .sorted { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
                .map { AliasRow(alias: $0.key, target: $0.value, isSeed: false) }

            let existingTargets = Set(initial.map { $0.target.lowercased() })
            for m in key?.models ?? [] {
                if !m.contains("/") || m.contains("*") || m.lowercased().hasPrefix("re:") { continue }
                if existingTargets.contains(m.lowercased()) { continue }
                initial.append(AliasRow(alias: "", target: m, isSeed: true))
            }
            rows = initial
        }

        guard let client = app.client else {
            isLoading = false
            return
        }
        allowedModels = await viewModel.loadKeyModels(client: client, keyID: keyID)
        isLoading = false
    }

    private func save() {
        guard let client = app.client else { return }
        localError = nil
        var payload: [String: String] = [:]
        for row in rows {
            let alias = row.alias.trimmingCharacters(in: .whitespacesAndNewlines)
            let target = row.target.trimmingCharacters(in: .whitespacesAndNewlines)
            if alias.isEmpty && row.isSeed { continue }
            guard !alias.isEmpty, !target.isEmpty else {
                localError = String(localized: "请补全别名与目标模型，或删除空行。")
                return
            }
            payload[alias] = target
        }

        isSaving = true
        Task {
            let ok = await viewModel.setAliases(client: client, keyID: keyID, aliases: payload)
            isSaving = false
            if ok {
                dismiss()
            } else {
                localError = viewModel.errorMessage ?? String(localized: "保存失败")
            }
        }
    }
}
