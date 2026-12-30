import SwiftUI
import UIKit

/// Settings：与官方 Web 端一致的设置中心，采用原生 Apple 分组卡片布局。
/// 各业务区块拆分为独立的轻量子视图结构体，避免深层泛型 `TupleView` 与长修饰符链叠加造成主线程栈溢出。
struct SettingsView: View {
    @Environment(AppModel.self) private var app
    @State private var viewModel = SettingsViewModel()
    @State private var modals = SettingsModalState()

    var body: some View {
        MagpieNavigationContainer {
            SettingsPageContent(viewModel: viewModel, modals: $modals)
                .modifier(
                    SettingsPresentationsModifier(
                        viewModel: viewModel,
                        modals: $modals
                    )
                )
        }
    }
}

// MARK: - 弹窗状态聚合

struct SettingsModalState: Sendable {
    var showingDisconnect = false
    var showingRestartConfirm = false
    var showingProxies = false
    var showingAlertChannels = false
    var showingAgentTuning = false
    var showingSecurity = false
    var showingPrivacyModel = false
    var showingBackupImport = false
    var showingAutoBackup = false
    var showingCloudSync = false
    var showingHelperModels = false
    var showingSearchAndCheckin = false
    var showingAdvancedGateway = false
    var showingServerWhatsNew = false
    var showingImageReader = false
    var showingRamUsage = false
    var showingNetworkAndRetry = false
    var showingBackupSheet = false
    var pendingBackupPath: String?
    var backupPath: String?
    var pendingBackupNotice: String?
    var backupNotice: String?
    var backupError: String?
    var showingDavsync = false
    var davsyncStatus: JSONValue?
    var davsyncResult: String?

    mutating func openBackupSheet() {
        pendingBackupPath = nil
        pendingBackupNotice = nil
        showingBackupSheet = true
    }

    mutating func handleBackupExported(path: String?) {
        handleBackupExported(path: path, notice: nil)
    }

    mutating func handleBackupExported(result: BackupExportResultDTO?) {
        guard let result else {
            handleBackupExported(path: nil, notice: nil)
            return
        }
        var lines: [String] = []
        if let path = result.path, !path.isEmpty {
            lines.append(path)
        }
        if let moved = result.signInsMoved, !moved.isEmpty {
            let names = moved.joined(separator: "、")
            lines.append(String(localized: "已迁出单机登录：\(names)（本机已停止使用，请仅在一台电脑导入此文件）"))
        }
        if let stay = result.signInsStay, !stay.isEmpty {
            let names = stay.joined(separator: "、")
            lines.append(String(localized: "以下单机登录留在当前电脑：\(names)（在目标电脑请重新登录，或勾选「迁移单机订阅登录」）"))
        }
        if let left = result.pluginsLeft, !left.isEmpty {
            let names = left.joined(separator: "、")
            lines.append(String(localized: "以下本地目录/文件插件未包含在备份中：\(names)"))
        }
        let notice = lines.isEmpty ? nil : lines.joined(separator: "\n\n")
        handleBackupExported(path: result.path, notice: notice)
    }

    private mutating func handleBackupExported(path: String?, notice: String?) {
        backupError = nil
        guard let path else {
            pendingBackupPath = nil
            pendingBackupNotice = nil
            return
        }
        if showingBackupSheet {
            pendingBackupPath = path
            pendingBackupNotice = notice
        } else {
            pendingBackupPath = nil
            pendingBackupNotice = nil
            backupPath = path
            backupNotice = notice
        }
    }

    mutating func handleBackupSheetDismissed() {
        if let pending = pendingBackupPath {
            pendingBackupPath = nil
            backupPath = pending
            backupNotice = pendingBackupNotice
            pendingBackupNotice = nil
        }
    }
}

// MARK: - 设置页主体滚动容器（独立结构体，保持极小值类型体积）

struct SettingsPageContent: View {
    @Environment(AppModel.self) private var app
    @Bindable var viewModel: SettingsViewModel
    @Binding var modals: SettingsModalState

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                SettingsServerHeroCard(viewModel: viewModel)
                SettingsStatusBannersView(
                    errorMessage: viewModel.errorMessage,
                    actionNotice: viewModel.actionNotice,
                    configBlocked: (viewModel.settings ?? app.state?.settings)?.configBlocked,
                    onRepairConfig: {
                        guard let client = app.client else { return }
                        Task { _ = await viewModel.repairConfig(client: client) }
                    }
                )
                SettingsAppearanceSectionView(
                    viewModel: viewModel,
                    onUpdateString: updateString,
                    onUpdateInt: updateInt
                )
                SettingsUsageSectionView(
                    viewModel: viewModel,
                    onUpdateString: updateString,
                    onUpdateInt: updateInt,
                    onUpdateBool: updateBool
                )
                SettingsNetworkSectionView(
                    viewModel: viewModel,
                    onUpdateBool: updateBool,
                    onOpenProxies: { modals.showingProxies = true },
                    onOpenAlertChannels: { modals.showingAlertChannels = true },
                    onOpenSecurity: { modals.showingSecurity = true }
                )
                SettingsModelsSectionView(
                    viewModel: viewModel,
                    onUpdateString: updateString,
                    onUpdateBool: updateBool,
                    onOpenAgentTuning: { modals.showingAgentTuning = true }
                )
                SettingsPrivacySectionView(
                    viewModel: viewModel,
                    onUpdateBool: updateBool,
                    onOpenPrivacyModel: { modals.showingPrivacyModel = true },
                    onOpenImageReader: { modals.showingImageReader = true }
                )
                SettingsObservabilitySectionView(viewModel: viewModel)
                SettingsBackupSectionView(
                    backupError: modals.backupError,
                    onOpenAutoBackup: { modals.showingAutoBackup = true },
                    onOpenBackup: { modals.openBackupSheet() },
                    onOpenImport: { modals.showingBackupImport = true }
                )
                SettingsUpstreamHubSectionView(
                    onOpenHelperModels: { modals.showingHelperModels = true },
                    onOpenSearchAndCheckin: { modals.showingSearchAndCheckin = true },
                    onOpenAdvancedGateway: { modals.showingAdvancedGateway = true },
                    onOpenNetworkAndRetry: { modals.showingNetworkAndRetry = true }
                )
                SettingsDavsyncSectionView(
                    davsyncStatus: modals.davsyncStatus,
                    davsyncResult: modals.davsyncResult,
                    onOpenDavsync: { modals.showingCloudSync = true }
                )
                SettingsAboutSectionView(
                    viewModel: viewModel,
                    onUpdateString: updateString,
                    onOpenServerWhatsNew: { modals.showingServerWhatsNew = true },
                    onOpenRamUsage: { modals.showingRamUsage = true },
                    onRequestRestart: { modals.showingRestartConfirm = true },
                    onRequestDisconnect: { modals.showingDisconnect = true }
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .padding(.bottom, 28)
            .magpieReadableContent()
        }
        .magpiePageBackground()
        .navigationTitle(String(localized: "设置"))
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .navigationBarTitleDisplayMode(.large)
        .task {
            if let client = app.client, viewModel.settings == nil {
                await viewModel.load(client: client)
                if let loaded = viewModel.settings {
                    app.syncSettings(loaded)
                }
            }
        }
        .refreshable {
            if let client = app.client {
                await viewModel.load(client: client)
                if let loaded = viewModel.settings {
                    app.syncSettings(loaded)
                }
            }
        }
        .overlay {
            if viewModel.isLoading && viewModel.settings == nil {
                ProgressView(String(localized: "读取设置…"))
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if viewModel.isSaving {
                    ProgressView().controlSize(.small)
                }
            }
        }
    }

    private func updateString(_ key: String, _ value: String) {
        performUpdate(key, value)
    }

    private func updateInt(_ key: String, _ value: Int) {
        performUpdate(key, value)
    }

    private func updateBool(_ key: String, _ value: Bool) {
        performUpdate(key, value)
    }

    private func performUpdate<V: Encodable & Sendable>(_ key: String, _ value: V) {
        guard let client = app.client else { return }
        MagpieHaptics.light()
        Task {
            await viewModel.update(client: client, key: key, value: value)
            if let updated = viewModel.settings {
                app.syncSettings(updated)
            }
            await app.refresh()
            MagpieHaptics.success()
        }
    }

    private func openDavsync() {
        modals.showingDavsync = true
        guard let client = app.client else { return }
        Task {
            if let status = await viewModel.davsync(client: client, action: "now") {
                modals.davsyncStatus = status
                modals.davsyncResult = status.string("error") ?? String(localized: "同步完成")
            }
        }
    }
}

// MARK: - 弹窗与告警修饰符（拆分修饰符链，消除重复嵌套与 Sheet/Alert 竞争）

private struct SettingsPresentationsModifier: ViewModifier {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel
    @Binding var modals: SettingsModalState

    func body(content: Content) -> some View {
        content
            .modifier(SettingsAlertsModifier(viewModel: viewModel, modals: $modals))
            .modifier(SettingsSheetsModifier(viewModel: viewModel, modals: $modals, app: app))
    }
}

private struct SettingsAlertsModifier: ViewModifier {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel
    @Binding var modals: SettingsModalState

    func body(content: Content) -> some View {
        content
            .alert(String(localized: "断开当前连接？"), isPresented: $modals.showingDisconnect) {
                Button(String(localized: "断开"), role: .destructive) {
                    app.disconnect()
                }
                Button(String(localized: "取消"), role: .cancel) {}
            } message: {
                Text(String(localized: "断开后需要重新选择服务器并输入 Web Key。"))
            }
            .alert(String(localized: "重启 magpie 服务端？"), isPresented: $modals.showingRestartConfirm) {
                Button(String(localized: "立即重启"), role: .destructive) {
                    guard let client = app.client else { return }
                    Task { _ = await viewModel.restartServer(client: client) }
                }
                Button(String(localized: "取消"), role: .cancel) {}
            } message: {
                Text(String(localized: "服务端将重新启动，正在进行的请求可能短暂中断。"))
            }
            .alert(
                String(localized: "备份已导出"),
                isPresented: Binding(
                    get: { modals.backupPath != nil },
                    set: {
                        if !$0 {
                            modals.backupPath = nil
                            modals.backupNotice = nil
                        }
                    }
                )
            ) {
                Button(String(localized: "复制路径")) {
                    if let path = modals.backupPath {
                        UIPasteboard.general.string = path
                    }
                    modals.backupPath = nil
                    modals.backupNotice = nil
                }
                Button(String(localized: "完成"), role: .cancel) {
                    modals.backupPath = nil
                    modals.backupNotice = nil
                }
            } message: {
                Text(modals.backupNotice ?? modals.backupPath ?? "")
            }
    }
}

