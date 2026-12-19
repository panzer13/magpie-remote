import SwiftUI

// MARK: - 本地图片 OCR 阅读器（GET/POST /api/image-reader）

struct SettingsImageReaderSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let viewModel: SettingsViewModel

    @State private var state: ImageReaderStateDTO?
    @State private var isLoading = true
    @State private var isBusy = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let error = errorMessage {
                        errorBanner(error)
                    }

                    statusCard
                    actionsCard
                }
                .padding(16)
                .magpieReadableContent()
            }
            .magpiePageBackground()
            .navigationTitle(String(localized: "图片 OCR 阅读器"))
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
                    .disabled(isLoading || isBusy)
                }
            }
            .task { await refresh() }
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(localized: "本地图片文字识别"))
                    .font(.headline)
                    .foregroundStyle(MagpieTheme.textPrimary)
                Spacer()
                if let state {
                    MagpieStatusChip(
                        text: (state.on == true) ? String(localized: "已启用") : String(localized: "系统阅读器"),
                        color: (state.on == true) ? MagpieTheme.green : MagpieTheme.textMuted
                    )
                }
            }

            Text(String(localized: "用于发送前读取图片中的文字并执行脱敏；开启本地模型（PP-OCR）后，优先使用本地模型替代系统 OCR。"))
                .font(.caption)
                .foregroundStyle(MagpieTheme.textSecondary)

            if isLoading && state == nil {
                ProgressView()
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else if let state {
                infoRow(String(localized: "当前引擎"), value: state.reader?.isEmpty == false ? state.reader! : String(localized: "无"))
                infoRow(String(localized: "系统内置"), value: state.system?.isEmpty == false ? state.system! : String(localized: "不可用"))
                infoRow(String(localized: "模型状态"), value: state.installed == true ? String(localized: "已下载") : (state.downloading == true ? String(localized: "下载中") : String(localized: "未安装")))
                if let size = state.size, !size.isEmpty {
                    infoRow(String(localized: "占用体积"), value: size)
                }
                if state.downloading == true, let progress = state.progress {
                    ProgressView(value: min(max(progress, 0), 1))
                        .tint(MagpieTheme.accent)
                }
                if let err = state.error, !err.isEmpty {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(MagpieTheme.red)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .magpieCard()
    }

    private var actionsCard: some View {
        VStack(spacing: 10) {
            if let state {
                actionButton(
                    title: state.on == true ? String(localized: "切换为系统 OCR") : String(localized: "启用本地模型"),
                    systemImage: state.on == true ? "switch.2" : "arrow.down.circle.fill",
                    tint: state.on == true ? MagpieTheme.amber : MagpieTheme.accent
                ) {
                    await perform(action: state.on == true ? "off" : "on")
                }

                if state.downloading == true {
                    actionButton(
                        title: String(localized: "取消下载"),
                        systemImage: "xmark.circle",
                        tint: MagpieTheme.amber
                    ) {
                        await perform(action: "cancel")
                    }
                } else if state.installed != true {
                    actionButton(
                        title: String(localized: "仅下载本地模型"),
                        systemImage: "tray.and.arrow.down",
                        tint: MagpieTheme.cyan
                    ) {
                        await perform(action: "download")
                    }
                } else {
                    actionButton(
                        title: String(localized: "删除本地模型文件"),
                        systemImage: "trash",
                        tint: MagpieTheme.red
                    ) {
                        await perform(action: "remove")
                    }
                }
            }
        }
        .disabled(isBusy)
    }

    private func infoRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(MagpieTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.subheadline.monospaced())
                .foregroundStyle(MagpieTheme.textPrimary)
        }
    }

    private func actionButton(title: String, systemImage: String, tint: Color, action: @escaping () async -> Void) -> some View {
        Button {
            Task { await action() }
        } label: {
            HStack(spacing: 8) {
                if isBusy {
                    ProgressView().scaleEffect(0.8)
                } else {
                    Image(systemName: systemImage)
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func errorBanner(_ message: String) -> some View {
        Text(message)
            .font(.caption)
            .foregroundStyle(MagpieTheme.red)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(MagpieTheme.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func refresh() async {
        guard let client = app.client else { return }
        isLoading = true
        errorMessage = nil
        state = await viewModel.loadImageReader(client: client)
        isLoading = false
    }

    private func perform(action: String) async {
        guard let client = app.client else { return }
        isBusy = true
        errorMessage = nil
        if let updated = await viewModel.postImageReader(client: client, action: action, model: state?.model ?? "") {
            state = updated
            if let s = await viewModel.load(client: client, returnSettings: true) {
                app.syncSettings(s)
            }
        } else {
            errorMessage = viewModel.errorMessage
        }
        isBusy = false
    }
}

// MARK: - 服务端内存占用（GET /api/ram）

struct SettingsRamUsageSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let viewModel: SettingsViewModel

    @State private var ram: RamUsageDTO?
    @State private var isLoading = true
    @State private var errorMessage: String?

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

                    if isLoading && ram == nil {
                        ProgressView()
                            .padding(.top, 40)
                    } else if let ram {
                        summaryCard(ram)
                        if let parts = ram.parts, !parts.isEmpty {
                            partsSection(title: String(localized: "进程分布"), items: parts)
                        }
                        if let uses = ram.uses, !uses.isEmpty {
                            partsSection(title: String(localized: "Go 堆内存按包分布"), items: uses)
                        }
                    } else {
                        Text(String(localized: "未能读取服务端内存信息"))
                            .font(.subheadline)
                            .foregroundStyle(MagpieTheme.textSecondary)
                            .padding(.top, 32)
                    }
                }
                .padding(16)
                .magpieReadableContent()
            }
            .magpiePageBackground()
            .navigationTitle(String(localized: "服务端内存占用"))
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

    private func summaryCard(_ ram: RamUsageDTO) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "总常驻内存"))
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.textSecondary)
                Text(formatBytes(ram.total ?? 0))
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(MagpieTheme.textPrimary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(String(localized: "Go 堆对象"))
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.textSecondary)
                Text(formatBytes(ram.heap ?? 0))
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .foregroundStyle(MagpieTheme.accent)
            }
        }
        .padding(16)
        .magpieCard()
    }

    private func partsSection(title: String, items: [RamUsagePartDTO]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MagpieTheme.textSecondary)
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, part in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(part.name?.isEmpty == false ? part.name! : part.kind)
                                .font(.subheadline)
                                .foregroundStyle(MagpieTheme.textPrimary)
                            if let count = part.count, count > 1 {
                                Text(String(localized: "\(count) 个进程"))
                                    .font(.caption2)
                                    .foregroundStyle(MagpieTheme.textMuted)
                            }
                        }
                        Spacer()
                        Text(formatBytes(part.bytes))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(MagpieTheme.textSecondary)
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 14)
                    if idx < items.count - 1 {
                        Divider().background(MagpieTheme.borderSubtle)
                    }
                }
            }
            .background(MagpieTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(MagpieTheme.borderSubtle, lineWidth: 0.7)
            )
        }
    }

    private func formatBytes(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: max(0, bytes), countStyle: .memory)
    }

    private func refresh() async {
        guard let client = app.client else { return }
        isLoading = true
        errorMessage = nil
        ram = await viewModel.loadRamUsage(client: client)
        if ram == nil {
            errorMessage = viewModel.errorMessage
        }
        isLoading = false
    }
}

