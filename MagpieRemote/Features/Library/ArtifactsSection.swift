import Foundation
import Observation
import SwiftUI
import UIKit

@Observable
@MainActor
final class ArtifactsViewModel {
    var artifacts: [ArtifactDTO] = []
    var agents: [String] = []
    var isLoading = false
    var isWorking = false
    var errorMessage: String?

    func load(client: MagpieAPIClient) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let res: ArtifactsResponseDTO = try await client.send(
                .get("/api/artifacts"),
                as: ArtifactsResponseDTO.self,
                timeout: 60
            )
            self.artifacts = res.artifacts
            self.agents = res.agents ?? []
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func share(client: MagpieAPIClient, id: String) async -> String? {
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            struct Body: Encodable { let ID: String }
            let res: ArtifactShareResultDTO = try await client.send(
                .post("/api/artifacts/share", body: Body(ID: id)),
                as: ArtifactShareResultDTO.self,
                timeout: 30
            )
            await load(client: client)
            MagpieHaptics.success()
            return res.url
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return nil
        }
    }

    func unshare(client: MagpieAPIClient, id: String) async -> Bool {
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            struct Body: Encodable { let ID: String }
            _ = try await client.sendData(try Endpoint.post("/api/artifacts/unshare", body: Body(ID: id)))
            await load(client: client)
            MagpieHaptics.success()
            return true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    /// 查询或启停局域网内分享（`POST /api/artifacts/lan`）。
    func lanShare(client: MagpieAPIClient, id: String, on: Bool? = nil) async -> ArtifactDTO.LANState? {
        if on != nil { isWorking = true }
        errorMessage = nil
        defer { if on != nil { isWorking = false } }
        do {
            struct Body: Encodable { let ID: String; let On: Bool? }
            let state: ArtifactDTO.LANState = try await client.send(
                .post("/api/artifacts/lan", body: Body(ID: id, On: on)),
                as: ArtifactDTO.LANState.self,
                timeout: 30
            )
            if on != nil {
                await load(client: client)
                MagpieHaptics.success()
            }
            return state
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return nil
        }
    }

    func delete(client: MagpieAPIClient, id: String) async -> Bool {
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            struct Body: Encodable { let ID: String }
            _ = try await client.sendData(try Endpoint.post("/api/artifacts/delete", body: Body(ID: id)))
            artifacts.removeAll { $0.id == id }
            MagpieHaptics.success()
            return true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    // MARK: - Phase 12 元信息 / 复制 / 清理 / 新建 / 导入 / 共享站点 / ACL

    func updateMeta(
        client: MagpieAPIClient,
        id: String,
        title: String? = nil,
        description: String? = nil,
        icon: String? = nil,
        folder: String? = nil,
        pinned: Bool? = nil,
        archived: Bool? = nil
    ) async -> Bool {
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            struct Body: Encodable {
                let id: String
                let title: String?
                let description: String?
                let icon: String?
                let folder: String?
                let pinned: Bool?
                let archived: Bool?
            }
            let body = Body(id: id, title: title, description: description, icon: icon, folder: folder, pinned: pinned, archived: archived)
            _ = try await client.sendData(try Endpoint.post("/api/artifacts/meta", body: body))
            await load(client: client)
            MagpieHaptics.success()
            return true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    func duplicate(client: MagpieAPIClient, id: String) async -> Bool {
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            struct Body: Encodable { let ID: String }
            _ = try await client.sendData(try Endpoint.post("/api/artifacts/duplicate", body: Body(ID: id)))
            await load(client: client)
            MagpieHaptics.success()
            return true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    func clearStorage(client: MagpieAPIClient, id: String, what: String) async -> Bool {
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            struct Body: Encodable { let id: String; let what: String }
            _ = try await client.sendData(try Endpoint.post("/api/artifacts/clear", body: Body(id: id, what: what)))
            await load(client: client)
            MagpieHaptics.success()
            return true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    func createArtifact(client: MagpieAPIClient, type: String, title: String, description: String) async -> Bool {
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            struct Body: Encodable { let type: String; let title: String; let description: String }
            _ = try await client.sendData(try Endpoint.post("/api/artifacts/new", body: Body(type: type, title: title, description: description)))
            await load(client: client)
            MagpieHaptics.success()
            return true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    func importArtifact(client: MagpieAPIClient, url: String, inviteToken: String) async -> Bool {
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            struct Body: Encodable { let url: String; let inviteToken: String }
            _ = try await client.sendData(try Endpoint.post("/api/artifacts/import", body: Body(url: url, inviteToken: inviteToken)))
            await load(client: client)
            MagpieHaptics.success()
            return true
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return false
        }
    }

    func setShareSite(client: MagpieAPIClient, url: String) async -> String? {
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            struct Body: Encodable { let url: String }
            struct Resp: Decodable { let url: String? }
            let resp: Resp = try await client.send(.post("/api/artifacts/share-site", body: Body(url: url)), as: Resp.self)
            MagpieHaptics.success()
            return resp.url
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return nil
        }
    }

    func shareAccess(
        client: MagpieAPIClient,
        id: String,
        action: String,
        access: String = "",
        defaultRole: String = "",
        inviteEmail: String = "",
        inviteRole: String = "",
        remove: String = "",
        maxUses: Int = 0,
        ttlHours: Int = 0,
        linkID: String = "",
        requestID: String = "",
        decision: String = ""
    ) async -> ArtifactShareAccessDTO? {
        errorMessage = nil
        do {
            struct Body: Encodable {
                let id: String
                let action: String
                let access: String
                let defaultRole: String
                let inviteEmail: String
                let inviteRole: String
                let remove: String
                let maxUses: Int
                let ttlHours: Int
                let linkId: String
                let requestId: String
                let decision: String
            }
            let body = Body(
                id: id,
                action: action,
                access: access,
                defaultRole: defaultRole,
                inviteEmail: inviteEmail,
                inviteRole: inviteRole,
                remove: remove,
                maxUses: maxUses,
                ttlHours: ttlHours,
                linkId: linkID,
                requestId: requestID,
                decision: decision
            )
            if action == "invite_link" {
                _ = try await client.sendData(try Endpoint.post("/api/artifacts/share-access", body: body))
                return await shareAccess(client: client, id: id, action: "get")
            }
            return try await client.send(
                .post("/api/artifacts/share-access", body: body),
                as: ArtifactShareAccessDTO.self,
                timeout: 30
            )
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
            return nil
        }
    }
}

/// Library › 产物（Magpie Artifacts）：浏览、新建、导入、管理元信息与共享 ACL。
struct ArtifactsSection: View {
    var searchText: String = ""
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @State private var viewModel = ArtifactsViewModel()
    @State private var selectedArtifact: ArtifactDTO?
    @State private var pendingDelete: ArtifactDTO?
    @State private var copiedLinkNotice: String?
    @State private var showArchived = false
    @State private var showingNewSheet = false
    @State private var showingImportSheet = false
    @State private var showingShareSiteSheet = false

    private var filteredArtifacts: [ArtifactDTO] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = viewModel.artifacts.filter { showArchived ? true : ($0.archived != true) }
        let matched = q.isEmpty ? base : base.filter {
            $0.title.localizedCaseInsensitiveContains(q)
                || $0.id.localizedCaseInsensitiveContains(q)
                || ($0.folder?.localizedCaseInsensitiveContains(q) ?? false)
        }
        return matched.sorted { lhs, rhs in
            if (lhs.pinned == true) != (rhs.pinned == true) {
                return lhs.pinned == true
            }
            return (lhs.updated ?? "") > (rhs.updated ?? "")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                MagpieSectionLabel(
                    title: String(localized: "产物"),
                    detail: "\(filteredArtifacts.count)"
                )
                Spacer()
                if viewModel.isLoading || viewModel.isWorking {
                    ProgressView().controlSize(.small)
                } else {
                    Menu {
                        Button {
                            showingNewSheet = true
                        } label: {
                            Label(String(localized: "新建作品"), systemImage: "plus.square")
                        }
                        Button {
                            showingImportSheet = true
                        } label: {
                            Label(String(localized: "从分享链接导入"), systemImage: "square.and.arrow.down")
                        }
                        Button {
                            showingShareSiteSheet = true
                        } label: {
                            Label(String(localized: "设置共享站点"), systemImage: "globe")
                        }
                        Divider()
                        Button {
                            showArchived.toggle()
                        } label: {
                            Label(
                                showArchived ? String(localized: "隐藏已归档") : String(localized: "显示已归档"),
                                systemImage: showArchived ? "archivebox.fill" : "archivebox"
                            )
                        }
                        Button {
                            guard let client = app.client else { return }
                            Task { await viewModel.load(client: client) }
                        } label: {
                            Label(String(localized: "刷新"), systemImage: "arrow.clockwise")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(MagpieTheme.accent)
                    }
                }
            }

            if let error = viewModel.errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text(error)
                }
                .font(.caption)
                .foregroundStyle(MagpieTheme.red)
                .frame(maxWidth: .infinity, alignment: .leading)
                .magpieCard(padding: 12)
            }

            if let copiedLinkNotice {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                    Text(copiedLinkNotice)
                }
                .font(.caption)
                .foregroundStyle(MagpieTheme.green)
                .frame(maxWidth: .infinity, alignment: .leading)
                .magpieCard(padding: 12)
            }

            if viewModel.isLoading && viewModel.artifacts.isEmpty {
                ProgressView(String(localized: "加载产物列表…"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
            } else if filteredArtifacts.isEmpty {
                emptyState
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(filteredArtifacts) { item in
                        Button {
                            selectedArtifact = item
                        } label: {
                            artifactCard(item)
                        }
                        .buttonStyle(MagpiePressableStyle())
                    }
                }
            }
        }
        .task {
            if let client = app.client, viewModel.artifacts.isEmpty {
                await viewModel.load(client: client)
            }
        }
        .sheet(item: $selectedArtifact) { artifact in
            ArtifactDetailSheet(
                artifact: artifact,
                viewModel: viewModel,
                openRemoteURL: { raw in openRemote(raw) },
                onShare: {
                    guard let client = app.client else { return nil }
                    return await viewModel.share(client: client, id: artifact.id)
                },
                onUnshare: {
                    guard let client = app.client else { return false }
                    return await viewModel.unshare(client: client, id: artifact.id)
                },
                onDelete: {
                    guard let client = app.client else { return false }
                    return await viewModel.delete(client: client, id: artifact.id)
                }
            )
        }
        .sheet(isPresented: $showingNewSheet) {
            ArtifactNewSheet { type, title, desc in
                guard let client = app.client else { return false }
                return await viewModel.createArtifact(client: client, type: type, title: title, description: desc)
            }
        }
        .sheet(isPresented: $showingImportSheet) {
            ArtifactImportSheet { url, token in
                guard let client = app.client else { return false }
                return await viewModel.importArtifact(client: client, url: url, inviteToken: token)
            }
        }
        .sheet(isPresented: $showingShareSiteSheet) {
            ArtifactShareSiteSheet { url in
                guard let client = app.client else { return nil }
                return await viewModel.setShareSite(client: client, url: url)
            }
        }
        .alert(
            String(localized: "删除作品「\(pendingDelete?.title ?? "")」？"),
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            )
        ) {
            Button(String(localized: "删除"), role: .destructive) {
                if let item = pendingDelete, let client = app.client {
                    Task { _ = await viewModel.delete(client: client, id: item.id) }
                }
                pendingDelete = nil
            }
            Button(String(localized: "取消"), role: .cancel) { pendingDelete = nil }
        } message: {
            Text(String(localized: "会同时删除该作品的所有历史版本。"))
        }
    }

    private func artifactCard(_ item: ArtifactDTO) -> some View {
        let latest = item.versions.first
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(MagpieTheme.accentSoft)
                        .frame(width: 38, height: 38)
                    if let icon = item.icon, !icon.isEmpty, icon.count <= 4 {
                        Text(icon).font(.system(size: 18))
                    } else {
                        Image(systemName: "doc.richtext.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(MagpieTheme.accent)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        if item.pinned == true {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(MagpieTheme.amber)
                        }
                        Text(item.title.isEmpty ? item.id : item.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(MagpieTheme.textPrimary)
                            .lineLimit(1)
                        if item.archived == true {
                            MagpieStatusChip(text: String(localized: "已归档"), color: MagpieTheme.textMuted)
                        }
                        if let shared = item.shared, !shared.isEmpty {
                            MagpieStatusChip(text: String(localized: "已分享"), color: MagpieTheme.green)
                        }
                    }

                    if let desc = item.description, !desc.isEmpty {
                        Text(desc)
                            .font(.caption2)
                            .foregroundStyle(MagpieTheme.textSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(MagpieTheme.textMuted)
            }

            HStack(spacing: 8) {
                if let folder = item.folder, !folder.isEmpty {
                    Label(folder, systemImage: "folder")
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textSecondary)
                }
                Text(String(localized: "\(item.versions.count) 个版本"))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(MagpieTheme.textMuted)
                if let agent = latest?.displayAgent {
                    Text("· \(agent)")
                        .font(.caption2)
                        .foregroundStyle(MagpieTheme.textMuted)
                }
                Spacer()
                let total = item.totalBytes ?? latest?.size ?? 0
                if total > 0 {
                    Text(ByteCountFormatter.string(fromByteCount: total, countStyle: .file))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(MagpieTheme.textMuted)
                }
            }
        }
        .magpieLiquidCard(padding: 12, cornerRadius: 18)
        .contextMenu {
            Button {
                openRemote(item.url)
            } label: {
                Label(String(localized: "在浏览器打开"), systemImage: "safari")
            }
            Button {
                guard let client = app.client else { return }
                Task { _ = await viewModel.updateMeta(client: client, id: item.id, pinned: !(item.pinned ?? false)) }
            } label: {
                Label(
                    item.pinned == true ? String(localized: "取消置顶") : String(localized: "置顶"),
                    systemImage: item.pinned == true ? "pin.slash" : "pin"
                )
            }
            Button {
                guard let client = app.client else { return }
                Task { _ = await viewModel.duplicate(client: client, id: item.id) }
            } label: {
                Label(String(localized: "复制副本"), systemImage: "doc.on.doc")
            }
            Button {
                guard let client = app.client else { return }
                Task { _ = await viewModel.updateMeta(client: client, id: item.id, archived: !(item.archived ?? false)) }
            } label: {
                Label(
                    item.archived == true ? String(localized: "取消归档") : String(localized: "归档"),
                    systemImage: "archivebox"
                )
            }
            if let shared = item.shared, !shared.isEmpty {
                Button {
                    UIPasteboard.general.string = shared
                    copiedLinkNotice = String(localized: "已复制分享链接")
                    MagpieHaptics.success()
                } label: {
                    Label(String(localized: "复制分享链接"), systemImage: "link")
                }
            }
            Button(role: .destructive) {
                pendingDelete = item
            } label: {
                Label(String(localized: "删除作品"), systemImage: "trash")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.richtext")
                .font(.system(size: 32))
                .foregroundStyle(MagpieTheme.textMuted.opacity(0.65))
            Text(String(localized: "暂无产物"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MagpieTheme.textPrimary)
            if !viewModel.agents.isEmpty {
                Text(String(localized: "支持发布产物的 Agent：\(viewModel.agents.joined(separator: "、"))"))
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.textSecondary)
                    .multilineTextAlignment(.center)
            } else {
                Text(String(localized: "Agent 通过 Magpie Artifacts MCP 发布网页、图表或报告后会显示在这里。"))
                    .font(.caption)
                    .foregroundStyle(MagpieTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .magpieCard()
    }

    private func openRemote(_ raw: String) {
        if let base = app.activeURL,
           let url = ArtifactDTO.remoteURL(from: raw, serverBaseURL: base) {
            openURL(url)
        } else if let url = URL(string: raw) {
            openURL(url)
        }
    }
}

private struct ArtifactDetailSheet: View {
    let artifact: ArtifactDTO
    var viewModel: ArtifactsViewModel
    let openRemoteURL: (String) -> Void
    let onShare: () async -> String?
    let onUnshare: () async -> Bool
    let onDelete: () async -> Bool

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var shareURL: String?
    @State private var lanState: ArtifactDTO.LANState?
    @State private var working = false
    @State private var showingDeleteConfirm = false
    @State private var showingMetaSheet = false
    @State private var showingAccessSheet = false
    @State private var clearTarget: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            if let icon = artifact.icon, !icon.isEmpty, icon.count <= 4 {
                                Text(icon).font(.headline)
                            }
                            Text(artifact.title.isEmpty ? artifact.id : artifact.title)
                                .font(.headline)
                                .foregroundStyle(MagpieTheme.textPrimary)
                        }
                        if let desc = artifact.description, !desc.isEmpty {
                            Text(desc)
                                .font(.caption)
                                .foregroundStyle(MagpieTheme.textSecondary)
                        }
                        HStack(spacing: 8) {
                            Button {
                                openRemoteURL(artifact.url)
                            } label: {
                                Label(String(localized: "打开最新预览"), systemImage: "safari.fill")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(MagpiePrimaryButtonStyle(tint: MagpieTheme.accent))

                            Button {
                                showingMetaSheet = true
                            } label: {
                                Label(String(localized: "编辑信息"), systemImage: "pencil")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.bordered)
                        }
                        HStack(spacing: 8) {
                            if let link = shareURL ?? artifact.shared, !link.isEmpty {
                                Button {
                                    UIPasteboard.general.string = link
                                    MagpieHaptics.success()
                                } label: {
                                    Label(String(localized: "复制分享链接"), systemImage: "link")
                                        .font(.caption.weight(.semibold))
                                }
                                .buttonStyle(.bordered)

                                Button {
                                    showingAccessSheet = true
                                } label: {
                                    Label(String(localized: "共享权限"), systemImage: "person.badge.key")
                                        .font(.caption.weight(.semibold))
                                }
                                .buttonStyle(.bordered)

                                Button(role: .destructive) {
                                    working = true
                                    Task {
                                        if await onUnshare() {
                                            shareURL = ""
                                        }
                                        working = false
                                    }
                                } label: {
                                    Text(String(localized: "取消分享"))
                                        .font(.caption.weight(.semibold))
                                }
                                .buttonStyle(.bordered)
                            } else {
                                Button {
                                    working = true
                                    Task {
                                        if let url = await onShare() {
                                            shareURL = url
                                            UIPasteboard.general.string = url
                                        }
                                        working = false
                                    }
                                } label: {
                                    Label(String(localized: "公开分享"), systemImage: "square.and.arrow.up")
                                        .font(.caption.weight(.semibold))
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .disabled(working)

                        Divider().background(MagpieTheme.borderSubtle)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Label(String(localized: "局域网分享"), systemImage: "wifi")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(MagpieTheme.textPrimary)
                                Spacer()
                                Toggle("", isOn: Binding(
                                    get: { lanState?.on ?? (artifact.lan == true) },
                                    set: { on in
                                        guard let client = app.client else { return }
                                        working = true
                                        Task {
                                            lanState = await viewModel.lanShare(client: client, id: artifact.id, on: on)
                                            working = false
                                        }
                                    }
                                ))
                                .labelsHidden()
                                .tint(MagpieTheme.green)
                                .disabled(working || (lanState?.cant?.isEmpty == false))
                            }
                            if let cant = lanState?.cant, !cant.isEmpty {
                                Text(cant == "container"
                                     ? String(localized: "当前 magpie 运行在容器内，局域网设备无法直接访问。")
                                     : String(localized: "当前电脑未连接到局域网。"))
                                    .font(.caption2)
                                    .foregroundStyle(MagpieTheme.amber)
                            } else if lanState?.on == true, let urls = lanState?.urls, !urls.isEmpty {
                                ForEach(urls, id: \.self) { url in
                                    HStack(spacing: 6) {
                                        Text(url)
                                            .font(.system(size: 10.5, design: .monospaced))
                                            .foregroundStyle(MagpieTheme.accent)
                                            .lineLimit(1)
                                            .textSelection(.enabled)
                                        Spacer()
                                        Button {
                                            UIPasteboard.general.string = url
                                            MagpieHaptics.success()
                                        } label: {
                                            Image(systemName: "doc.on.doc")
                                                .font(.caption2)
                                        }
                                        .buttonStyle(.plain)
                                        .foregroundStyle(MagpieTheme.accent)
                                    }
                                }
                            }
                        }
                        .task {
                            if let client = app.client {
                                lanState = await viewModel.lanShare(client: client, id: artifact.id, on: nil)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .magpieCard()

                    // 存储与操作卡片（Phase 12 db / assets stats & clear / duplicate）
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label(String(localized: "存储占用"), systemImage: "internaldrive")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(MagpieTheme.textMuted)
                            Spacer()
                            let total = artifact.totalBytes ?? 0
                            Text(ByteCountFormatter.string(fromByteCount: total, countStyle: .file))
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(MagpieTheme.textSecondary)
                        }
                        HStack(spacing: 12) {
                            Text(String(localized: "数据库：\(artifact.dbDocs ?? 0) 条 · \(ByteCountFormatter.string(fromByteCount: artifact.dbBytes ?? 0, countStyle: .file))"))
                                .font(.caption2)
                                .foregroundStyle(MagpieTheme.textSecondary)
                            Spacer()
                            Button(String(localized: "清空数据")) { clearTarget = "db" }
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(MagpieTheme.amber)
                                .buttonStyle(.plain)
                        }
                        HStack(spacing: 12) {
                            Text(String(localized: "资源文件：\(artifact.assetFiles ?? 0) 个 · \(ByteCountFormatter.string(fromByteCount: artifact.assetBytes ?? 0, countStyle: .file))"))
                                .font(.caption2)
                                .foregroundStyle(MagpieTheme.textSecondary)
                            Spacer()
                            Button(String(localized: "清空资源")) { clearTarget = "assets" }
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(MagpieTheme.amber)
                                .buttonStyle(.plain)
                        }
                        Divider().background(MagpieTheme.borderSubtle)
                        Button {
                            guard let client = app.client else { return }
                            working = true
                            Task {
                                _ = await viewModel.duplicate(client: client, id: artifact.id)
                                working = false
                            }
                        } label: {
                            Label(String(localized: "复制为新作品"), systemImage: "doc.on.doc")
                                .font(.caption.weight(.semibold))
                        }
                        .disabled(working)
                    }
                    .magpieCard()

                    if !artifact.versions.isEmpty {
                        MagpieSectionLabel(
                            title: String(localized: "版本历史"),
                            detail: "\(artifact.versions.count)"
                        )
                        VStack(spacing: 0) {
                            ForEach(Array(artifact.versions.enumerated()), id: \.element.id) { index, ver in
                                Button {
                                    openRemoteURL(ver.url)
                                } label: {
                                    HStack(spacing: 10) {
                                        Text("v\(ver.n)")
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundStyle(MagpieTheme.accent)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(MagpieTheme.accentSoft, in: Capsule())

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(ver.label?.isEmpty == false ? ver.label! : String(localized: "版本 \(ver.n)"))
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(MagpieTheme.textPrimary)
                                            HStack(spacing: 6) {
                                                if let agent = ver.displayAgent {
                                                    Text(agent)
                                                }
                                                if let files = ver.files {
                                                    Text(String(localized: "\(files) 个文件"))
                                                }
                                                if let size = ver.size, size > 0 {
                                                    Text(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))
                                                }
                                            }
                                            .font(.caption2)
                                            .foregroundStyle(MagpieTheme.textMuted)
                                        }

                                        Spacer()

                                        Image(systemName: "arrow.up.right.square")
                                            .font(.caption)
                                            .foregroundStyle(MagpieTheme.textMuted)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if index < artifact.versions.count - 1 {
                                    Divider().background(MagpieTheme.borderSubtle).padding(.leading, 48)
                                }
                            }
                        }
                        .magpieCard(padding: 0)
                    }

                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Label(String(localized: "删除作品"), systemImage: "trash")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(MagpieTheme.red)
                    .background(MagpieTheme.redSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .padding(16)
            }
            .magpiePageBackground()
            .navigationTitle(String(localized: "作品详情"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "完成")) { dismiss() }
                }
            }
            .sheet(isPresented: $showingMetaSheet) {
                ArtifactMetaEditSheet(artifact: artifact) { title, desc, icon, folder, pinned, archived in
                    guard let client = app.client else { return false }
                    return await viewModel.updateMeta(
                        client: client,
                        id: artifact.id,
                        title: title,
                        description: desc,
                        icon: icon,
                        folder: folder,
                        pinned: pinned,
                        archived: archived
                    )
                }
            }
            .sheet(isPresented: $showingAccessSheet) {
                ArtifactShareAccessSheet(artifactID: artifact.id, viewModel: viewModel)
            }
            .alert(
                clearTarget == "db" ? String(localized: "清空数据库内容？") : String(localized: "清空资源文件？"),
                isPresented: Binding(get: { clearTarget != nil }, set: { if !$0 { clearTarget = nil } })
            ) {
                Button(String(localized: "清空"), role: .destructive) {
                    guard let what = clearTarget, let client = app.client else { return }
                    clearTarget = nil
                    Task { _ = await viewModel.clearStorage(client: client, id: artifact.id, what: what) }
                }
                Button(String(localized: "取消"), role: .cancel) { clearTarget = nil }
            }
            .alert(String(localized: "删除这个作品？"), isPresented: $showingDeleteConfirm) {
                Button(String(localized: "删除"), role: .destructive) {
                    working = true
                    Task {
                        let ok = await onDelete()
                        working = false
                        if ok { dismiss() }
                    }
                }
                Button(String(localized: "取消"), role: .cancel) {}
            }
        }
    }
}