private struct SettingsSheetsModifier: ViewModifier {
    let viewModel: SettingsViewModel
    @Binding var modals: SettingsModalState
    let app: AppModel

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $modals.showingProxies) {
                ProxiesSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingAlertChannels) {
                SettingsAlertChannelsSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingAgentTuning) {
                SettingsAgentTuningSheet(viewModel: viewModel)
            }
            .sheet(
                isPresented: $modals.showingBackupSheet,
                onDismiss: {
                    modals.handleBackupSheetDismissed()
                }
            ) {
                BackupExportSheet(
                    onExportWithMove: { passphrase, keys, signIns, moveSignIns, usage in
                        guard let client = app.client else { return nil }
                        let result = await viewModel.exportBackup(
                            client: client,
                            passphrase: passphrase,
                            includeKeys: keys,
                            includeSignIns: signIns,
                            includeUsage: usage,
                            moveSignIns: moveSignIns
                        )
                        if let result {
                            modals.handleBackupExported(result: result)
                        } else {
                            modals.backupError = viewModel.errorMessage ?? String(localized: "导出失败")
                        }
                        return result
                    }
                )
            }
            .sheet(isPresented: $modals.showingDavsync) {
                DavsyncSheet(
                    status: modals.davsyncStatus,
                    onSave: { url, user, pass in
                        guard let client = app.client else { return false }
                        let body: [String: Any] = ["url": url, "user": user, "pass": pass]
                        let result = await viewModel.davsync(client: client, action: "save", body: body)
                        modals.davsyncStatus = result
                        return result != nil
                    },
                    onSync: {
                        guard let client = app.client else { return false }
                        let result = await viewModel.davsync(client: client, action: "now")
                        modals.davsyncStatus = result
                        return result != nil
                    },
                    onOff: {
                        guard let client = app.client else { return false }
                        let result = await viewModel.davsync(client: client, action: "off")
                        modals.davsyncStatus = result
                        return result != nil
                    }
                )
            }
            .modifier(SettingsExtendedSheetsModifier(viewModel: viewModel, modals: $modals))
    }
}

private struct SettingsExtendedSheetsModifier: ViewModifier {
    var viewModel: SettingsViewModel
    @Binding var modals: SettingsModalState

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $modals.showingSecurity) {
                SettingsSecuritySheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingPrivacyModel) {
                SettingsPrivacyModelSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingBackupImport) {
                SettingsBackupImportSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingServerWhatsNew) {
                SettingsServerWhatsNewSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingAutoBackup) {
                SettingsAutoBackupSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingCloudSync) {
                SettingsCloudSyncSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingHelperModels) {
                SettingsHelperModelsSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingSearchAndCheckin) {
                SettingsSearchAndCheckinSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingAdvancedGateway) {
                SettingsAdvancedGatewayAndAlertsSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingImageReader) {
                SettingsImageReaderSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingRamUsage) {
                SettingsRamUsageSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $modals.showingNetworkAndRetry) {
                SettingsNetworkAndRetrySheet(viewModel: viewModel)
            }
    }
}

// MARK: - 服务器头部与提示横幅

private struct SettingsServerHeroCard: View {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    private var resolvedInstanceName: String {
        if let name = settings?.name, !name.isEmpty {
            return name
        }
        if let nameEnv = settings?.nameEnv, !nameEnv.isEmpty {
            return nameEnv
        }
        return app.activeName.isEmpty ? String(localized: "服务器") : app.activeName
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(MagpieTheme.accent.gradient)
                        .frame(width: 42, height: 42)
                    Image(systemName: "bird.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(resolvedInstanceName)
                            .font(.headline)
                            .foregroundStyle(MagpieTheme.textPrimary)
                        if app.isConnected {
                            HStack(spacing: 4) {
                                MagpiePulseDot(color: MagpieTheme.green)
                                Text(String(localized: "已连接"))
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(MagpieTheme.greenSoft, in: Capsule())
                            .foregroundStyle(MagpieTheme.green)
                        } else {
                            MagpieStatusChip(
                                text: String(localized: "离线"),
                                color: MagpieTheme.amber
                            )
                        }
                    }

                    if let url = app.activeURL {
                        Text(url.absoluteString)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(MagpieTheme.textMuted)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)
            }

            Divider().background(MagpieTheme.borderSubtle)

            HStack(spacing: 0) {
                serverStat(String(localized: "版本"), settings?.version ?? "—")
                Spacer()
                serverStat(String(localized: "网关"), settings?.gateway ?? "—")
            }
        }
        .magpieLiquidCard(padding: 16, cornerRadius: 20)
    }

    private func serverStat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(MagpieTheme.textMuted)
            Text(value)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(MagpieTheme.textSecondary)
                .lineLimit(1)
        }
    }
}

private struct SettingsStatusBannersView: View {
    let errorMessage: String?
    let actionNotice: String?
    let configBlocked: String?
    let onRepairConfig: () -> Void

    var body: some View {
        if let blocked = configBlocked, !blocked.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.trianglebadge.exclamationmark.fill")
                        .foregroundStyle(MagpieTheme.amber)
                    Text(String(localized: "配置目录不可写：\(blocked)"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(MagpieTheme.textPrimary)
                }
                Button(String(localized: "修复配置目录权限")) {
                    onRepairConfig()
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .magpieCard(padding: 12)
        }
        if let error = errorMessage {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text(error)
            }
            .font(.caption)
            .foregroundStyle(MagpieTheme.red)
            .frame(maxWidth: .infinity, alignment: .leading)
            .magpieCard(padding: 12)
        }
        if let notice = actionNotice {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                Text(notice)
            }
            .font(.caption)
            .foregroundStyle(MagpieTheme.green)
            .frame(maxWidth: .infinity, alignment: .leading)
            .magpieCard(padding: 12)
        }
    }
}

// MARK: - 外观与语言

private struct SettingsAppearanceSectionView: View {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel
    let onUpdateString: @MainActor @Sendable (String, String) -> Void
    let onUpdateInt: @MainActor @Sendable (String, Int) -> Void

    @State private var instanceNameDraft = ""
    @State private var instanceNameEdited = false
    @State private var timeZoneDraft = ""
    @State private var timeZoneEdited = false

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    private var loadedSettings: SettingsDTO? {
        viewModel.settings
    }

    private var instancePlaceholder: String {
        if let envName = settings?.nameEnv, !envName.isEmpty {
            return envName
        }
        return String(localized: "例如 Home Mac / Studio")
    }

