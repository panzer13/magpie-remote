import SwiftUI
import UIKit
import WebKit

/// 统一承载插件自定义页面与内嵌面板的打开目标。
struct PluginPageTarget: Identifiable, Hashable, Sendable {
    let id: String
    let spec: String
    let title: String
    let subtitle: String
    let urlPath: String
    let reads: [String]
    let service: String?
    let isPanel: Bool

    init(page: PluginPageDTO) {
        self.id = "page:\(page.id)"
        self.spec = page.spec
        self.title = page.displayTitle
        self.subtitle = page.spec
        self.urlPath = page.url
        self.reads = page.reads ?? []
        self.service = page.service
        self.isPanel = false
    }

    init(panel: PluginPanelDTO) {
        self.id = "panel:\(panel.id)"
        self.title = panel.displayTitle
        self.spec = panel.spec
        self.subtitle = "\(panel.slot) · \(panel.spec)"
        self.urlPath = panel.url
        self.reads = panel.reads ?? []
        self.service = nil
        self.isPanel = true
    }
}

/// 生成与上游 `pluginpages.js` 兼容的同源沙盒宿主 HTML 与主题 JSON。
enum PluginPageBridgeHost {
    static func themePayload(isDark: Bool, language: String) -> [String: Any] {
        let tokens: [String: String] = isDark
            ? [
                "bg": "#000000",
                "card": "#1c1c1e",
                "pane": "#1c1c1e",
                "fg": "#ffffff",
                "fg-2": "#e5e5ea",
                "muted": "#8e8e93",
                "faint": "#636366",
                "line": "rgba(255,255,255,0.12)",
                "accent": "#6366f1",
                "accent-soft": "rgba(99,102,241,0.18)",
                "accent-fg": "#ffffff",
                "green": "#30d158",
                "red": "#ff453a",
                "amber": "#ffd60a",
                "font": "-apple-system, BlinkMacSystemFont, 'SF Pro Text', sans-serif",
                "code": "'SF Mono', ui-monospace, monospace",
            ]
            : [
                "bg": "#f2f2f7",
                "card": "#ffffff",
                "pane": "#ffffff",
                "fg": "#111827",
                "fg-2": "#374151",
                "muted": "#6b7280",
                "faint": "#9ca3af",
                "line": "rgba(0,0,0,0.08)",
                "accent": "#4f46e5",
                "accent-soft": "rgba(79,70,229,0.12)",
                "accent-fg": "#ffffff",
                "green": "#16a34a",
                "red": "#dc2626",
                "amber": "#d97706",
                "font": "-apple-system, BlinkMacSystemFont, 'SF Pro Text', sans-serif",
                "code": "'SF Mono', ui-monospace, monospace",
            ]
        return [
            "dark": isDark,
            "lang": language,
            "tokens": tokens,
            "wall": false,
        ]
    }