private struct ArtifactMetaEditSheet: View {
    let artifact: ArtifactDTO
    let onSave: (String, String, String, String, Bool, Bool) async -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var desc = ""
    @State private var icon = ""
    @State private var folder = ""
    @State private var pinned = false
    @State private var archived = false
    @State private var saving = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(String(localized: "标题"), text: $title)
                    TextField(String(localized: "描述"), text: $desc)
                    TextField(String(localized: "图标（Emoji）"), text: $icon)
                    TextField(String(localized: "文件夹"), text: $folder)
                    Toggle(String(localized: "置顶"), isOn: $pinned)
                    Toggle(String(localized: "归档"), isOn: $archived)
                }
            }
            .navigationTitle(String(localized: "编辑作品信息"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "保存")) {
                        saving = true
                        Task {
                            let ok = await onSave(title, desc, icon, folder, pinned, archived)
                            saving = false
                            if ok { dismiss() }
                        }
                    }
                    .disabled(saving)
                }
            }
            .onAppear {
                title = artifact.title
                desc = artifact.description ?? ""
                icon = artifact.icon ?? ""
                folder = artifact.folder ?? ""
                pinned = artifact.pinned ?? false
                archived = artifact.archived ?? false
            }
        }
    }
}

private struct ArtifactNewSheet: View {
    let onCreate: (String, String, String) async -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var type = "docs"
    @State private var title = ""
    @State private var desc = ""
    @State private var saving = false