    var body: some View {
        SettingsSectionContainer(String(localized: "外观与语言"), icon: "paintbrush.fill", tint: MagpieTheme.accent) {
            SettingsFieldRowView(
                title: String(localized: "实例名称"),
                subtitle: String(localized: "用于在浏览器标签页与多实例中区分这台 magpie"),
                icon: "tag.fill",
                tint: MagpieTheme.accent,
                placeholder: instancePlaceholder,
                text: Binding(
                    get: { instanceNameDraft },
                    set: {
                        instanceNameEdited = true
                        instanceNameDraft = $0
                    }
                ),
                isSecret: false
            ) {
                onUpdateString("name", instanceNameDraft.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            SettingsRowDividerView()
            SettingsThemeRowView(
                selection: SettingsBindings.string(from: settings, key: "theme", fallback: "system", onSet: onUpdateString)
            )
            SettingsRowDividerView()
            SettingsStringPickerRowView(
                title: String(localized: "界面语言"),
                subtitle: String(localized: "服务端 Web UI 的显示语言"),
                icon: "globe",
                tint: MagpieTheme.cyan,
                selection: SettingsBindings.string(from: settings, key: "lang", fallback: "system", onSet: onUpdateString),
                options: [
                    ("system", String(localized: "跟随系统")),
                    ("zh", "简体中文"),
                    ("zh-TW", "繁體中文"),
                    ("en", "English"),
                    ("ja", "日本語"),
                    ("ko", "한국어"),
                    ("de", "Deutsch")
                ]
            )
            SettingsRowDividerView()
            SettingsIntPickerRowView(
                title: String(localized: "文字大小"),
                subtitle: String(localized: "缩放 Web UI 的字号"),
                icon: "textformat.size",
                tint: MagpieTheme.amber,
                selection: SettingsBindings.int(from: settings, key: "textSize", fallback: 100, onSet: onUpdateInt),
                options: [
                    (90, String(localized: "紧凑")),
                    (100, String(localized: "标准")),
                    (110, String(localized: "较大")),
                    (120, String(localized: "特大"))
                ]
            )
            SettingsRowDividerView()
            SettingsStringPickerRowView(
                title: String(localized: "对比度"),
                subtitle: String(localized: "Web UI 的界面对比度"),
                icon: "circle.righthalf.filled",
                tint: MagpieTheme.purple,
                selection: SettingsBindings.string(from: settings, key: "contrast", fallback: "", onSet: onUpdateString),
                options: [
                    ("", String(localized: "跟随系统")),
                    ("normal", String(localized: "标准")),
                    ("more", String(localized: "更高对比度"))
                ]
            )
            SettingsRowDividerView()
            SettingsFieldRowView(
                title: String(localized: "时区"),
                subtitle: String(localized: "例如 Asia/Shanghai；留空跟随服务器系统时区"),
                icon: "clock.badge.checkmark",
                tint: MagpieTheme.cyan,
                placeholder: TimeZone.current.identifier,
                text: Binding(
                    get: { timeZoneDraft },
                    set: {
                        timeZoneEdited = true
                        timeZoneDraft = $0
                    }
                ),
                isSecret: false
            ) {
                onUpdateString("timeZone", timeZoneDraft.trimmingCharacters(in: .whitespacesAndNewlines))
            }
        }
        .onAppear {
            syncDrafts(from: loadedSettings ?? settings)
        }
        .onChange(of: loadedSettings) { _, newValue in
            syncDrafts(from: newValue)
        }
    }

    private func syncDrafts(from source: SettingsDTO?) {
        guard let source else { return }
        if !instanceNameEdited {
            instanceNameDraft = source.name ?? ""
        }
        if !timeZoneEdited {
            timeZoneDraft = source.timeZone ?? ""
        }
    }
}

struct SettingsThemeRowView: View {
    let selection: Binding<String>

    static func normalizedTheme(_ raw: String) -> String {
        switch raw {
        case "light", "dark", "system":
            return raw
        default:
            return "system"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 12) {
                SettingsGlyphView(icon: "circle.lefthalf.filled", tint: MagpieTheme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "主题外观"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(MagpieTheme.textPrimary)
                    Text(String(localized: "跟随系统、浅色或深色"))
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                }
                Spacer()
            }

            Picker(
                "",
                selection: Binding(
                    get: { Self.normalizedTheme(selection.wrappedValue) },
                    set: { selection.wrappedValue = $0 }
                )
            ) {
                Text(String(localized: "跟随系统")).tag("system")
                Text(String(localized: "浅色")).tag("light")
                Text(String(localized: "深色")).tag("dark")
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

// MARK: - 用量与货币

private struct SettingsUsageSectionView: View {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel
    let onUpdateString: @MainActor @Sendable (String, String) -> Void
    let onUpdateInt: @MainActor @Sendable (String, Int) -> Void
    let onUpdateBool: @MainActor @Sendable (String, Bool) -> Void

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    var body: some View {
        SettingsSectionContainer(String(localized: "用量与货币"), icon: "chart.pie.fill", tint: MagpieTheme.green) {
            SettingsStringPickerRowView(
                title: String(localized: "计价货币"),
                subtitle: String(localized: "费用与总额的显示货币"),
                icon: app.currency.circleFillIcon,
                tint: MagpieTheme.green,
                selection: SettingsBindings.string(from: settings, key: "currency", fallback: "usd", onSet: onUpdateString),
                options: [
                    ("usd", String(localized: "美元 $")),
                    ("cny", String(localized: "人民币 ¥"))
                ]
            )
            SettingsRowDividerView()
            SettingsIntPickerRowView(
                title: String(localized: "每日统计切分时间"),
                subtitle: String(localized: "用量图表与每日额度的切分整点"),
                icon: "clock.fill",
                tint: MagpieTheme.cyan,
                selection: SettingsBindings.int(from: settings, key: "dayStart", fallback: 0, onSet: onUpdateInt),
                options: (0...6).map { ($0, String(format: "%02d:00", $0)) }
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "显示剩余额度"),
                subtitle: String(localized: "配额显示为剩余量而非已用量"),
                icon: "gauge.with.dots.needle.33percent",
                tint: MagpieTheme.amber,
                isOn: SettingsBindings.bool(from: settings, key: "quotaLeft", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "中文数字单位"),
                subtitle: String(localized: "使用万 / 亿显示较大的计数"),
                icon: "character.book.closed.fill",
                tint: MagpieTheme.purple,
                isOn: SettingsBindings.bool(from: settings, key: "chineseUnits", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "输入列不含缓存"),
                subtitle: String(localized: "请求明细的输入列仅统计未命中缓存的 Token"),
                icon: "tray.and.arrow.down",
                tint: MagpieTheme.accent,
                isOn: SettingsBindings.bool(from: settings, key: "inUncached", fallback: false, onSet: onUpdateBool)
            )
            if settings?.quotaReads != "asked" {
                SettingsRowDividerView()
                SettingsIntPickerRowView(
                    title: String(localized: "后台自动刷新额度"),
                    subtitle: String(localized: "按固定间隔在后台读取配额，面板与告警共用"),
                    icon: "arrow.clockwise.circle.fill",
                    tint: MagpieTheme.green,
                    selection: Binding(
                        get: { settings?.quotaEvery ?? 0 },
                        set: { every in
                            guard let client = app.client else { return }
                            Task {
                                if await viewModel.setQuotaEvery(client: client, every: every),
                                   let updated = viewModel.settings {
                                    app.syncSettings(updated)
                                }
                            }
                        }
                    ),
                    options: [
                        (0, String(localized: "关闭")),
                        (5, String(localized: "5 分钟")),
                        (10, String(localized: "10 分钟")),
                        (15, String(localized: "15 分钟")),
                        (20, String(localized: "20 分钟")),
                        (30, String(localized: "30 分钟"))
                    ]
                )
            }
            SettingsRowDividerView()
            SettingsStringPickerRowView(
                title: String(localized: "Claude 额度读取时机"),
                subtitle: String(localized: "仅影响 Claude 订阅，其余供应商沿用全局设置"),
                icon: "sparkles",
                tint: MagpieTheme.purple,
                selection: Binding(
                    get: { settings?.claudeReads ?? "" },
                    set: { value in
                        guard let client = app.client else { return }
                        Task {
                            if await viewModel.setQuotaReads(client: client, claude: value),
                               let updated = viewModel.settings {
                                app.syncSettings(updated)
                            }
                        }
                    }
                ),
                options: [
                    ("", String(localized: "自动")),
                    ("asked", String(localized: "仅手动查询"))
                ]
            )
            SettingsRowDividerView()
            SettingsIntPickerRowView(
                title: String(localized: "额度卡片列数"),
                subtitle: String(localized: "宽屏/iPad 下的每行卡片列数"),
                icon: "square.grid.2x2.fill",
                tint: MagpieTheme.cyan,
                selection: SettingsBindings.int(from: settings, key: "cardColumns", fallback: 0, onSet: onUpdateInt),
                options: [
                    (0, String(localized: "自动")),
                    (1, "1"),
                    (2, "2"),
                    (3, "3"),
                    (4, "4")
                ]
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "每日签到失败通知"),
                subtitle: String(localized: "连续失败或需手动处理时推送提醒"),
                icon: "bell.badge.fill",
                tint: MagpieTheme.amber,
                isOn: Binding(
                    get: { !(settings?.checkinAlertOff ?? false) },
                    set: { on in onUpdateBool("checkinAlertOff", !on) }
                )
            )
            SettingsRowDividerView()
            cardDetailsRow
        }
    }

    private var cardDetailsRow: some View {
        let canonical: [(id: String, label: String)] = [
            ("pace", String(localized: "节奏值")),
            ("whole", String(localized: "整周期估算")),
            ("cost", String(localized: "估算 API 价")),
            ("resets", String(localized: "重置卡行")),
            ("credits", String(localized: "使用积分"))
        ]
        let hidden = Set(settings?.cardHide ?? [])
        let shown = canonical.filter { !hidden.contains($0.id) }
        let summary: String = {
            if shown.count == canonical.count { return String(localized: "全部显示") }
            if shown.isEmpty { return String(localized: "仅重置时间") }
            return shown.map(\.label).joined(separator: " · ")
        }()

        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(MagpieTheme.amberSoft)
                    .frame(width: 30, height: 30)
                Image(systemName: "eye.slash.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(MagpieTheme.amber)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "额度卡片详情显示"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(MagpieTheme.textPrimary)
                Text(String(localized: "选择卡片上保留的明细与重置次数行"))
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.textMuted)
            }
            Spacer()
            Menu {
                ForEach(canonical, id: \.id) { part in
                    let isShown = !hidden.contains(part.id)
                    Button {
                        guard let client = app.client else { return }
                        var nextHidden = hidden
                        if isShown { nextHidden.insert(part.id) } else { nextHidden.remove(part.id) }
                        let ordered = canonical.map(\.id).filter { nextHidden.contains($0) }
                        Task {
                            await viewModel.update(client: client, key: "cardHide", value: ordered)
                            if let updated = viewModel.settings {
                                app.syncSettings(updated)
                            }
                        }
                    } label: {
                        if isShown {
                            Label(part.label, systemImage: "checkmark")
                        } else {
                            Text(part.label)
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(summary)
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(MagpieTheme.accent)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

// MARK: - 网络与共享

private struct SettingsNetworkSectionView: View {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel
    let onUpdateBool: @MainActor @Sendable (String, Bool) -> Void
    let onOpenProxies: () -> Void
    let onOpenAlertChannels: () -> Void
    let onOpenSecurity: () -> Void

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    var body: some View {
        SettingsSectionContainer(String(localized: "网络与共享"), icon: "network", tint: MagpieTheme.cyan) {
            SettingsToggleRowView(
                title: String(localized: "局域网共享"),
                subtitle: String(localized: "允许局域网设备通过 Gateway Key 访问"),
                icon: "wifi.router.fill",
                tint: MagpieTheme.cyan,
                isOn: SettingsBindings.bool(from: settings, key: "lan", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "记录网关对话"),
                subtitle: String(localized: "为 Sessions 与用量统计保留请求内容"),
                icon: "bubble.left.and.text.bubble.right.fill",
                tint: MagpieTheme.accent,
                isOn: SettingsBindings.bool(from: settings, key: "gatewayConversations", fallback: true, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "保持系统唤醒"),
                subtitle: String(localized: "magpie 运行时阻止机器休眠，避免网关中断"),
                icon: "cup.and.saucer.fill",
                tint: MagpieTheme.green,
                isOn: SettingsBindings.bool(
                    from: settings,
                    key: "keepAwake",
                    fallback: false,
                    onSet: onUpdateBool
                )
            )
            if let keyID = settings?.lanKeyId, !keyID.isEmpty {
                SettingsRowDividerView()
                SettingsCopyRowView(
                    title: String(localized: "LAN 默认密钥 ID"),
                    value: keyID,
                    icon: "key.fill",
                    tint: MagpieTheme.amber
                )
            }
            if let proxyNow = settings?.proxyNow, !proxyNow.isEmpty {
                SettingsRowDividerView()
                SettingsInfoRowView(
                    title: String(localized: "当前默认代理"),
                    value: proxyNow,
                    icon: "network",
                    tint: MagpieTheme.cyan
                )
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "命名代理 (HTTP / SOCKS5 / SSH)"),
                subtitle: String(localized: "管理已保存的代理与 SSH 转发隧道"),
                icon: "network.badge.shield.half.filled",
                tint: MagpieTheme.purple,
                action: onOpenProxies
            ) {
                let count = settings?.proxies?.count ?? 0
                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(MagpieTheme.textSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(MagpieTheme.pill, in: Capsule())
                }
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "推送告警通道 (Telegram / Discord)"),
                subtitle: String(localized: "配置配额或异常通知的 Telegram、Discord 与 Pushover 通道"),
                icon: "bell.badge.fill",
                tint: MagpieTheme.amber,
                action: onOpenAlertChannels
            ) {
                if settings?.telegramSet == true || settings?.discordSet == true || settings?.pushoverSet == true {
                    MagpieStatusChip(text: String(localized: "已配置"), color: MagpieTheme.green)
                }
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "安全、证书与上游远程"),
                subtitle: String(localized: "管理 HTTPS、mTLS 客户端证书、Passkeys 与上级远程节点"),
                icon: "lock.shield.fill",
                tint: MagpieTheme.green,
                action: onOpenSecurity
            ) {
                if settings?.mtls == true {
                    MagpieStatusChip(text: "mTLS", color: MagpieTheme.green)
                }
            }
        }
    }
}

// MARK: - 模型与优化（拆分为两个轻量分组，杜绝 20+ 子项巨型 TupleView）

private struct SettingsModelsSectionView: View {
    let viewModel: SettingsViewModel
    let onUpdateString: @MainActor @Sendable (String, String) -> Void
    let onUpdateBool: @MainActor @Sendable (String, Bool) -> Void
    let onOpenAgentTuning: () -> Void

    var body: some View {
        SettingsSectionContainer(String(localized: "模型与优化"), icon: "cpu.fill", tint: MagpieTheme.purple) {
            SettingsClaudeModelsSubgroup(
                viewModel: viewModel,
                onUpdateString: onUpdateString,
                onUpdateBool: onUpdateBool
            )
            SettingsRowDividerView()
            SettingsCodexGatewayModelsSubgroup(
                viewModel: viewModel,
                onUpdateString: onUpdateString,
                onUpdateBool: onUpdateBool,
                onOpenAgentTuning: onOpenAgentTuning
            )
        }
    }
}

private struct SettingsClaudeModelsSubgroup: View {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel
    let onUpdateString: @MainActor @Sendable (String, String) -> Void
    let onUpdateBool: @MainActor @Sendable (String, Bool) -> Void

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    private var cacheTTLValue: String {
        settings?.claudeCacheKnobs?.first { $0.knob == "cache_ttl" }?.value ?? ""
    }

    var body: some View {
        if let vision = settings?.visionAutoModel, !vision.isEmpty {
            SettingsInfoRowView(
                title: String(localized: "默认视觉模型"),
                value: vision,
                icon: "photo.on.rectangle.angled",
                tint: MagpieTheme.purple
            )
            SettingsRowDividerView()
        }

        SettingsToggleRowView(
            title: String(localized: "Claude 提示词缓存"),
            subtitle: String(localized: "保持缓存活跃以降低 Token 费用"),
            icon: "bolt.horizontal.circle.fill",
            tint: MagpieTheme.amber,
            isOn: SettingsBindings.bool(from: settings, key: "claudeCache", fallback: true, onSet: onUpdateBool)
        )
        SettingsRowDividerView()
        SettingsStringPickerRowView(
            title: String(localized: "Claude 缓存时长"),
            subtitle: String(localized: "提示词缓存 TTL（cache_ttl）"),
            icon: "clock.fill",
            tint: MagpieTheme.amber,
            selection: Binding(
                get: { cacheTTLValue },
                set: { value in
                    guard let client = app.client else { return }
                    Task {
                        await viewModel.setClaudeCache(
                            client: client,
                            knob: "cache_ttl",
                            value: value
                        )
                    }
                }
            ),
            options: [
                ("", String(localized: "默认（5 分钟）")),
                ("1h", String(localized: "1 小时"))
            ]
        )
        SettingsRowDividerView()
        SettingsToggleRowView(
            title: String(localized: "保留 Claude 署名"),
            subtitle: String(localized: "在提交与 PR 中保留自动署名"),
            icon: "signature",
            tint: MagpieTheme.textSecondary,
            isOn: Binding(
                get: { (settings?.claudeAttributionRaw ?? "on") != "off" },
                set: { onUpdateString("claudeAttribution", $0 ? "on" : "off") }
            )
        )
        SettingsRowDividerView()
        SettingsToggleRowView(
            title: String(localized: "Claude 禁用额外付费额度"),
            subtitle: String(localized: "订阅额度用尽后直接跳过，不触发 Anthropic Extra Usage 扣费"),
            icon: "creditcard.trianglebadge.exclamationmark",
            tint: MagpieTheme.amber,
            isOn: SettingsBindings.bool(from: settings, key: "claudeNoExtraUsage", fallback: false, onSet: onUpdateBool)
        )
        SettingsRowDividerView()
        SettingsToggleRowView(
            title: String(localized: "不支持地区暂停 Claude 请求"),
            subtitle: String(localized: "当检测到网络出口不在 Anthropic 支持地区时暂缓发往 Claude 订阅的请求"),
            icon: "globe.badge.chevron.backward",
            tint: MagpieTheme.red,
            isOn: SettingsBindings.bool(from: settings, key: "claudeRegionHold", fallback: false, onSet: onUpdateBool)
        )
    }
}

private struct SettingsCodexGatewayModelsSubgroup: View {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel
    let onUpdateString: @MainActor @Sendable (String, String) -> Void
    let onUpdateBool: @MainActor @Sendable (String, Bool) -> Void
    let onOpenAgentTuning: () -> Void

    @State private var codexSuggestionsDraft = ""
    @State private var codexSuggestionsEdited = false

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    private var loadedSettings: SettingsDTO? {
        viewModel.settings
    }

    private var compactWindowLabel: String {
        if let at = settings?.compactAt, at > 0 {
            return String(localized: "在 \(UsageDTO.formatTokens(at)) 处压缩")
        }
        return String(localized: "在 272K 处压缩")
    }

    var body: some View {
        SettingsStringPickerRowView(
            title: String(localized: "生图默认分辨率"),
            subtitle: String(localized: "Image MCP 未指定尺寸时的默认清晰度"),
            icon: "photo.fill",
            tint: MagpieTheme.purple,
            selection: SettingsBindings.string(from: settings, key: "imageResolution", fallback: "", onSet: onUpdateString),
            options: [
                ("", String(localized: "模型默认")),
                ("1K", "1K"),
                ("2K", "2K"),
                ("4K", "4K")
            ]
        )
        SettingsRowDividerView()
        SettingsStringPickerRowView(
            title: String(localized: "长对话窗口"),
            subtitle: String(localized: "控制告知 Agent 的上下文窗口：工作窗口压缩、模型默认窗口或最大完整窗口"),
            icon: "rectangle.expand.vertical",
            tint: MagpieTheme.cyan,
            selection: Binding(
                get: {
                    if settings?.fullContext == true {
                        return settings?.defaultWindow == true ? "default" : "full"
                    }
                    return "compact"
                },
                set: { mode in
                    guard let client = app.client else { return }
                    MagpieHaptics.light()
                    Task {
                        let ok: Bool
                        switch mode {
                        case "default":
                            ok = await viewModel.setFullContext(client: client, on: true, defaultWindow: true)
                        case "full":
                            ok = await viewModel.setFullContext(client: client, on: true, defaultWindow: false)
                        default:
                            ok = await viewModel.setFullContext(client: client, on: false, defaultWindow: false)
                        }
                        if ok, let updated = viewModel.settings {
                            app.syncSettings(updated)
                            MagpieHaptics.success()
                        }
                    }
                }
            ),
            options: [
                ("compact", compactWindowLabel),
                ("default", String(localized: "默认窗口")),
                ("full", String(localized: "完整窗口"))
            ]
        )
        SettingsRowDividerView()
        SettingsToggleRowView(
            title: String(localized: "Codex 多 Agent V1"),
            subtitle: String(localized: "Codex 的 OpenAI 模型声明 multi-agent V1"),
            icon: "person.3.fill",
            tint: MagpieTheme.purple,
            isOn: SettingsBindings.bool(from: settings, key: "codexAgentsV1", fallback: false, onSet: onUpdateBool)
        )
        SettingsRowDividerView()
        SettingsFieldRowView(
            title: String(localized: "Codex 提示词建议模型"),
            subtitle: String(localized: "后台 ambient_suggestions 使用的模型 ID，留空沿用 Codex 默认"),
            icon: "sparkles",
            tint: MagpieTheme.cyan,
            placeholder: "provider/model",
            text: Binding(
                get: { codexSuggestionsDraft },
                set: {
                    codexSuggestionsEdited = true
                    codexSuggestionsDraft = $0
                }
            ),
            isSecret: false
        ) {
            guard let client = app.client else { return }
            let trimmed = codexSuggestionsDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            Task {
                await viewModel.setCodexSuggestions(client: client, model: trimmed)
            }
        }
        .onAppear {
            if !codexSuggestionsEdited, let src = loadedSettings ?? settings {
                codexSuggestionsDraft = src.codexSuggestions ?? ""
            }
        }
        .onChange(of: loadedSettings?.codexSuggestions) { _, newValue in
            if !codexSuggestionsEdited {
                codexSuggestionsDraft = newValue ?? ""
            }
        }
        SettingsRowDividerView()
        SettingsToggleRowView(
            title: String(localized: "网关暴露裸模型 ID"),
            subtitle: String(localized: "允许客户端用不含 provider/ 前缀的模型名请求网关"),
            icon: "textformat.abc",
            tint: MagpieTheme.accent,
            isOn: Binding(
                get: { settings?.bareModelIDs ?? false },
                set: { on in
                    guard let client = app.client else { return }
                    let only = on ? (settings?.bareModelIDsOnly ?? false) : false
                    Task { await viewModel.setBareModelIDs(client: client, on: on, only: only) }
                }
            )
        )
        if settings?.bareModelIDs == true {
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "仅暴露裸模型 ID"),
                subtitle: String(localized: "隐藏带 provider/ 前缀的模型名，只保留裸名称"),
                icon: "textformat.abc.dottedunderline",
                tint: MagpieTheme.accent,
                isOn: Binding(
                    get: { settings?.bareModelIDsOnly ?? false },
                    set: { only in
                        guard let client = app.client else { return }
                        Task { await viewModel.setBareModelIDs(client: client, on: true, only: only) }
                    }
                )
            )
        }
        SettingsRowDividerView()
        SettingsNavRowView(
            title: String(localized: "Agent 与订阅调优"),
            subtitle: String(localized: "Claude 出口白名单、Codex 额度重置规则、各 Agent 压缩阈值"),
            icon: "tuningfork",
            tint: MagpieTheme.purple,
            action: onOpenAgentTuning
        ) {
            EmptyView()
        }
    }
}

// MARK: - 隐私与脱敏

private struct SettingsPrivacySectionView: View {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel
    let onUpdateBool: @MainActor @Sendable (String, Bool) -> Void
    let onOpenPrivacyModel: () -> Void
    let onOpenImageReader: () -> Void

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    var body: some View {
        SettingsSectionContainer(String(localized: "隐私与安全"), icon: "shield.lefthalf.filled", tint: MagpieTheme.green) {
            SettingsToggleRowView(
                title: String(localized: "启用脱敏"),
                subtitle: String(localized: "请求离开设备前替换凭证与密钥"),
                icon: "key.slash.fill",
                tint: MagpieTheme.green,
                isOn: SettingsBindings.bool(from: settings, key: "redact", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "个人信息 (PII)"),
                subtitle: String(localized: "邮箱、电话、证件与银行卡号"),
                icon: "person.text.rectangle.fill",
                tint: MagpieTheme.cyan,
                isOn: SettingsBindings.bool(from: settings, key: "redactPersonal", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "保持密钥形状"),
                subtitle: String(localized: "使用同格式的假密钥替换"),
                icon: "signature",
                tint: MagpieTheme.amber,
                isOn: SettingsBindings.bool(from: settings, key: "redactShape", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "本地模型识别"),
                subtitle: String(localized: "识别规则找不到的姓名与地址"),
                icon: "brain.head.profile",
                tint: MagpieTheme.purple,
                isOn: SettingsBindings.bool(from: settings, key: "redactModel", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "全局脱敏开关"),
                subtitle: String(localized: "关闭后停止所有脱敏（含自定义词），保留原有子规则"),
                icon: "shield.lefthalf.filled",
                tint: MagpieTheme.green,
                isOn: Binding(
                    get: { !(settings?.maskingOff ?? false) },
                    set: { onUpdateBool("maskingOff", !$0) }
                )
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "新建路由组默认脱敏"),
                subtitle: String(localized: "新创建的路由组自动开启「总是脱敏」"),
                icon: "shield.badge.plus",
                tint: MagpieTheme.accent,
                isOn: SettingsBindings.bool(from: settings, key: "redactNewGroups", fallback: false, onSet: onUpdateBool)
            )
            if let mounts = app.state?.netfs, !mounts.isEmpty {
                SettingsRowDividerView()
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "externaldrive.badge.exclamationmark")
                            .font(.caption)
                            .foregroundStyle(MagpieTheme.amber)
                        Text(String(localized: "检测到网络文件系统（SQLite 锁风险）"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(MagpieTheme.amber)
                    }
                    ForEach(mounts) { m in
                        Text("\(m.fs): \(m.dir)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(MagpieTheme.textMuted)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MagpieTheme.amberSoft.opacity(0.45))
            }
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "自定义词忽略大小写"),
                subtitle: String(localized: "脱敏词表不区分大小写进行匹配"),
                icon: "textformat",
                tint: MagpieTheme.cyan,
                isOn: SettingsBindings.bool(from: settings, key: "redactWordsAnyCase", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "隐藏请求正文"),
                subtitle: String(localized: "关闭请求内容展示，网关内存中不保留请求正文文本"),
                icon: "eye.slash.fill",
                tint: MagpieTheme.amber,
                isOn: SettingsBindings.bool(from: settings, key: "hideRequestText", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "网关模式显示请求正文"),
                subtitle: String(localized: "仅在共享网关模式下生效，默认不记录调用方提示词"),
                icon: "eye.fill",
                tint: MagpieTheme.cyan,
                isOn: SettingsBindings.bool(from: settings, key: "showRequestText", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "检查插件与技能安全"),
                subtitle: String(localized: "安装及加载前扫描潜在风险代码与提示词"),
                icon: "checkmark.shield.fill",
                tint: MagpieTheme.green,
                isOn: Binding(
                    get: { !(settings?.skillCheckOff ?? false) },
                    set: { onUpdateBool("skillCheckOff", !$0) }
                )
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "图片文字脱敏"),
                subtitle: String(localized: "请求离开本机前识别并遮盖图片内的敏感文字"),
                icon: "photo.badge.checkmark",
                tint: MagpieTheme.accent,
                isOn: Binding(
                    get: { !(settings?.redactImagesOff ?? false) },
                    set: { onUpdateBool("redactImagesOff", !$0) }
                )
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "图片无法读取时拦截"),
                subtitle: String(localized: "OCR 不可用或图片无法解析时阻止原图直接外发"),
                icon: "exclamationmark.shield.fill",
                tint: MagpieTheme.red,
                isOn: SettingsBindings.bool(from: settings, key: "redactImagesStrict", fallback: false, onSet: onUpdateBool)
            )
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "本地图片 OCR 阅读器"),
                subtitle: String(localized: "管理 PP-OCR 模型或切换至系统内置识别"),
                icon: "text.viewfinder",
                tint: MagpieTheme.cyan,
                action: onOpenImageReader
            ) {
                if let reader = settings?.imageReader, !reader.isEmpty {
                    MagpieStatusChip(text: reader, color: MagpieTheme.cyan)
                }
            }
            if let groups = settings?.privacyGroups, !groups.isEmpty {
                ForEach(groups) { group in
                    if let cats = group.categories, !cats.isEmpty {
                        ForEach(cats) { cat in
                            SettingsRowDividerView()
                            SettingsInfoRowView(
                                title: "\(group.name) · \(cat.name)",
                                value: cat.on ? String(localized: "已启用") : String(localized: "已关闭"),
                                icon: "shield.fill",
                                tint: cat.on ? MagpieTheme.green : MagpieTheme.textMuted
                            )
                        }
                    }
                }
            }
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "关闭全部 Agent 遥测"),
                subtitle: String(localized: "统一为所有已检测及后续新增的 Agent 写入关闭遥测配置"),
                icon: "antenna.radiowaves.left.and.right.slash",
                tint: MagpieTheme.green,
                isOn: Binding(
                    get: { settings?.agentTelemetryOff ?? false },
                    set: { off in
                        guard let client = app.client else { return }
                        Task {
                            await viewModel.setAgentTelemetryOff(client: client, off: off)
                            await app.refresh()
                        }
                    }
                )
            )
            if let modelDir = settings?.redactModelDir, !modelDir.isEmpty {
                SettingsRowDividerView()
                SettingsCopyRowView(
                    title: String(localized: "本地模型目录"),
                    value: modelDir,
                    icon: "folder.fill",
                    tint: MagpieTheme.amber
                )
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "本地脱敏模型（PII）"),
                subtitle: String(localized: "选择或下载本地识别模型、调整置信度阈值"),
                icon: "cpu.fill",
                tint: MagpieTheme.purple,
                action: onOpenPrivacyModel
            ) {
                if settings?.redactModel == true {
                    MagpieStatusChip(text: String(localized: "已开启"), color: MagpieTheme.green)
                }
            }
        }
    }
}