    static func jsonString(_ value: Any) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed]),
              let string = String(data: data, encoding: .utf8) else {
            return "null"
        }
        return string
            .replacingOccurrences(of: "</", with: "<\\/")
            .replacingOccurrences(of: "\u{2028}", with: "\\u2028")
            .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
    }

    /// 构造与官方 `pluginpages.js` 一致的沙盒 `iframe` 宿主文档。
    /// 宿主与 `iframe` 处于同一 `baseURL` 源下，既满足服务端 `frame-ancestors 'self'`，
    /// 又把插件页面限制在 `sandbox="allow-scripts allow-downloads allow-forms"` 内。
    static func hostHTML(
        frameURL: URL,
        title: String,
        isPanel: Bool,
        service: String?,
        isDark: Bool,
        language: String
    ) -> String {
        let initialTheme = jsonString(themePayload(isDark: isDark, language: language))
        let srcLiteral = jsonString(frameURL.absoluteString)
        let titleLiteral = jsonString(title)
        let serviceLiteral = jsonString(isPanel ? "" : (service ?? ""))
        let panelLiteral = isPanel ? "true" : "false"
        let bg = isDark ? "#000000" : "#f2f2f7"

        return """
        <!doctype html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
        <style>
          html, body { margin: 0; padding: 0; width: 100%; height: 100%; background: \(bg); overflow: hidden; }
          iframe { display: block; width: 100%; height: 100%; border: 0; background: transparent; }
        </style>
        </head>
        <body>
        <iframe id="mp" sandbox="allow-scripts allow-downloads allow-forms" referrerpolicy="no-referrer" allow=""></iframe>
        <script>
        (() => {
          const frame = document.getElementById('mp');
          const pending = new Map();
          let currentTheme = \(initialTheme);
          const isPanel = \(panelLiteral);
          const serviceURL = \(serviceLiteral);
          frame.title = \(titleLiteral);

          function post(msg) {
            frame.contentWindow?.postMessage({ magpie: 1, ...msg }, '*');
          }

          window.__magpiePushTheme = (theme) => {
            currentTheme = theme;
            document.documentElement.style.background = theme.tokens?.bg || '';
            document.body.style.background = theme.tokens?.bg || '';
            post({ event: 'theme', data: currentTheme });
          };

          window.__magpieResolve = (id, result, error) => {
            const entry = pending.get(id);
            if (!entry) return;
            pending.delete(id);
            if (error !== undefined && error !== null && error !== '') {
              post({ id: entry.msgId, error: String(error) });
            } else {
              post({ id: entry.msgId, result });
            }
          };

          window.addEventListener('message', (ev) => {
            if (!ev.source || ev.source !== frame.contentWindow) return;
            const m = ev.data;
            if (!m || typeof m !== 'object' || m.magpie !== 1 || typeof m.method !== 'string') return;
            if (m.method === 'hello') {
              post({
                id: m.id,
                result: { ...currentTheme, panel: isPanel, context: {}, service: serviceURL, visible: true }
              });
              window.webkit?.messageHandlers?.magpieBridge?.postMessage({ method: 'hello' });
              return;
            }
            if (m.method === 'theme') {
              post({ id: m.id, result: currentTheme });
              return;
            }
            if (m.method === 'size' || m.method === 'busy') {
              return;
            }
            if (m.method === 'error') {
              window.webkit?.messageHandlers?.magpieBridge?.postMessage({
                method: 'error',
                params: m.params || {}
              });
              return;
            }
            const reqId = String(m.id ?? Math.random().toString(36).slice(2));
            pending.set(reqId, { msgId: m.id });
            const handler = window.webkit?.messageHandlers?.magpieBridge;
            if (!handler) {
              window.__magpieResolve(reqId, null, 'Bridge unavailable');
              return;
            }
            handler.postMessage({ id: reqId, method: m.method, params: m.params || {} });
          });

          frame.src = \(srcLiteral);
        })();
        </script>
        </body>
        </html>
        """
    }
}

/// 嵌入式的 `WKWebView` 组件：复用当前连接 Cookie / `mTLS` 与 `window.magpie` 桥接协议。
struct PluginPageWebView: UIViewRepresentable {
    let target: PluginPageTarget
    let baseURL: URL
    let client: MagpieAPIClient
    let tlsMaterial: ClientTLSMaterial?
    let reloadToken: Int
    @Binding var isLoading: Bool
    @Binding var errorMessage: String?

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        let proxy = WeakScriptMessageHandler(target: context.coordinator)
        contentController.add(proxy, name: "magpieBridge")

        let config = WKWebViewConfiguration()
        config.userContentController = contentController
        config.websiteDataStore = .default()
        config.preferences.javaScriptCanOpenWindowsAutomatically = false

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .systemGroupedBackground
        webView.scrollView.backgroundColor = .systemGroupedBackground
        context.coordinator.webView = webView
        context.coordinator.startLoad(forceSignIn: !client.hasCookie)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let coordinator = context.coordinator
        let previousTargetID = coordinator.loadedTargetID
        let previousReloadToken = coordinator.loadedReloadToken
        let previousDark = coordinator.lastIsDark
        coordinator.parent = self

