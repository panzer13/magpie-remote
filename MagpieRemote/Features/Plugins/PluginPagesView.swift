import SwiftUI

/// 独立的「插件页面」主视图：
/// 上方聚合已启用插件提供的自定义页面与内嵌面板（支持 App 内 WKWebView 打开与排序）；
/// 下方直接复用已安装插件列表与功能设置（详情 / JSON options / 启停 / 更新 / 卸载）。
struct PluginPagesView: View {
    @State private var viewModel = PluginsViewModel()
    @State private var modals = PluginsModalState()
    @State private var activeWebTarget: PluginPageTarget?

    var body: some View {
        MagpieNavigationContainer {
            PluginPagesContentView(
                viewModel: viewModel,
                modals: $modals,
                activeWebTarget: $activeWebTarget
            )
        }
    }
}

private struct PluginPagesContentView: View {
    @Environment(AppModel.self) private var app
    var viewModel: PluginsViewModel
    @Binding var modals: PluginsModalState
    @Binding var activeWebTarget: PluginPageTarget?

    @State private var searchText = ""
    @State private var installedKind: PluginKindFilter = .all

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let error = viewModel.errorMessage {
                    PluginPagesErrorBanner(message: error)
                }

                PluginPagesListSection(
                    viewModel: viewModel,
                    onOpenTarget: { activeWebTarget = $0 }
                )