// MARK: - 可观测性（OTLP）

private struct SettingsObservabilitySectionView: View {
    @Environment(AppModel.self) private var app
    let viewModel: SettingsViewModel

    @State private var otelEndpointDraft = ""
    @State private var otelEndpointEdited = false
    @State private var otelHeadersDraft = ""
    @State private var otelHeadersEdited = false

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    private var loadedSettings: SettingsDTO? {
        viewModel.settings
    }

    private var otel: OtelSettingsDTO {
        settings?.otel ?? OtelSettingsDTO()
    }

    private var contentMode: String {
        !(otel.bodies ?? false)
            ? "metadata"
            : ((otel.bodiesWhole ?? false) ? "full" : "limited")
    }

    var body: some View {
        SettingsSectionContainer(String(localized: "可观测性"), icon: "waveform.path.ecg", tint: MagpieTheme.cyan) {
            SettingsToggleRowView(
                title: String(localized: "OTLP 导出"),
                subtitle: String(localized: "把网关请求元数据发送到你的采集器；账号凭证始终留在本机"),
                icon: "paperplane.fill",
                tint: MagpieTheme.cyan,
                isOn: Binding(
                    get: { otel.enabled ?? false },
                    set: { setOtel(enabled: $0) }
                )
            )
            SettingsRowDividerView()
            SettingsFieldRowView(
                title: String(localized: "OTLP 端点"),
                subtitle: String(localized: "采集器的基础地址，或 Langfuse 的 /api/public/otel 端点"),
                icon: "link",
                tint: MagpieTheme.cyan,
                placeholder: "http://localhost:4318",
                text: Binding(
                    get: { otelEndpointDraft },
                    set: {
                        otelEndpointEdited = true
                        otelEndpointDraft = $0
                    }
                ),
                isSecret: false
            ) {
                setOtel(endpoint: otelEndpointDraft.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            HStack(spacing: 8) {
                Text(String(localized: "Langfuse 区域"))
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.textMuted)
                Spacer(minLength: 4)
                ForEach([
                    ("EU", "https://cloud.langfuse.com/api/public/otel"),
                    ("US", "https://us.cloud.langfuse.com/api/public/otel"),
                    ("Japan", "https://jp.cloud.langfuse.com/api/public/otel")
                ], id: \.0) { label, url in
                    Button(label) {
                        otelEndpointEdited = false
                        otelEndpointDraft = url
                        setOtel(endpoint: url)
                    }
                    .font(.caption.weight(.medium))
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .tint(otelEndpointDraft.hasPrefix(url) ? MagpieTheme.cyan : .secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            SettingsRowDividerView()
            SettingsFieldRowView(
                title: String(localized: "OTLP 请求头"),
                subtitle: String(localized: "逗号分隔的 name=value；值里的空格与逗号用百分号编码"),
                icon: "list.bullet.rectangle",
                tint: MagpieTheme.amber,
                placeholder: "Authorization=Bearer%20token",
                text: Binding(
                    get: { otelHeadersDraft },
                    set: {
                        otelHeadersEdited = true
                        otelHeadersDraft = $0
                    }
                ),
                isSecret: true
            ) {
                commitOtelHeaders()
            }
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "导出指标"),
                subtitle: String(localized: "同时发送时长与 Token 直方图；Langfuse 等仅接受 Trace 的服务请关闭"),
                icon: "chart.bar.xaxis",
                tint: MagpieTheme.green,
                isOn: Binding(
                    get: { otel.metrics ?? false },
                    set: { setOtel(metrics: $0) }
                )
            )
            SettingsRowDividerView()
            SettingsToggleRowView(
                title: String(localized: "追踪 Agent 会话"),
                subtitle: String(localized: "读取本机各 Agent 的会话事件，包括未经 magpie 的调用"),
                icon: "point.3.connected.trianglepath.dotted",
                tint: MagpieTheme.purple,
                isOn: Binding(
                    get: { otel.sessions ?? false },
                    set: { setOtel(sessions: $0) }
                )
            )
            SettingsRowDividerView()
            SettingsStringPickerRowView(
                title: String(localized: "Trace 内容"),
                subtitle: String(localized: "随链路导出请求与回复正文的粒度"),
                icon: "text.alignleft",
                tint: MagpieTheme.cyan,
                selection: Binding(
                    get: { contentMode },
                    set: { mode in
                        switch mode {
                        case "full": setOtel(bodies: true, bodiesWhole: true)
                        case "limited": setOtel(bodies: true, bodiesWhole: false)
                        default: setOtel(bodies: false, bodiesWhole: false)
                        }
                    }
                ),
                options: [
                    ("metadata", String(localized: "仅元数据")),
                    ("limited", String(localized: "最多 256 KB")),
                    ("full", String(localized: "完整内容"))
                ]
            )
        }
        .onAppear {
            syncOtelDrafts(from: (loadedSettings ?? settings)?.otel)
        }
        .onChange(of: loadedSettings?.otel) { _, newValue in
            syncOtelDrafts(from: newValue)
        }
    }

    private func syncOtelDrafts(from source: OtelSettingsDTO?) {
        guard let source else { return }
        if !otelEndpointEdited {
            otelEndpointDraft = source.endpoint ?? ""
        }
        if !otelHeadersEdited {
            otelHeadersDraft = (source.headers ?? [:])
                .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? $0.value)" }
                .sorted()
                .joined(separator: ",")
        }
    }

    private func setOtel(
        enabled: Bool? = nil,
        endpoint: String? = nil,
        headers: [String: String]? = nil,
        metrics: Bool? = nil,
        sessions: Bool? = nil,
        bodies: Bool? = nil,
        bodiesWhole: Bool? = nil
    ) {
        guard let client = app.client else { return }
        var next = settings?.otel ?? OtelSettingsDTO()
        if let enabled { next.enabled = enabled }
        if let endpoint { next.endpoint = endpoint }
        if let headers { next.headers = headers }
        if let metrics { next.metrics = metrics }
        if let sessions { next.sessions = sessions }
        if let bodies { next.bodies = bodies }
        if let bodiesWhole { next.bodiesWhole = bodiesWhole }
        Task { await viewModel.update(client: client, key: "otel", value: next) }
    }

    private func commitOtelHeaders() {
        let raw = otelHeadersDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            setOtel(headers: [:])
            return
        }
        var values: [String: String] = [:]
        for part in raw.split(separator: ",") where !part.trimmingCharacters(in: .whitespaces).isEmpty {
            guard let index = part.firstIndex(of: "="), index != part.startIndex else {
                return
            }
            let name = part[..<index].trimmingCharacters(in: .whitespaces)
            let value = part[part.index(after: index)...].trimmingCharacters(in: .whitespaces)
            values[name] = value.removingPercentEncoding ?? value
        }
        setOtel(headers: values)
    }
}