        let isDark = colorScheme == .dark
        if previousTargetID != target.id || previousReloadToken != reloadToken {
            coordinator.startLoad(forceSignIn: !client.hasCookie)
        } else if previousDark != isDark {
            coordinator.pushTheme(isDark: isDark)
        }
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "magpieBridge")
        webView.navigationDelegate = nil
        webView.stopLoading()
    }

    /// 避免 `WKUserContentController` 强引用 Coordinator 导致循环引用泄漏。
    private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
        weak var target: WKScriptMessageHandler?
        init(target: WKScriptMessageHandler) {
            self.target = target
        }
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            target?.userContentController(userContentController, didReceive: message)
        }
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var parent: PluginPageWebView
        weak var webView: WKWebView?
        var loadedTargetID: String?
        var loadedReloadToken: Int = -1
        var lastIsDark: Bool?
        private var loadTask: Task<Void, Never>?

        init(parent: PluginPageWebView) {
            self.parent = parent
        }

        deinit {
            loadTask?.cancel()
        }

        private var preferredLang: String {
            Locale.preferredLanguages.first ?? "zh-Hans"
        }

        func startLoad(forceSignIn: Bool) {
            guard let webView else { return }
            loadTask?.cancel()

            let target = parent.target
            let baseURL = parent.baseURL
            let client = parent.client
            let isDark = parent.colorScheme == .dark
            loadedTargetID = target.id
            loadedReloadToken = parent.reloadToken
            lastIsDark = isDark

            guard let frameURL = PluginPageURLHelper.framedURL(from: target.urlPath, relativeTo: baseURL) else {
                parent.isLoading = false
                parent.errorMessage = String(localized: "插件页面地址无效或不属于当前服务器。")
                return
            }

            parent.isLoading = true
            parent.errorMessage = nil

            let html = PluginPageBridgeHost.hostHTML(
                frameURL: frameURL,
                title: target.title,
                isPanel: target.isPanel,
                service: target.service,
                isDark: isDark,
                language: preferredLang
            )

            loadTask = Task { @MainActor [weak self, weak webView] in
                if forceSignIn {
                    try? await client.signIn()
                }
                guard !Task.isCancelled, let self, let webView else { return }

                let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
                let cookies = HTTPCookieStorage.shared.cookies(for: baseURL) ?? []
                for cookie in cookies {
                    await cookieStore.setCookie(cookie)
                }
                guard !Task.isCancelled else { return }

                let originBase = PluginPageURLHelper.originString(for: baseURL).flatMap(URL.init(string:)) ?? baseURL
                webView.loadHTMLString(html, baseURL: originBase)
            }
        }

        func pushTheme(isDark: Bool) {
            lastIsDark = isDark
            guard let webView else { return }
            let payload = PluginPageBridgeHost.themePayload(isDark: isDark, language: preferredLang)
            let literal = PluginPageBridgeHost.jsonString(payload)
            webView.evaluateJavaScript("window.__magpiePushTheme && window.__magpiePushTheme(\(literal));")
        }

        // MARK: - WKNavigationDelegate

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // 等待 iframe 发送 hello 才算真正就绪，但先关闭主壳菊花避免长时间卡死。
            parent.isLoading = false
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleNavigationError(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleNavigationError(error)
        }

        private func handleNavigationError(_ error: Error) {
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
                return
            }
            parent.isLoading = false
            parent.errorMessage = error.localizedDescription
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.cancel)
                return
            }
            if url.scheme == "about" {
                decisionHandler(.allow)
                return
            }
            if PluginPageURLHelper.sameOriginURL(from: url.absoluteString, relativeTo: parent.baseURL) != nil {
                decisionHandler(.allow)
                return
            }
            if navigationAction.targetFrame?.isMainFrame == true,
               let external = PluginPageURLHelper.externalURL(from: url.absoluteString, excludingOriginOf: parent.baseURL) {
                parent.openURL(external)
            }
            decisionHandler(.cancel)
        }

        func webView(
            _ webView: WKWebView,
            didReceive challenge: URLAuthenticationChallenge,
            completionHandler: @escaping @MainActor (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
        ) {
            if let material = parent.tlsMaterial {
                MagpieTLSSessionDelegate.handle(challenge: challenge, material: material, completionHandler: completionHandler)
            } else {
                completionHandler(.performDefaultHandling, nil)
            }
        }

        // MARK: - WKScriptMessageHandler

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "magpieBridge",
                  let dict = message.body as? [String: Any],
                  let method = dict["method"] as? String else {
                return
            }

            if method == "hello" {
                parent.isLoading = false
                parent.errorMessage = nil
                return
            }

            if method == "error" {
                let params = dict["params"] as? [String: Any]
                let why = (params?["message"] as? String) ?? String(localized: "插件页面加载出错。")
                parent.isLoading = false
                parent.errorMessage = why
                return
            }

            guard let reqId = dict["id"] as? String else { return }
            let params = dict["params"] as? [String: Any] ?? [:]

            Task { @MainActor [weak self] in
                await self?.handleBridgeCall(id: reqId, method: method, params: params)
            }
        }

        private func handleBridgeCall(id: String, method: String, params: [String: Any]) async {
            let target = parent.target
            let client = parent.client
            let baseURL = parent.baseURL

            switch method {
            case "read":
                guard let readName = params["name"] as? String, !readName.isEmpty else {
                    resolveBridge(id: id, result: nil, error: String(localized: "缺少读取项名称"))
                    return
                }
                guard target.reads.contains(readName) else {
                    resolveBridge(id: id, result: nil, error: "\(target.title) doesn't ask to read \(readName)")
                    return
                }
                let readParams = params["params"] as? [String: Any] ?? [:]
                await forwardJSONPost(
                    id: id,
                    client: client,
                    path: "/api/plugin-pages/read",
                    body: ["spec": target.spec, "read": readName, "params": readParams]
                )

            case "options.get":
                await forwardJSONPost(
                    id: id,
                    client: client,
                    path: "/api/plugin-pages/options",
                    body: ["spec": target.spec]
                )

            case "options.set":
                guard let options = params["options"] as? [String: Any] else {
                    resolveBridge(id: id, result: nil, error: "A page's options are an object")
                    return
                }
                await forwardJSONPost(
                    id: id,
                    client: client,
                    path: "/api/plugin-pages/options",
                    body: ["spec": target.spec, "options": options]
                )

            case "text.copy":
                guard let text = params["text"] as? String else {
                    resolveBridge(id: id, result: nil, error: "Missing text")
                    return
                }
                UIPasteboard.general.string = text
                MagpieHaptics.success()
                resolveBridge(id: id, result: ["ok": true], error: nil)

            case "url.open":
                guard let raw = params["url"] as? String,
                      let external = PluginPageURLHelper.externalURL(from: raw, excludingOriginOf: baseURL) else {
                    resolveBridge(id: id, result: nil, error: "magpie.open: external http(s) only")
                    return
                }
                parent.openURL(external)
                resolveBridge(id: id, result: ["ok": true], error: nil)

            default:
                resolveBridge(id: id, result: nil, error: "Unsupported in mobile host: \(method)")
            }
        }

        private func forwardJSONPost(id: String, client: MagpieAPIClient, path: String, body: [String: Any]) async {
            do {
                let bodyData = try JSONSerialization.data(withJSONObject: body)
                let data = try await client.sendData(Endpoint(path: path, method: .post, body: bodyData))
                let parsed = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
                resolveBridge(id: id, result: parsed, error: nil)
            } catch {
                let message = (error as? APIError)?.errorDescription ?? error.localizedDescription
                resolveBridge(id: id, result: nil, error: message)
            }
        }

        private func resolveBridge(id: String, result: Any?, error: String?) {
            guard let webView else { return }
            let idLiteral = PluginPageBridgeHost.jsonString(id)
            let resultLiteral = result.map(PluginPageBridgeHost.jsonString) ?? "null"
            let errorLiteral = error.map(PluginPageBridgeHost.jsonString) ?? "null"
            webView.evaluateJavaScript(
                "window.__magpieResolve && window.__magpieResolve(\(idLiteral), \(resultLiteral), \(errorLiteral));"
            )
        }
    }
}