                PluginPagesInstalledSection(
                    viewModel: viewModel,
                    searchText: searchText,
                    installedKind: $installedKind,
                    modals: $modals
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .padding(.bottom, 28)
            .magpieReadableContent()
        }
        .magpiePageBackground()
        .searchable(text: $searchText, prompt: String(localized: "搜索已安装插件…"))
        .navigationTitle(String(localized: "插件页面"))
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    modals.showingRuntimeSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel(String(localized: "运行环境与镜像"))
            }

            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        modals.showingManualInstall = true
                    } label: {
                        Label(String(localized: "手动安装插件…"), systemImage: "plus")
                    }

                    Button {
                        if let client = app.client {
                            Task { await viewModel.checkUpdates(client: client) }
                        }
                    } label: {
                        Label(String(localized: "立即检查更新"), systemImage: "arrow.down.circle")
                    }
                    .disabled(viewModel.isOperating)

                    Button {
                        if let client = app.client {
                            Task { await reloadAll(client: client) }
                        }
                    } label: {
                        Label(String(localized: "刷新"), systemImage: "arrow.clockwise")
                    }
                    .disabled(viewModel.isLoading || viewModel.isOperating)
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .refreshable {
            if let client = app.client {
                await reloadAll(client: client)
            }
        }
        .task {
            if let client = app.client {
                await reloadAll(client: client)
            }
        }
        .onChange(of: viewModel.plugins.map { "\($0.spec)|\($0.off == true)|\($0.version ?? "")" }) { _, _ in
            guard let client = app.client else { return }
            Task {
                await viewModel.loadPages(client: client, syncTo: app)
                await viewModel.loadPanels(client: client, syncTo: app)
            }
        }
        .sheet(item: $activeWebTarget) { target in
            PluginPageWebSheet(target: target)
        }
        .sheet(item: $modals.detailTarget) { target in
            PluginDetailSheet(
                target: target,
                viewModel: viewModel,
                onOpenOptions: { modals.optionsPlugin = $0 },
                onRequestRemove: { modals.pendingRemoval = $0 }
            )
            .presentationDetents([.large])
        }
        .sheet(isPresented: $modals.showingManualInstall) {
            PluginManualInstallSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $modals.showingRuntimeSettings) {
            PluginRuntimeSettingsSheet(viewModel: viewModel)
        }
        .sheet(item: $modals.optionsPlugin) { plugin in
            PluginOptionsEditorSheet(plugin: plugin, viewModel: viewModel)
        }
        .confirmationDialog(
            String(localized: "卸载 \(modals.pendingRemoval?.displayName ?? String(localized: "插件"))？"),
            isPresented: Binding(
                get: { modals.pendingRemoval != nil },
                set: { if !$0 { modals.pendingRemoval = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(String(localized: "卸载"), role: .destructive) {
                if let plugin = modals.pendingRemoval, let client = app.client {
                    Task {
                        await viewModel.remove(client: client, spec: plugin.spec)
                        await viewModel.loadPages(client: client, syncTo: app)
                        await viewModel.loadPanels(client: client, syncTo: app)
                    }
                }
                modals.pendingRemoval = nil
            }
            Button(String(localized: "取消"), role: .cancel) { modals.pendingRemoval = nil }
        } message: {
            Text(String(localized: "插件提供的提供商、工具或页面会同时消失。"))
        }
    }

    private func reloadAll(client: MagpieAPIClient) async {
        async let pluginsTask: Void = viewModel.load(client: client)
        async let marketTask: Void = viewModel.loadMarket(client: client)
        async let updatesTask: Void = viewModel.loadUpdates(client: client)
        async let pagesTask: Void = viewModel.loadPages(client: client, syncTo: app)
        async let panelsTask: Void = viewModel.loadPanels(client: client, syncTo: app)
        _ = await (pluginsTask, marketTask, updatesTask, pagesTask, panelsTask)
    }
}

private struct PluginPagesErrorBanner: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.caption)
            Text(message)
                .font(.caption)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .foregroundStyle(MagpieTheme.red)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MagpieTheme.redSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct PluginPagesListSection: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    var viewModel: PluginsViewModel
    let onOpenTarget: (PluginPageTarget) -> Void

    private var pages: [PluginPageDTO] { viewModel.pluginPages }
    private var panels: [PluginPanelDTO] { viewModel.pluginPanels }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String(localized: "扩展页面与内嵌面板"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(MagpieTheme.textSecondary)
                Spacer()
                if !pages.isEmpty {
                    Text("\(pages.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(MagpieTheme.textMuted)
                }
            }
            .padding(.horizontal, 4)

            if pages.isEmpty && panels.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "rectangle.on.rectangle")
                        .font(.subheadline)
                        .foregroundStyle(MagpieTheme.textMuted)
                    Text(String(localized: "安装并启用提供页面的插件后，这里会自动展示并支持在 App 内直接打开。"))
                        .font(.caption)
                        .foregroundStyle(MagpieTheme.textSecondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MagpieTheme.card, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(MagpieTheme.borderSubtle, lineWidth: 0.8)
                )
            } else {
                if !pages.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                            pageRow(page, index: index, total: pages.count)
                            if index < pages.count - 1 {
                                Divider().background(MagpieTheme.borderSubtle).padding(.leading, 56)
                            }
                        }
                    }
                    .background(MagpieTheme.card, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(MagpieTheme.borderSubtle, lineWidth: 0.85)
                    )
                }

                if !panels.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Array(panels.enumerated()), id: \.element.id) { index, panel in
                            panelRow(panel)
                            if index < panels.count - 1 {
                                Divider().background(MagpieTheme.borderSubtle).padding(.leading, 56)
                            }
                        }
                    }
                    .background(MagpieTheme.card, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(MagpieTheme.borderSubtle, lineWidth: 0.85)
                    )
                }
            }
        }
    }

    private func pageRow(_ page: PluginPageDTO, index: Int, total: Int) -> some View {
        HStack(spacing: 11) {
            PluginLogoBadge(icon: page.icon ?? page.key, name: page.displayTitle, kind: .page, size: 32, cornerRadius: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(page.displayTitle)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(MagpieTheme.textPrimary)
                    .lineLimit(1)
                Text(page.spec)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(MagpieTheme.textMuted)
                    .lineLimit(1)
                if let replaces = page.replaces, !replaces.isEmpty {
                    Text(String(localized: "替代内置页面：\(replaces)"))
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textSecondary)
                }
            }
            Spacer()
            PluginActionPill(title: String(localized: "打开"), icon: "macwindow", style: .hairline) {
                onOpenTarget(PluginPageTarget(page: page))
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture {
            MagpieHaptics.light()
            onOpenTarget(PluginPageTarget(page: page))
        }
        .contextMenu {
            if total >= 2 {
                if index > 0 {
                    Button { movePage(from: index, to: index - 1) } label: {
                        Label(String(localized: "上移"), systemImage: "arrow.up")
                    }
                }
                if index < total - 1 {
                    Button { movePage(from: index, to: index + 1) } label: {
                        Label(String(localized: "下移"), systemImage: "arrow.down")
                    }
                }
            }
            if let base = app.activeURL,
               let url = PluginPageURLHelper.sameOriginURL(from: page.url, relativeTo: base) {
                Button { openURL(url) } label: {
                    Label(String(localized: "在浏览器中打开"), systemImage: "safari")
                }
            }
        }
    }

    private func panelRow(_ panel: PluginPanelDTO) -> some View {
        HStack(spacing: 11) {
            PluginLogoBadge(icon: nil, name: panel.displayTitle, kind: .page, size: 32, cornerRadius: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(panel.displayTitle)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(MagpieTheme.textPrimary)
                    .lineLimit(1)
                Text("\(panel.slot) · \(panel.spec)")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(MagpieTheme.textMuted)
                    .lineLimit(1)
            }
            Spacer()
            PluginActionPill(title: String(localized: "打开"), icon: "macwindow", style: .hairline) {
                onOpenTarget(PluginPageTarget(panel: panel))
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture {
            MagpieHaptics.light()
            onOpenTarget(PluginPageTarget(panel: panel))
        }
        .contextMenu {
            if let base = app.activeURL,
               let url = PluginPageURLHelper.sameOriginURL(from: panel.url, relativeTo: base) {
                Button { openURL(url) } label: {
                    Label(String(localized: "在浏览器中打开"), systemImage: "safari")
                }
            }
        }
    }

    private func movePage(from: Int, to: Int) {
        guard let client = app.client,
              from >= 0, from < pages.count,
              to >= 0, to < pages.count else { return }
        var reordered = pages.map(\.spec)
        let moved = reordered.remove(at: from)
        reordered.insert(moved, at: to)
        Task {
            _ = await viewModel.arrangePages(client: client, order: reordered, syncTo: app)
        }
    }
}

private struct PluginPagesInstalledSection: View {
    var viewModel: PluginsViewModel
    let searchText: String
    @Binding var installedKind: PluginKindFilter
    @Binding var modals: PluginsModalState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "已安装插件与功能设置"))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(MagpieTheme.textSecondary)
                .padding(.horizontal, 4)

            PluginsInstalledSection(
                viewModel: viewModel,
                searchText: searchText,
                kindFilter: $installedKind,
                onSelectDetail: { modals.detailTarget = $0 },
                onOpenOptions: { modals.optionsPlugin = $0 },
                onRequestRemove: { modals.pendingRemoval = $0 },
                onOpenRuntimeSettings: { modals.showingRuntimeSettings = true },
                onJumpToDiscover: { modals.showingManualInstall = true }
            )
        }
    }
}
