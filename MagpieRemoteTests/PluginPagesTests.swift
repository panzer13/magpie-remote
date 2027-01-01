import Foundation
import XCTest
@testable import MagpieRemote

@MainActor
final class PluginPagesTests: XCTestCase {
    func testSameOriginAndFramedURLValidation() throws {
        let base = try XCTUnwrap(URL(string: "https://magpie.example.com:8443"))

        let relative = try XCTUnwrap(
            PluginPageURLHelper.sameOriginURL(from: "/_magpie/plugin/abc123/index.html", relativeTo: base)
        )
        XCTAssertEqual(relative.absoluteString, "https://magpie.example.com:8443/_magpie/plugin/abc123/index.html")

        let framed = try XCTUnwrap(
            PluginPageURLHelper.framedURL(from: "/_magpie/plugin/abc123/index.html", relativeTo: base)
        )
        let comps = try XCTUnwrap(URLComponents(url: framed, resolvingAgainstBaseURL: false))
        XCTAssertEqual(comps.queryItems?.first(where: { $0.name == "_o" })?.value, "https://magpie.example.com:8443")

        // 已有 _o 不重复追加
        let framedAgain = try XCTUnwrap(
            PluginPageURLHelper.framedURL(from: framed.absoluteString, relativeTo: base)
        )
        let againComps = try XCTUnwrap(URLComponents(url: framedAgain, resolvingAgainstBaseURL: false))
        XCTAssertEqual(againComps.queryItems?.filter({ $0.name == "_o" }).count, 1)

        // 拒绝跨源、不同端口、凭据与非 http(s)
        XCTAssertNil(PluginPageURLHelper.sameOriginURL(from: "https://evil.example.com/_magpie/plugin/x", relativeTo: base))
        XCTAssertNil(PluginPageURLHelper.sameOriginURL(from: "https://magpie.example.com:9999/_magpie/plugin/x", relativeTo: base))
        XCTAssertNil(PluginPageURLHelper.sameOriginURL(from: "https://user:pass@magpie.example.com:8443/x", relativeTo: base))
        XCTAssertNil(PluginPageURLHelper.sameOriginURL(from: "javascript:alert(1)", relativeTo: base))
    }

    func testExternalURLValidation() throws {
        let base = try XCTUnwrap(URL(string: "https://magpie.example.com:8443"))

        XCTAssertEqual(
            PluginPageURLHelper.externalURL(from: "https://github.com/yetone/magpie", excludingOriginOf: base)?.absoluteString,
            "https://github.com/yetone/magpie"
        )
        XCTAssertNil(PluginPageURLHelper.externalURL(from: "https://magpie.example.com:8443/api/state", excludingOriginOf: base))
        XCTAssertNil(PluginPageURLHelper.externalURL(from: "https://user:pass@github.com/", excludingOriginOf: base))
        XCTAssertNil(PluginPageURLHelper.externalURL(from: "javascript:void(0)", excludingOriginOf: base))
    }

    func testBridgeHostHTMLSandboxesAndEscapesScriptTags() throws {
        let frameURL = try XCTUnwrap(URL(string: "https://magpie.example.com/_magpie/plugin/tok/index.html?_o=https%3A%2F%2Fmagpie.example.com"))
        let html = PluginPageBridgeHost.hostHTML(
            frameURL: frameURL,
            title: "Demo</script><img src=x>",
            isPanel: false,
            service: "svc/",
            isDark: true,
            language: "zh-Hans"
        )
        XCTAssertTrue(html.contains(#"sandbox="allow-scripts allow-downloads allow-forms""#))
        XCTAssertTrue(html.contains(#"referrerpolicy="no-referrer""#))
        XCTAssertFalse(html.contains("Demo</script>"))
        XCTAssertTrue(html.contains(#"Demo<\/script>"#))
        XCTAssertTrue(html.contains("ev.source !== frame.contentWindow"))
    }

    func testAppModelPluginPagesSyncAndDisconnectClears() throws {
        let json = """
        [
          {
            "spec": "@community/day-card",
            "name": "day-card",
            "key": "day-card",
            "title": "Day Card",
            "titles": {"zh": "日报卡片"},
            "url": "/_magpie/plugin/tok/index.html",
            "reads": ["usage"]
          }
        ]
        """.data(using: .utf8)!
        let pages = try JSONDecoder().decode([PluginPageDTO].self, from: json)

        let suiteName = "app.magpie.tests.pluginpages.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { UserDefaults().removePersistentDomain(forName: suiteName) }

        let app = AppModel(defaults: defaults)
        app.syncPluginPages(pages)
        XCTAssertEqual(app.pluginPages.count, 1)
        XCTAssertEqual(app.pluginPages.first?.id, "day-card")
        XCTAssertEqual(app.pluginPages.first?.reads, ["usage"])

        let target = PluginPageTarget(page: pages[0])
        XCTAssertFalse(target.isPanel)
        XCTAssertEqual(target.reads, ["usage"])

        app.disconnect()
        XCTAssertTrue(app.pluginPages.isEmpty)
        XCTAssertTrue(app.pluginPanels.isEmpty)
        XCTAssertNil(app.tlsMaterial)
    }
}