    private let types = ["docs", "slides", "design", "sheets", "data", "whiteboard", "3d"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(String(localized: "模板类型"), selection: $type) {
                        ForEach(types, id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                    TextField(String(localized: "标题"), text: $title)
                    TextField(String(localized: "描述（可选）"), text: $desc)
                }
            }
            .navigationTitle(String(localized: "新建作品"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "创建")) {
                        saving = true
                        Task {
                            let ok = await onCreate(type, title, desc)
                            saving = false
                            if ok { dismiss() }
                        }
                    }
                    .disabled(saving || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

private struct ArtifactImportSheet: View {
    let onImport: (String, String) async -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var url = ""
    @State private var inviteToken = ""
    @State private var saving = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(String(localized: "分享链接 URL"), text: $url)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField(String(localized: "邀请令牌（可选）"), text: $inviteToken)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle(String(localized: "从分享链接导入"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "导入")) {
                        saving = true
                        Task {
                            let ok = await onImport(url.trimmingCharacters(in: .whitespacesAndNewlines), inviteToken.trimmingCharacters(in: .whitespacesAndNewlines))
                            saving = false
                            if ok { dismiss() }
                        }
                    }
                    .disabled(saving || url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

private struct ArtifactShareSiteSheet: View {
    let onSave: (String) async -> String?

    @Environment(\.dismiss) private var dismiss
    @State private var url = ""
    @State private var saving = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("https://share.example.com", text: $url)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } footer: {
                    Text(String(localized: "配置自建共享站点地址；留空并保存可恢复默认。"))
                }
            }
            .navigationTitle(String(localized: "设置共享站点"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "保存")) {
                        saving = true
                        Task {
                            let res = await onSave(url.trimmingCharacters(in: .whitespacesAndNewlines))
                            saving = false
                            if res != nil { dismiss() }
                        }
                    }
                    .disabled(saving)
                }
            }
        }
    }
}