// MARK: - 备份与 WebDAV 同步

private struct SettingsBackupSectionView: View {
    let backupError: String?
    let onOpenAutoBackup: () -> Void
    let onOpenBackup: () -> Void
    let onOpenImport: () -> Void

    var body: some View {
        SettingsSectionContainer(String(localized: "备份与恢复"), icon: "externaldrive.fill", tint: MagpieTheme.cyan) {
            SettingsNavRowView(
                title: String(localized: "定时自动备份与 iCloud Drive"),
                subtitle: String(localized: "配置自动备份频率、保留份数、iCloud 目录及一键快照恢复"),
                icon: "clock.arrow.circlepath",
                tint: MagpieTheme.green,
                verticalPadding: 13,
                action: onOpenAutoBackup
            ) {
                EmptyView()
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "导出备份到服务器"),
                subtitle: String(localized: "打包提供方、方案快照、Agent 与知识库设置，写入服务器 Downloads 目录"),
                icon: "square.and.arrow.up.on.square.fill",
                tint: MagpieTheme.cyan,
                verticalPadding: 13,
                action: onOpenBackup
            ) {
                EmptyView()
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "导入配置备份"),
                subtitle: String(localized: "通过 Base64 备份文件恢复提供方、知识库、记忆与登录态"),
                icon: "square.and.arrow.down.on.square.fill",
                tint: MagpieTheme.accent,
                verticalPadding: 13,
                action: onOpenImport
            ) {
                EmptyView()
            }

            if let backupError {
                SettingsRowDividerView()
                Text(backupError)
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
            }
        }
    }
}

private struct SettingsUpstreamHubSectionView: View {
    let onOpenHelperModels: () -> Void
    let onOpenSearchAndCheckin: () -> Void
    let onOpenAdvancedGateway: () -> Void
    let onOpenNetworkAndRetry: () -> Void