// MARK: - 隧道、本机密钥、重试规则与更新说明时机

struct SettingsNetworkAndRetrySheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: SettingsViewModel

    @State private var syncProxyDraft = ""
    @State private var retryCountDraft = ""
    @State private var retryCodesDraft = ""
    @State private var passCodesDraft = ""
    @State private var keepHeldDraft = ""
    @State private var whatsNewDraft = ""
    @State private var initialized = false

    private var settings: SettingsDTO? {
        viewModel.settings ?? app.state?.settings
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "网络安全与隧道")) {
                    Toggle(
                        String(localized: "允许本机隧道访问（Tunnels）"),
                        isOn: Binding(
                            get: { settings?.tunnels ?? false },
                            set: { on in
                                guard let client = app.client else { return }
                                Task {
                                    if await viewModel.setTunnels(client: client, on: on),
                                       let updated = viewModel.settings {
                                        app.syncSettings(updated)
                                    }
                                }
                            }
                        )
                    )
                    Toggle(
                        String(localized: "本机调用也需密钥（LocalKey）"),
                        isOn: Binding(
                            get: { settings?.localKey ?? false },
                            set: { on in
                                guard let client = app.client else { return }
                                Task {
                                    if await viewModel.setLocalKey(client: client, on: on),
                                       let updated = viewModel.settings {
                                        app.syncSettings(updated)
                                    }
                                }
                            }
                        )
                    )
                    TextField(String(localized: "同步与备份代理（留空跟随全局，direct 直连）"), text: $syncProxyDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section(String(localized: "重试规则与流式保活")) {
                    TextField(String(localized: "原地重试次数（0–10，留空默认）"), text: $retryCountDraft)
                        .keyboardType(.numberPad)
                    TextField(String(localized: "可重试状态码（如 429, 500-599）"), text: $retryCodesDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField(String(localized: "直接透传状态码（不重试）"), text: $passCodesDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField(String(localized: "流式保持等待秒数（-1 禁用，留空 3s）"), text: $keepHeldDraft)
                        .keyboardType(.numbersAndPunctuation)
                }

                Section(String(localized: "更新说明与翻译偏好")) {
                    Picker(String(localized: "更新说明弹出时机"), selection: $whatsNewDraft) {
                        Text(String(localized: "更新前")).tag("before")
                        Text(String(localized: "更新后")).tag("after")
                        Text(String(localized: "关闭")).tag("off")
                    }
                    Toggle(
                        String(localized: "允许自动翻译商店列表"),
                        isOn: Binding(
                            get: { settings?.translateOK ?? false },
                            set: { on in
                                guard let client = app.client else { return }
                                Task {
                                    await viewModel.update(client: client, key: "translateOK", value: on)
                                    if let updated = viewModel.settings {
                                        app.syncSettings(updated)
                                    }
                                }
                            }
                        )
                    )
                }
            }
            .navigationTitle(String(localized: "隧道、重试与更新时机"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "关闭")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "保存")) {
                        Task { await saveFields() }
                    }
                    .disabled(viewModel.isSaving)
                }
            }
            .onAppear {
                guard !initialized else { return }
                initialized = true
                syncProxyDraft = settings?.syncProxy ?? ""
                retryCountDraft = settings?.retryCount.map(String.init) ?? ""
                retryCodesDraft = settings?.retryCodes ?? ""
                passCodesDraft = settings?.passCodes ?? ""
                keepHeldDraft = settings?.keepHeldAfter.map(String.init) ?? ""
                let w = settings?.whatsNew ?? ""
                whatsNewDraft = w.isEmpty ? ((settings?.noWhatsNew == true) ? "off" : "before") : w
            }
        }
    }

    private func saveFields() async {
        guard let client = app.client else { return }
        var patch: [String: Any] = [
            "syncProxy": syncProxyDraft.trimmingCharacters(in: .whitespacesAndNewlines),
            "retryCodes": retryCodesDraft.trimmingCharacters(in: .whitespacesAndNewlines),
            "passCodes": passCodesDraft.trimmingCharacters(in: .whitespacesAndNewlines),
            "whatsNew": whatsNewDraft
        ]
        if let n = Int(retryCountDraft.trimmingCharacters(in: .whitespacesAndNewlines)) {
            patch["retryCount"] = max(0, min(10, n))
        } else {
            patch["retryCount"] = NSNull()
        }
        if let k = Int(keepHeldDraft.trimmingCharacters(in: .whitespacesAndNewlines)) {
            patch["keepHeldAfter"] = k
        } else {
            patch["keepHeldAfter"] = NSNull()
        }
        await viewModel.updatePatch(client: client, patch: patch)
        if let updated = viewModel.settings {
            app.syncSettings(updated)
            dismiss()
        }
    }
}