private struct ArtifactShareAccessSheet: View {
    let artifactID: String
    var viewModel: ArtifactsViewModel

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var state: ArtifactShareAccessDTO?
    @State private var loading = true
    @State private var inviteEmail = ""
    @State private var inviteRole = "view"
    @State private var working = false

    private let roles = ["view", "comment", "interact", "edit", "admin"]

    var body: some View {
        NavigationStack {
            Form {
                if loading {
                    ProgressView()
                } else {
                    Section(String(localized: "访问模式")) {
                        Picker(String(localized: "谁可访问"), selection: Binding(
                            get: { state?.access ?? "anyone" },
                            set: { val in updateAccess(access: val) }
                        )) {
                            Text(String(localized: "任何人")).tag("anyone")
                            Text(String(localized: "仅受邀用户")).tag("invited")
                        }
                        Picker(String(localized: "默认角色"), selection: Binding(
                            get: { state?.defaultRole ?? "view" },
                            set: { val in updateAccess(defaultRole: val) }
                        )) {
                            ForEach(roles, id: \.self) { r in Text(r).tag(r) }
                        }
                    }

                    Section(String(localized: "邀请协作者")) {
                        TextField(String(localized: "邮箱地址"), text: $inviteEmail)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Picker(String(localized: "角色"), selection: $inviteRole) {
                            ForEach(roles, id: \.self) { r in Text(r).tag(r) }
                        }
                        Button(String(localized: "发送邀请")) {
                            let email = inviteEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !email.isEmpty else { return }
                            updateAccess(inviteEmail: email, inviteRole: inviteRole)
                            inviteEmail = ""
                        }
                        .disabled(working || inviteEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    if let acl = state?.acl, !acl.isEmpty {
                        Section(String(localized: "已授权列表")) {
                            ForEach(acl) { entry in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(entry.label ?? entry.subject)
                                        Text(entry.role).font(.caption2).foregroundStyle(MagpieTheme.textMuted)
                                    }
                                    Spacer()
                                    Button(String(localized: "移除"), role: .destructive) {
                                        updateAccess(remove: entry.subject)
                                    }
                                    .font(.caption)
                                }
                            }
                        }
                    }

                    Section(String(localized: "邀请链接")) {
                        Button(String(localized: "生成邀请链接")) {
                            guard let client = app.client else { return }
                            working = true
                            Task {
                                if let next = await viewModel.shareAccess(
                                    client: client,
                                    id: artifactID,
                                    action: "invite_link",
                                    inviteRole: inviteRole,
                                    maxUses: 10,
                                    ttlHours: 72
                                ) {
                                    state = next
                                }
                                working = false
                            }
                        }
                        .disabled(working)

                        ForEach(state?.links ?? []) { link in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(link.url ?? link.token ?? link.id)
                                        .font(.system(size: 11, design: .monospaced))
                                        .lineLimit(1)
                                    Text("\(link.role ?? "view") · \(link.uses ?? 0)/\(link.maxUses ?? 0)")
                                        .font(.caption2)
                                        .foregroundStyle(MagpieTheme.textMuted)
                                }
                                Spacer()
                                if let u = link.url, !u.isEmpty {
                                    Button {
                                        UIPasteboard.general.string = u
                                        MagpieHaptics.success()
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                    }
                                }
                                Button(role: .destructive) {
                                    guard let client = app.client, let lid = link.linkID else { return }
                                    Task {
                                        if let next = await viewModel.shareAccess(client: client, id: artifactID, action: "revoke_link", linkID: lid) {
                                            state = next
                                        }
                                    }
                                } label: {
                                    Image(systemName: "trash")
                                }
                            }
                        }
                    }

                    if let reqs = state?.requests, !reqs.isEmpty {
                        Section(String(localized: "待审批申请")) {
                            ForEach(reqs) { req in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(req.name ?? req.visitor ?? req.id).font(.subheadline.weight(.medium))
                                    if let note = req.note, !note.isEmpty {
                                        Text(note).font(.caption2).foregroundStyle(MagpieTheme.textMuted)
                                    }
                                    HStack(spacing: 12) {
                                        Button(String(localized: "批准")) { decide(req.id, "approve") }
                                            .buttonStyle(.borderedProminent)
                                            .controlSize(.small)
                                        Button(String(localized: "拒绝"), role: .destructive) { decide(req.id, "deny") }
                                            .buttonStyle(.bordered)
                                            .controlSize(.small)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(String(localized: "共享权限"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "完成")) { dismiss() }
                }
            }
            .task {
                guard let client = app.client else { loading = false; return }
                state = await viewModel.shareAccess(client: client, id: artifactID, action: "get")
                loading = false
            }
        }
    }

    private func updateAccess(
        access: String = "",
        defaultRole: String = "",
        inviteEmail: String = "",
        inviteRole: String = "",
        remove: String = ""
    ) {
        guard let client = app.client else { return }
        working = true
        Task {
            if let next = await viewModel.shareAccess(
                client: client,
                id: artifactID,
                action: "set",
                access: access,
                defaultRole: defaultRole,
                inviteEmail: inviteEmail,
                inviteRole: inviteRole,
                remove: remove
            ) {
                state = next
            }
            working = false
        }
    }

    private func decide(_ requestID: String, _ decision: String) {
        guard let client = app.client else { return }
        working = true
        Task {
            if let next = await viewModel.shareAccess(client: client, id: artifactID, action: "decide", requestID: requestID, decision: decision) {
                state = next
            }
            working = false
        }
    }
}