    var body: some View {
        SettingsSectionContainer(String(localized: "多模态、搜索与进阶控制"), icon: "slider.horizontal.3", tint: MagpieTheme.accent) {
            SettingsNavRowView(
                title: String(localized: "多模态与辅助模型（STT / TTS / 翻译 / 起草）"),
                subtitle: String(localized: "配置语音转写、语音合成、视觉/生图、简洁输出、命名规则与上下文上限"),
                icon: "waveform.and.mic",
                tint: MagpieTheme.accent,
                verticalPadding: 13,
                action: onOpenHelperModels
            ) {
                EmptyView()
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "联网搜索、网页抓取与每日签到"),
                subtitle: String(localized: "管理搜索 API、web_fetch 阅读器及 WorkBuddy / Trae / MiniMax / 中转站签到"),
                icon: "magnifyingglass.circle.fill",
                tint: MagpieTheme.cyan,
                verticalPadding: 13,
                action: onOpenSearchAndCheckin
            ) {
                EmptyView()
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "Bark / 钉钉推送、Codex 预热与访问白名单"),
                subtitle: String(localized: "配置 Bark / 钉钉 / Server 酱、Codex 层级与预热、接入密码、IP/CORS 与镜像"),
                icon: "bell.badge.fill",
                tint: MagpieTheme.amber,
                verticalPadding: 13,
                action: onOpenAdvancedGateway
            ) {
                EmptyView()
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "隧道、本机密钥、重试规则与更新时机"),
                subtitle: String(localized: "配置 Tunnels、LocalKey、同步代理、重试状态码、保活等待与更新说明时机"),
                icon: "arrow.triangle.branch",
                tint: MagpieTheme.purple,
                verticalPadding: 13,
                action: onOpenNetworkAndRetry
            ) {
                EmptyView()
            }
        }
    }
}

private struct SettingsDavsyncSectionView: View {
    let davsyncStatus: JSONValue?
    let davsyncResult: String?
    let onOpenDavsync: () -> Void