/// 可复用的插件页面容器（支持 iPad 侧栏直嵌与 iPhone Sheet 弹窗）。
struct PluginPageWebContainerView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    let target: PluginPageTarget
    @State private var reloadToken = 0
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if let client = app.client, let baseURL = app.activeURL {
                ZStack {
                    PluginPageWebView(
                        target: target,
                        baseURL: baseURL,
                        client: client,
                        tlsMaterial: app.tlsMaterial,
                        reloadToken: reloadToken,
                        isLoading: $isLoading,
                        errorMessage: $errorMessage
                    )
                    .ignoresSafeArea(edges: .bottom)

                    if let errorMessage, !errorMessage.isEmpty {
                        errorOverlay(errorMessage)
                    } else if isLoading {
                        ProgressView(String(localized: "正在加载插件页面…"))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            } else {
                ContentUnavailableView(
                    String(localized: "未连接服务器"),
                    systemImage: "wifi.slash",
                    description: Text(String(localized: "连接 magpie 服务端后即可查看插件页面。"))
                )
            }
        }
        .navigationTitle(target.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        errorMessage = nil
                        isLoading = true
                        reloadToken += 1
                    } label: {
                        Label(String(localized: "刷新页面"), systemImage: "arrow.clockwise")
                    }

                    if let baseURL = app.activeURL,
                       let external = PluginPageURLHelper.sameOriginURL(from: target.urlPath, relativeTo: baseURL) {
                        Button {
                            openURL(external)
                        } label: {
                            Label(String(localized: "在浏览器中打开"), systemImage: "safari")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
    }

    private func errorOverlay(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundStyle(MagpieTheme.amber)
            Text(message)
                .font(.caption)
                .foregroundStyle(MagpieTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
            Button(String(localized: "重试")) {
                errorMessage = nil
                isLoading = true
                reloadToken += 1
            }
            .buttonStyle(.borderedProminent)
            .tint(MagpieTheme.accent)
            .controlSize(.small)
        }
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(24)
    }
}

/// 弹窗形式打开插件页面 / 面板。
struct PluginPageWebSheet: View {
    @Environment(\.dismiss) private var dismiss
    let target: PluginPageTarget

    var body: some View {
        NavigationStack {
            PluginPageWebContainerView(target: target)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(String(localized: "关闭")) { dismiss() }
                    }
                }
        }
    }
}

/// iPad 侧栏动态项对应的详情宿主：直接展示单个 `PluginPageDTO` 的内嵌页面。
struct PluginPageSidebarDetailView: View {
    let page: PluginPageDTO

    var body: some View {
        MagpieNavigationContainer {
            PluginPageWebContainerView(target: PluginPageTarget(page: page))
        }
    }
}