    var body: some View {
        SettingsSectionContainer(String(localized: "云端同步"), icon: "arrow.triangle.2.circlepath", tint: MagpieTheme.purple) {
            Button(action: onOpenDavsync) {
                HStack(spacing: 12) {
                    SettingsGlyphView(icon: "arrow.triangle.2.circlepath", tint: MagpieTheme.purple)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "WebDAV / S3 / Git / Azure 云端同步"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(MagpieTheme.textPrimary)
                        Text(String(localized: "支持变更预览、撤销同步、仅跟随云端与 Azure Blob 等多后端同步"))
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    if let status = davsyncStatus {
                        let hasError = status.string("error")?.isEmpty == false
                        MagpieStatusChip(
                            text: hasError ? String(localized: "有错误") : String(localized: "已配置"),
                            color: hasError ? MagpieTheme.red : MagpieTheme.green
                        )
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(MagpieTheme.textMuted.opacity(0.7))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let davsyncResult {
                SettingsRowDividerView()
                Text(davsyncResult)
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
            }
        }
    }
}

// MARK: - 关于与服务端维护

private struct SettingsAboutSectionView: View {
    @Environment(AppModel.self) private var app
    @Bindable var viewModel: SettingsViewModel
    let onUpdateString: @MainActor @Sendable (String, String) -> Void
    let onOpenServerWhatsNew: () -> Void
    let onOpenRamUsage: () -> Void
    let onRequestRestart: () -> Void
    let onRequestDisconnect: () -> Void

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    private var appVersionLabel: String {
        let short = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0"
        if let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String, !build.isEmpty {
            return "Magpie Remote \(short) (\(build))"
        }
        return "Magpie Remote \(short)"
    }

    var body: some View {
        SettingsSectionContainer(String(localized: "关于与服务端维护"), icon: "info.circle.fill", tint: MagpieTheme.textSecondary) {
            SettingsInfoRowView(
                title: String(localized: "客户端"),
                value: appVersionLabel,
                icon: "iphone",
                tint: MagpieTheme.accent
            )
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "更新亮点"),
                subtitle: String(localized: "查看当前版本的新功能与改进"),
                icon: "sparkles",
                tint: MagpieTheme.accent,
                action: {
                    MagpieHaptics.light()
                    WhatsNewStore.shared.presentManually()
                }
            ) {
                EmptyView()
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "服务端公告与开源许可"),
                subtitle: String(localized: "查看服务端实时发行说明与第三方开源许可声明"),
                icon: "doc.plaintext.fill",
                tint: MagpieTheme.cyan,
                action: onOpenServerWhatsNew
            ) {
                EmptyView()
            }
            SettingsRowDividerView()
            SettingsNavRowView(
                title: String(localized: "服务端内存占用"),
                subtitle: String(localized: "查看进程常驻内存与 Go 堆按包分布"),
                icon: "memorychip",
                tint: MagpieTheme.purple,
                action: onOpenRamUsage
            ) {
                EmptyView()
            }
            SettingsRowDividerView()
            SettingsInfoRowView(
                title: String(localized: "服务端"),
                value: settings?.version ?? viewModel.updateStatus?.current ?? "—",
                icon: "server.rack",
                tint: MagpieTheme.cyan
            )
            SettingsRowDividerView()
            SettingsStringPickerRowView(
                title: String(localized: "更新频道"),
                subtitle: String(localized: "控制服务端接收的版本推送节奏"),
                icon: "arrow.triangle.2.circlepath.circle.fill",
                tint: MagpieTheme.accent,
                selection: SettingsBindings.string(from: settings, key: "updateChannel", fallback: "", onSet: onUpdateString),
                options: [
                    ("", String(localized: "全部版本")),
                    ("daily", String(localized: "每日构建")),
                    ("stable", String(localized: "稳定版"))
                ]
            )
            SettingsRowDividerView()
            SettingsServerUpdateRowView(viewModel: viewModel)
            SettingsRowDividerView()
            SettingsCopyRowView(
                title: String(localized: "数据目录"),
                value: settings?.dir,
                icon: "folder.fill",
                tint: MagpieTheme.amber
            )
            SettingsRowDividerView()
            Button(action: onRequestRestart) {
                HStack(spacing: 12) {
                    SettingsGlyphView(icon: "arrow.clockwise.circle.fill", tint: MagpieTheme.amber)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "重启 magpie 服务端"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(MagpieTheme.textPrimary)
                        Text(String(localized: "重新拉起远端网关与 Web 服务"))
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.textMuted)
                    }
                    Spacer()
                    if viewModel.isRestarting {
                        ProgressView().controlSize(.small)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isRestarting)
            SettingsRowDividerView()
            Button(action: onRequestDisconnect) {
                HStack(spacing: 12) {
                    SettingsGlyphView(icon: "rectangle.portrait.and.arrow.right", tint: MagpieTheme.red)
                    Text(String(localized: "断开当前连接"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(MagpieTheme.red)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

private struct SettingsServerUpdateRowView: View {
    @Environment(AppModel.self) private var app
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        let status = viewModel.updateStatus
        HStack(spacing: 12) {
            SettingsGlyphView(
                icon: "arrow.down.circle.fill",
                tint: status?.hasUpdate == true ? MagpieTheme.green : MagpieTheme.textSecondary
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "服务端更新"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(MagpieTheme.textPrimary)
                if let status {
                    if status.state == "ready", let latest = status.latest {
                        Text(String(localized: "新版本 \(latest) 已就绪，重启即可生效"))
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.green)
                    } else if (status.state == "available" || status.state == "found"), let latest = status.latest {
                        Text(String(localized: "发现新版本 \(latest)"))
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.accent)
                    } else if status.state == "downloading" {
                        Text(String(localized: "正在下载更新…"))
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.accent)
                    } else if let err = status.error, !err.isEmpty {
                        Text(err)
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.red)
                            .lineLimit(2)
                    } else {
                        Text(String(localized: "已是最新"))
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.textMuted)
                    }
                } else {
                    Text(String(localized: "检查是否有可用的 magpie 新版本"))
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                }
            }
            Spacer(minLength: 8)
            if viewModel.isCheckingUpdate {
                ProgressView().controlSize(.small)
            } else if status?.state == "ready" || status?.state == "available" || status?.state == "found" {
                Button(status?.state == "ready" ? String(localized: "重启更新") : String(localized: "安装更新")) {
                    guard let client = app.client else { return }
                    Task { await viewModel.installUpdate(client: client) }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(MagpieTheme.green, in: Capsule())
                .buttonStyle(.plain)
            } else {
                Button(String(localized: "检查更新")) {
                    guard let client = app.client else { return }
                    Task { await viewModel.checkUpdate(client: client) }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(MagpieTheme.accent)
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

// MARK: - 绑定构造辅助

@MainActor
private enum SettingsBindings {
    static func string(
        from settings: SettingsDTO?,
        key: String,
        fallback: String,
        onSet: @escaping @MainActor @Sendable (String, String) -> Void
    ) -> Binding<String> {
        Binding(
            get: {
                let value = settings?.value(for: key) ?? ""
                return value.isEmpty ? fallback : value
            },
            set: { value in
                MainActor.assumeIsolated { onSet(key, value) }
            }
        )
    }

    static func int(
        from settings: SettingsDTO?,
        key: String,
        fallback: Int,
        onSet: @escaping @MainActor @Sendable (String, Int) -> Void
    ) -> Binding<Int> {
        Binding(
            get: { settings?.intValue(for: key) ?? fallback },
            set: { value in
                MainActor.assumeIsolated { onSet(key, value) }
            }
        )
    }

    static func bool(
        from settings: SettingsDTO?,
        key: String,
        fallback: Bool,
        onSet: @escaping @MainActor @Sendable (String, Bool) -> Void
    ) -> Binding<Bool> {
        Binding(
            get: { settings?.boolValue(for: key) ?? fallback },
            set: { value in
                MainActor.assumeIsolated { onSet(key, value) }
            }
        )
    }
}

// MARK: - 轻量可复用行与分组容器结构体

private struct SettingsSectionContainer<Content: View>: View {
    let title: String
    let icon: String
    let tint: Color
    let content: Content

    init(
        _ title: String,
        icon: String,
        tint: Color,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(tint)
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(MagpieTheme.textMuted)
                Spacer()
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                content
            }
            .magpieCard(padding: 0, cornerRadius: 18)
        }
    }
}

private struct SettingsGlyphView: View {
    let icon: String
    let tint: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(tint.opacity(0.13))
                .frame(width: 30, height: 30)
            Image(systemName: icon)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(tint)
                .environment(\.locale, Locale(identifier: "en_US"))
        }
    }
}

private struct SettingsRowDividerView: View {
    var body: some View {
        Divider()
            .background(MagpieTheme.borderSubtle)
            .padding(.leading, 58)
    }
}

private struct SettingsToggleRowView: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    let isOn: Binding<Bool>

    var body: some View {
        HStack(spacing: 12) {
            SettingsGlyphView(icon: icon, tint: tint)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(MagpieTheme.textPrimary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(MagpieTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Toggle(
                "",
                isOn: Binding(
                    get: { isOn.wrappedValue },
                    set: { value in
                        MagpieHaptics.light()
                        isOn.wrappedValue = value
                    }
                )
            )
            .labelsHidden()
            .tint(MagpieTheme.green)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

private struct SettingsFieldRowView: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    let placeholder: String
    let text: Binding<String>
    let isSecret: Bool
    let onCommit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                SettingsGlyphView(icon: icon, tint: tint)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(MagpieTheme.textPrimary)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)
            }

            Group {
                if isSecret {
                    SecureField(placeholder, text: text)
                } else {
                    TextField(placeholder, text: text)
                }
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .font(.system(size: 12, design: .monospaced))
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(MagpieTheme.pill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .submitLabel(.done)
            .onSubmit(onCommit)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct SettingsStringPickerRowView: View {
    let title: String
    let subtitle: String?
    let icon: String
    let tint: Color
    let selection: Binding<String>
    let options: [(String, String)]

    /// 保证当前选中项始终存在于候选 Tag 列表中且无重复 Tag，避免服务端非常规字段值触发 Picker 失配。
    static func resolvedOptions(_ options: [(String, String)], current: String) -> [(String, String)] {
        var seen: Set<String> = []
        var result: [(String, String)] = []
        for item in options where seen.insert(item.0).inserted {
            result.append(item)
        }
        if seen.insert(current).inserted {
            result.append((current, current.isEmpty ? "—" : current))
        }
        return result
    }

    var body: some View {
        let effectiveOptions = Self.resolvedOptions(options, current: selection.wrappedValue)
        let currentLabel = effectiveOptions.first(where: { $0.0 == selection.wrappedValue })?.1 ?? selection.wrappedValue
        HStack(spacing: 12) {
            SettingsGlyphView(icon: icon, tint: tint)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(MagpieTheme.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                }
            }

            Spacer(minLength: 8)

            Menu {
                Picker("", selection: selection) {
                    ForEach(effectiveOptions, id: \.0) { item in
                        Text(item.1).tag(item.0)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(currentLabel)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(MagpieTheme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(MagpieTheme.pill, in: Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

struct SettingsIntPickerRowView: View {
    let title: String
    let subtitle: String?
    let icon: String
    let tint: Color
    let selection: Binding<Int>
    let options: [(Int, String)]

    /// 保证当前整数选中项始终具有唯一匹配 Tag，兼容服务端自定义字号或切分时间。
    static func resolvedOptions(_ options: [(Int, String)], current: Int) -> [(Int, String)] {
        var seen: Set<Int> = []
        var result: [(Int, String)] = []
        for item in options where seen.insert(item.0).inserted {
            result.append(item)
        }
        if seen.insert(current).inserted {
            result.append((current, "\(current)"))
        }
        return result
    }

    var body: some View {
        let effectiveOptions = Self.resolvedOptions(options, current: selection.wrappedValue)
        let currentLabel = effectiveOptions.first(where: { $0.0 == selection.wrappedValue })?.1 ?? "\(selection.wrappedValue)"
        HStack(spacing: 12) {
            SettingsGlyphView(icon: icon, tint: tint)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(MagpieTheme.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                }
            }

            Spacer(minLength: 8)

            Menu {
                Picker("", selection: selection) {
                    ForEach(effectiveOptions, id: \.0) { item in
                        Text(item.1).tag(item.0)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(currentLabel)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(MagpieTheme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(MagpieTheme.pill, in: Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

private struct SettingsInfoRowView: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            SettingsGlyphView(icon: icon, tint: tint)
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(MagpieTheme.textPrimary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(MagpieTheme.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

private struct SettingsCopyRowView: View {
    let title: String
    let value: String?
    let icon: String
    let tint: Color

    private var nonEmptyValue: String? {
        guard let value, !value.isEmpty else { return nil }
        return value
    }

    var body: some View {
        Button {
            guard let nonEmptyValue else { return }
            UIPasteboard.general.string = nonEmptyValue
            MagpieHaptics.success()
        } label: {
            HStack(spacing: 12) {
                SettingsGlyphView(icon: icon, tint: tint)
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(MagpieTheme.textPrimary)
                Spacer(minLength: 8)
                Text(nonEmptyValue ?? "—")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(MagpieTheme.textMuted)
                    .lineLimit(1)
                if nonEmptyValue != nil {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(MagpieTheme.textMuted.opacity(0.7))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsNavRowView<Trailing: View>: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    var verticalPadding: CGFloat = 12
    let action: () -> Void
    let trailing: Trailing

    init(
        title: String,
        subtitle: String,
        icon: String,
        tint: Color,
        verticalPadding: CGFloat = 12,
        action: @escaping () -> Void,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.tint = tint
        self.verticalPadding = verticalPadding
        self.action = action
        self.trailing = trailing()
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                SettingsGlyphView(icon: icon, tint: tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(MagpieTheme.textPrimary)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                trailing
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(MagpieTheme.textMuted.opacity(0.7))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, verticalPadding)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - WebDAV 同步面板

private struct DavsyncSheet: View {
    let status: JSONValue?
    let onSave: (String, String, String) async -> Bool
    let onSync: () async -> Bool
    let onOff: () async -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var url = ""
    @State private var user = ""
    @State private var pass = ""
    @State private var working = false
    @State private var errorMessage: String?
    @State private var primed = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(String(localized: "WebDAV 服务器 URL"), text: $url)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    TextField(String(localized: "用户名"), text: $user)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField(String(localized: "密码"), text: $pass)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text(String(localized: "配置"))
                } footer: {
                    Text(String(localized: "保存后会立即同步一次；错误的地址或密码会立刻提示。"))
                }

                if let status {
                    Section(String(localized: "当前状态")) {
                        let rawLast = status.string("last") ?? status.string("error")
                        let displayLast = (rawLast?.isEmpty == false ? rawLast : nil) ?? "—"
                        LabeledContent(String(localized: "最近同步"), value: displayLast)
                        if let when = status.string("at"), !when.isEmpty {
                            LabeledContent(String(localized: "时间"), value: when)
                        }
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(MagpieTheme.red)
                    }
                }
            }
            .navigationTitle(String(localized: "WebDAV 同步"))
            .navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden)
            .background(MagpieAuroraBackground())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "完成")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Menu {
                        Button(String(localized: "保存并同步")) {
                            save()
                        }
                        Button(String(localized: "立即同步")) {
                            sync()
                        }
                        Button(role: .destructive) {
                            off()
                        } label: {
                            Label(String(localized: "关闭同步"), systemImage: "xmark.circle")
                        }
                    } label: {
                        if working {
                            ProgressView().controlSize(.small)
                        } else {
                            Text(String(localized: "同步")).fontWeight(.semibold)
                        }
                    }
                    .disabled(working)
                }
            }
            .onAppear {
                guard !primed else { return }
                primed = true
                url = status?.string("url") ?? ""
                user = status?.string("user") ?? ""
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        working = true
        errorMessage = nil
        let u = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !u.isEmpty else {
            working = false
            errorMessage = String(localized: "需要填写服务器地址。")
            return
        }
        Task {
            let ok = await onSave(u, user.trimmingCharacters(in: .whitespacesAndNewlines), pass)
            working = false
            if ok { dismiss() } else { errorMessage = String(localized: "同步失败，请检查地址与凭据。") }
        }
    }

    private func sync() {
        working = true
        errorMessage = nil
        Task {
            let ok = await onSync()
            working = false
            if !ok { errorMessage = String(localized: "同步失败，请检查配置。") }
        }
    }

    private func off() {
        working = true
        errorMessage = nil
        Task {
            let ok = await onOff()
            working = false
            if ok { dismiss() } else { errorMessage = String(localized: "关闭失败。") }
        }
    }
}

// MARK: - 备份导出面板

struct BackupExportSheet: View {
    let onExportWithMove: (String, Bool, Bool, Bool, Bool) async -> BackupExportResultDTO?

    init(onExportWithMove: @escaping (String, Bool, Bool, Bool, Bool) async -> BackupExportResultDTO?) {
        self.onExportWithMove = onExportWithMove
    }

    init(onExport: @escaping (String, Bool, Bool, Bool) async -> BackupExportResultDTO?) {
        self.onExportWithMove = { pass, keys, signIns, _, usage in
            await onExport(pass, keys, signIns, usage)
        }
    }

    @Environment(\.dismiss) private var dismiss
    @State private var passphrase = ""
    @State private var includeKeys = true
    @State private var includeSignIns = false
    @State private var moveSignIns = false
    @State private var includeUsage = true
    @State private var working = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField(String(localized: "口令（可选，用于加密）"), text: $passphrase)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } footer: {
                    Text(String(localized: "设置口令后，恢复备份时需要同一个口令。"))
                }

                Section {
                    Toggle(String(localized: "包含提供方密钥"), isOn: $includeKeys)
                    Toggle(String(localized: "包含订阅登录状态"), isOn: $includeSignIns)
                        .onChange(of: includeSignIns) { _, on in
                            if !on { moveSignIns = false }
                        }
                    if includeSignIns {
                        Toggle(isOn: $moveSignIns) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(localized: "迁移单机订阅登录到备份文件"))
                                Text(String(localized: "WorkBuddy、Qoder CN、CodeArts、MiniMax Code 等单机令牌将移入文件，导出后本机停止使用"))
                                    .font(.caption2)
                                    .foregroundStyle(MagpieTheme.amber)
                            }
                        }
                    }
                    Toggle(String(localized: "包含用量历史"), isOn: $includeUsage)
                } footer: {
                    Text(String(localized: "备份写入服务器 Downloads 文件夹；完成后显示保存路径。"))
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(MagpieTheme.red)
                    }
                }
            }
            .navigationTitle(String(localized: "导出备份"))
            .navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden)
            .background(MagpieAuroraBackground())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "取消")) { dismiss() }
                        .disabled(working)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        export()
                    } label: {
                        if working {
                            ProgressView().controlSize(.small)
                        } else {
                            Text(String(localized: "导出")).fontWeight(.semibold)
                        }
                    }
                    .disabled(working)
                }
            }
        }
        .interactiveDismissDisabled(working)
        .presentationDetents([.height(500), .medium, .large])
    }

    private func export() {
        working = true
        errorMessage = nil
        Task {
            let result = await onExportWithMove(passphrase, includeKeys, includeSignIns, includeSignIns && moveSignIns, includeUsage)
            working = false
            if result != nil {
                dismiss()
            } else {
                errorMessage = String(localized: "导出失败，请稍后重试。")
            }
        }
    }
}

// MARK: - 推送告警通道面板（Telegram / Discord）

struct SettingsAlertChannelsSheet: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    @State private var telegramToken = ""
    @State private var telegramChat = ""
    @State private var telegramAPI = ""
    @State private var discordWebhook = ""
    @State private var pushoverToken = ""
    @State private var pushoverUser = ""
    @State private var clearTelegramToken = false
    @State private var clearDiscordWebhook = false
    @State private var clearPushover = false
    @State private var primed = false
    @State private var statusMessage: String?

    private var current: SettingsDTO? { viewModel.settings ?? app.state?.settings }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if current?.telegramSet == true && !clearTelegramToken {
                        HStack {
                            Text(String(localized: "Bot Token 已配置"))
                                .font(.caption)
                                .foregroundStyle(MagpieTheme.green)
                            Spacer()
                            Button(String(localized: "清除"), role: .destructive) {
                                clearTelegramToken = true
                                telegramToken = ""
                            }
                            .font(.caption)
                        }
                    }
                    SecureField(
                        current?.telegramSet == true && !clearTelegramToken
                            ? String(localized: "新 Bot Token（留空保持不变）")
                            : String(localized: "Telegram Bot Token"),
                        text: $telegramToken
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: telegramToken) { _, newValue in
                        if !newValue.isEmpty { clearTelegramToken = false }
                    }

                    TextField(String(localized: "Telegram Chat ID"), text: $telegramChat)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    TextField(String(localized: "Telegram API 服务器（可选，默认 api.telegram.org）"), text: $telegramAPI)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)

                    Button(String(localized: "发送测试消息到 Telegram")) {
                        sendTest("telegram")
                    }
                    .disabled(viewModel.isSaving || !(current?.telegramSet == true))
                } header: {
                    Text("Telegram")
                }

                Section {
                    if current?.discordSet == true && !clearDiscordWebhook {
                        HStack {
                            Text(String(localized: "Webhook 已配置"))
                                .font(.caption)
                                .foregroundStyle(MagpieTheme.green)
                            Spacer()
                            Button(String(localized: "清除"), role: .destructive) {
                                clearDiscordWebhook = true
                                discordWebhook = ""
                            }
                            .font(.caption)
                        }
                    }
                    SecureField(
                        current?.discordSet == true && !clearDiscordWebhook
                            ? String(localized: "新 Webhook URL（留空保持不变）")
                            : String(localized: "Discord Webhook URL"),
                        text: $discordWebhook
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: discordWebhook) { _, newValue in
                        if !newValue.isEmpty { clearDiscordWebhook = false }
                    }

                    Button(String(localized: "发送测试消息到 Discord")) {
                        sendTest("discord")
                    }
                    .disabled(viewModel.isSaving || !(current?.discordSet == true))
                } header: {
                    Text("Discord")
                }

                Section {
                    if current?.pushoverSet == true && !clearPushover {
                        HStack {
                            Text(String(localized: "Pushover 已配置"))
                                .font(.caption)
                                .foregroundStyle(MagpieTheme.green)
                            Spacer()
                            Button(String(localized: "清除"), role: .destructive) {
                                clearPushover = true
                                pushoverToken = ""
                                pushoverUser = ""
                            }
                            .font(.caption)
                        }
                    }
                    SecureField(
                        current?.pushoverSet == true && !clearPushover
                            ? String(localized: "新 API Token（留空保持不变）")
                            : String(localized: "Pushover API Token"),
                        text: $pushoverToken
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: pushoverToken) { _, newValue in
                        if !newValue.isEmpty { clearPushover = false }
                    }

                    SecureField(
                        current?.pushoverSet == true && !clearPushover
                            ? String(localized: "新 User Key（留空保持不变）")
                            : String(localized: "Pushover User Key"),
                        text: $pushoverUser
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: pushoverUser) { _, newValue in
                        if !newValue.isEmpty { clearPushover = false }
                    }

                    Button(String(localized: "发送测试消息到 Pushover")) {
                        sendTest("pushover")
                    }
                    .disabled(viewModel.isSaving || !(current?.pushoverSet == true))
                } header: {
                    Text("Pushover")
                }

                if let statusMessage {
                    Section {
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundStyle(MagpieTheme.green)
                    }
                }
            }
            .navigationTitle(String(localized: "推送告警通道"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "关闭")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "保存")) {
                        save()
                    }
                    .disabled(viewModel.isSaving)
                }
            }
            .onAppear {
                guard !primed else { return }
                primed = true
                telegramChat = current?.telegramChat ?? ""
                telegramAPI = current?.telegramAPI ?? ""
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        guard let client = app.client else { return }
        let tgTok: String? = clearTelegramToken ? "" : (telegramToken.isEmpty ? nil : telegramToken.trimmingCharacters(in: .whitespacesAndNewlines))
        let dcHook: String? = clearDiscordWebhook ? "" : (discordWebhook.isEmpty ? nil : discordWebhook.trimmingCharacters(in: .whitespacesAndNewlines))
        let chat = telegramChat.trimmingCharacters(in: .whitespacesAndNewlines)
        let tgAPI = telegramAPI.trimmingCharacters(in: .whitespacesAndNewlines)
        let poTok: String? = clearPushover ? "" : (pushoverToken.isEmpty ? nil : pushoverToken.trimmingCharacters(in: .whitespacesAndNewlines))
        let poUser: String? = clearPushover ? "" : (pushoverUser.isEmpty ? nil : pushoverUser.trimmingCharacters(in: .whitespacesAndNewlines))
        Task {
            if await viewModel.saveAlertChannels(
                client: client,
                telegramToken: tgTok,
                telegramChat: chat,
                telegramAPI: tgAPI,
                discordWebhook: dcHook,
                pushoverToken: poTok,
                pushoverUser: poUser
            ) {
                telegramToken = ""
                discordWebhook = ""
                pushoverToken = ""
                pushoverUser = ""
                clearTelegramToken = false
                clearDiscordWebhook = false
                clearPushover = false
                statusMessage = String(localized: "已保存告警通道配置")
            }
        }
    }

    private func sendTest(_ target: String) {
        guard let client = app.client else { return }
        Task {
            if await viewModel.testAlertChannel(client: client, to: target) {
                statusMessage = String(localized: "已向 \(target) 发送测试通知")
            }
        }
    }
}

// MARK: - Agent 与订阅高级调优面板

struct SettingsAgentTuningSheet: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    @State private var waysOutText = ""
    @State private var resetDaysLeast = 0
    @State private var resetDaysMost = 0
    @State private var resetWaitHours = 0
    @State private var compactPcts: [String: Int] = [:]
    @State private var agentCompactModes: [String: String] = [:]
    @State private var agentCompactAtDrafts: [String: String] = [:]
    @State private var primed = false

    private let compactAgents = ["codex", "claude", "grok", "qwen"]
    private let windowCompactAgents: [(id: String, name: String)] = [
        ("codex", "Codex"),
        ("claude", "Claude Code"),
        ("grok", "Grok Build")
    ]
    private var current: SettingsDTO? { viewModel.settings ?? app.state?.settings }

    static func clamped(_ value: Int?, in range: ClosedRange<Int>, fallback: Int = 0) -> Int {
        min(max(value ?? fallback, range.lowerBound), range.upperBound)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("US, 198.51.100.0/24", text: $waysOutText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button(String(localized: "保存出口白名单")) {
                        guard let client = app.client else { return }
                        let items = waysOutText
                            .split(whereSeparator: { $0 == "," || $0 == "\n" })
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .filter { !$0.isEmpty }
                        Task { await viewModel.update(client: client, key: "claudeWaysOut", value: items) }
                    }
                    .disabled(viewModel.isSaving)
                } header: {
                    Text(String(localized: "Claude 允许的出口（国家码 / IP / CIDR）"))
                } footer: {
                    Text(String(localized: "逗号或换行分隔，例如 US。用于判断自定义代理/IP 是否视为合规出口。"))
                }

                Section {
                    Stepper(value: $resetDaysLeast, in: 0...365) {
                        Text(String(localized: "最少剩余天数：\(resetDaysLeast)（0 不限）"))
                    }
                    Stepper(value: $resetDaysMost, in: 0...365) {
                        Text(String(localized: "最多剩余天数：\(resetDaysMost)（0 不限）"))
                    }
                    Stepper(value: $resetWaitHours, in: 0...168) {
                        Text(String(localized: "周额度刷新前等待（小时）：\(resetWaitHours)"))
                    }
                    Button(String(localized: "保存 Codex 重置规则")) {
                        guard let client = app.client else { return }
                        Task {
                            await viewModel.setCodexResetDays(client: client, least: resetDaysLeast, most: resetDaysMost)
                            await viewModel.setCodexResetWait(client: client, hours: resetWaitHours)
                        }
                    }
                    .disabled(viewModel.isSaving)
                } header: {
                    Text(String(localized: "Codex 自动重置边界"))
                }

                Section {
                    ForEach(windowCompactAgents, id: \.id) { item in
                        let mode = agentCompactModes[item.id] ?? "follow"
                        VStack(alignment: .leading, spacing: 6) {
                            Picker(item.name, selection: Binding(
                                get: { agentCompactModes[item.id] ?? "follow" },
                                set: { next in
                                    agentCompactModes[item.id] = next
                                    applyAgentCompact(agent: item.id, mode: next)
                                }
                            )) {
                                Text(item.id == "grok" ? String(localized: "跟随全局（Grok 默认窗口）") : String(localized: "跟随全局")).tag("follow")
                                Text(String(localized: "按阈值压缩")).tag("compact")
                                Text(String(localized: "默认窗口")).tag("default")
                                Text(String(localized: "完整窗口")).tag("full")
                            }

                            if mode == "compact" {
                                HStack {
                                    TextField(
                                        String(localized: "压缩阈值（Token，0=工作窗口 272K）"),
                                        text: Binding(
                                            get: { agentCompactAtDrafts[item.id] ?? "" },
                                            set: { agentCompactAtDrafts[item.id] = $0 }
                                        )
                                    )
                                    .keyboardType(.numberPad)
                                    .font(.caption)
                                    Button(String(localized: "应用")) {
                                        applyAgentCompact(agent: item.id, mode: "compact")
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                        }
                    }
                } header: {
                    Text(String(localized: "各 Agent 长对话窗口"))
                } footer: {
                    Text(String(localized: "默认窗口告知模型列表的常规上下文；完整窗口告知模型最大上限；按阈值压缩则限制工作窗口大小。"))
                }

                Section {
                    ForEach(compactAgents, id: \.self) { agent in
                        let pct = Self.clamped(compactPcts[agent], in: 0...100)
                        Stepper(
                            value: Binding(
                                get: { Self.clamped(compactPcts[agent], in: 0...100) },
                                set: { newVal in
                                    let safeVal = Self.clamped(newVal, in: 0...100)
                                    compactPcts[agent] = safeVal
                                    guard let client = app.client else { return }
                                    Task { await viewModel.setAgentCompactPct(client: client, agent: agent, pct: safeVal) }
                                }
                            ),
                            in: 0...100,
                            step: 5
                        ) {
                            Text("\(agent): \(pct == 0 ? String(localized: "默认") : "\(pct)%")")
                        }
                    }
                } header: {
                    Text(String(localized: "各 Agent 压缩触发比例"))
                } footer: {
                    Text(String(localized: "设为 0 表示跟随 Agent 默认阈值，调整后立即写入服务端。"))
                }
            }
            .navigationTitle(String(localized: "Agent 与订阅调优"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "完成")) { dismiss() }
                }
            }
            .onAppear {
                guard !primed, let current else { return }
                primed = true
                waysOutText = (current.claudeWaysOut ?? []).joined(separator: ", ")
                resetDaysLeast = Self.clamped(current.codexResetDaysLeast, in: 0...365)
                resetDaysMost = Self.clamped(current.codexResetDaysMost, in: 0...365)
                resetWaitHours = Self.clamped(current.codexResetWait, in: 0...168)
                var safePcts: [String: Int] = [:]
                for (key, value) in current.agentCompactPcts ?? [:] {
                    safePcts[key] = Self.clamped(value, in: 0...100)
                }
                compactPcts = safePcts
                var modes: [String: String] = [:]
                var drafts: [String: String] = [:]
                for item in windowCompactAgents {
                    if let cfg = current.agentCompacts?[item.id] {
                        if cfg.full == true {
                            modes[item.id] = cfg.defaultWindow == true ? "default" : "full"
                        } else {
                            modes[item.id] = "compact"
                            if let at = cfg.at, at > 0 {
                                drafts[item.id] = "\(at)"
                            }
                        }
                    } else {
                        modes[item.id] = "follow"
                    }
                }
                agentCompactModes = modes
                agentCompactAtDrafts = drafts
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func applyAgentCompact(agent: String, mode: String) {
        guard let client = app.client else { return }
        let at = Int((agentCompactAtDrafts[agent] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        Task {
            let ok: Bool
            switch mode {
            case "follow":
                ok = await viewModel.setAgentCompact(client: client, agent: agent, own: false, full: false, defaultWindow: false, at: 0)
            case "default":
                ok = await viewModel.setAgentCompact(client: client, agent: agent, own: true, full: true, defaultWindow: true, at: 0)
            case "full":
                ok = await viewModel.setAgentCompact(client: client, agent: agent, own: true, full: true, defaultWindow: false, at: 0)
            default:
                ok = await viewModel.setAgentCompact(client: client, agent: agent, own: true, full: false, defaultWindow: false, at: max(0, at))
            }
            if ok, let updated = viewModel.settings {
                app.syncSettings(updated)
            }
        }
    }
}
