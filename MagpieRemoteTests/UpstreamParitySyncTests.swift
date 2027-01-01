import XCTest
@testable import MagpieRemote

/// 上游 `yetone/magpie` 2026-12-03 → 2026-12-06 增量能力同步回归单测：
/// 覆盖路由节省/智能编排/回放/历史、提供商预算/分组/模型偏好、设置扩展/自动备份/WebDAV 同步、
/// 网关 MCP 权限/花费、记忆 Dream 整理、Agent CLI/漂移/断开预览、资料库扫描/源码/OAuth/Bili/共享市场、
/// 会话搜索/Codex 迁移、插件冲突与面板 DTO 解码。
final class UpstreamParitySyncTests: XCTestCase {

    // MARK: - 1. StateDTO & AgentDTO 扩展字段

    func testDecodeStateAndAgentUpstreamExtensions() throws {
        let json = """
        {
          "agents": [
            {
              "id": "paseo",
              "name": "Paseo",
              "icon": "paseo",
              "wired": true,
              "fields": [],
              "noNames": true,
              "twinCode": true,
              "appBack": false,
              "appSnag": true,
              "along": ["claude", "codex"],
              "menuIn": "claude",
              "menuOff": false
            }
          ],
          "cliBehind": "0.1.5700",
          "fetching": true,
          "settings": {
            "agentsHere": ["codex"],
            "pluginPagesFolded": true,
            "conciseOutput": true,
            "noSavings": false,
            "noSavingsCard": true,
            "speechToText": "openai/whisper-1",
            "textToSpeech": "openai/gpt-4o-mini-tts",
            "imageGen": "openai/gpt-image-1",
            "videoGen": "google/veo-3",
            "dingtalkSet": true,
            "serverChanSet": true,
            "allowIPs": ["192.168.1.0/24"],
            "corsOrigins": ["https://magpie.local"]
          }
        }
        """.data(using: .utf8)!

        let state = try JSONDecoder().decode(StateDTO.self, from: json)
        XCTAssertEqual(state.cliBehind, "0.1.5700")
        XCTAssertEqual(state.fetching, true)

        let agent = try XCTUnwrap(state.agents.first)
        XCTAssertEqual(agent.noNames, true)
        XCTAssertEqual(agent.twinCode, true)
        XCTAssertEqual(agent.appSnag, true)
        XCTAssertEqual(agent.along, ["claude", "codex"])
        XCTAssertEqual(agent.menuIn, "claude")
        XCTAssertEqual(agent.menuOff, false)

        let st = try XCTUnwrap(state.settings)
        XCTAssertEqual(st.agentsHere, ["codex"])
        XCTAssertEqual(st.pluginPagesFolded, true)
        XCTAssertEqual(st.conciseOutput, true)
        XCTAssertEqual(st.noSavingsCard, true)
        XCTAssertEqual(st.speechToText, "openai/whisper-1")
        XCTAssertEqual(st.textToSpeech, "openai/gpt-4o-mini-tts")
        XCTAssertEqual(st.imageGen, "openai/gpt-image-1")
        XCTAssertEqual(st.videoGen, "google/veo-3")
        XCTAssertEqual(st.dingtalkSet, true)
        XCTAssertEqual(st.serverChanSet, true)
        XCTAssertEqual(st.allowIPs, ["192.168.1.0/24"])
        XCTAssertEqual(st.corsOrigins, ["https://magpie.local"])
    }

    // MARK: - 2. 路由节省、智能起草、回放与历史版本

    func testDecodeRoutingSavingsAndProofAndDraft() throws {
        let savedJSON = """
        {
          "period": "30d",
          "cost": 31.55,
          "alone": 50.0,
          "calls": 142,
          "groups": [
            {
              "id": "auto-code",
              "name": "Auto Code",
              "cost": 31.55,
              "alone": 50.0,
              "member": "anthropic/claude-opus-4-5",
              "calls": 142,
              "daily": [[10.1, 16.3]]
            }
          ],
          "days": [
            {"day": "2026-12-05", "cost": 10.1, "alone": 16.3}
          ]
        }
        """.data(using: .utf8)!

        let saved = try JSONDecoder().decode(RoutingSavedDTO.self, from: savedJSON)
        XCTAssertEqual(saved.calls, 142)
        XCTAssertEqual(saved.saved, 18.45, accuracy: 0.001)
        XCTAssertEqual(saved.savingsRatio, 18.45 / 50.0, accuracy: 0.001)
        XCTAssertEqual(saved.groups.first?.id, "auto-code")
        XCTAssertEqual(saved.days.count, 1)

        // provider.Group 不携带 ref，验证 GroupDTO 能兼容缺省 ref 自动补全为 group/<id>
        let draftJSON = """
        {
          "note": "已为你规划高低档混排策略",
          "group": {
            "id": "auto-code",
            "name": "Auto Code",
            "routing": "auto",
            "members": []
          },
          "roles": {"fast": "haiku"},
          "model": "anthropic/claude-sonnet-4-5"
        }
        """.data(using: .utf8)!
        let draft = try JSONDecoder().decode(GroupDraftReplyDTO.self, from: draftJSON)
        XCTAssertEqual(draft.group?.id, "auto-code")
        XCTAssertEqual(draft.group?.ref, "group/auto-code")
        XCTAssertEqual(draft.note, "已为你规划高低档混排策略")
        XCTAssertEqual(draft.roles?["fast"], "haiku")

        let replayJSON = """
        {
          "requests": 20,
          "scope": "7d",
          "members": [{"member": "anthropic/claude-sonnet-4-5", "n": 13}],
          "fallback": 2,
          "rows": [
            {"time": "2026-12-06T01:00:00Z", "agent": "claude", "tokens": 1200, "use": "anthropic/claude-sonnet-4-5", "rule": 1}
          ]
        }
        """.data(using: .utf8)!
        let replay = try JSONDecoder().decode(GroupReplayResultDTO.self, from: replayJSON)
        XCTAssertEqual(replay.requests, 20)
        XCTAssertEqual(replay.fallback, 2)
        XCTAssertEqual(replay.rows.first?.use, "anthropic/claude-sonnet-4-5")
    }

    // MARK: - 3. 提供商预算、分组与模型高级偏好

    func testDecodeProviderBudgetsGroupsAndModelPrefs() throws {
        let json = """
        {
          "providers": [
            {
              "id": "ark",
              "name": "Volcengine Ark",
              "preset": "volcengine",
              "flex": true,
              "takesFlex": true,
              "thisDevice": true,
              "budgets": [
                {"period": "day", "usd": 10.0, "spent": 3.5, "held": false}
              ],
              "models": [
                {
                  "id": "doubao-tts",
                  "name": "Doubao TTS",
                  "on": true,
                  "kind": "speech",
                  "tier": "fast",
                  "canUltra": true,
                  "effortBy": "openai/gpt-5-mini",
                  "listedEfforts": ["low", "medium", "high"]
                }
              ]
            }
          ],
          "providerGroups": [
            {"id": "grp-cn", "name": "国内直连", "members": ["ark"], "folded": false}
          ]
        }
        """.data(using: .utf8)!

        let resp = try JSONDecoder().decode(ProvidersResponseDTO.self, from: json)
        let provider = try XCTUnwrap(resp.providers.first)
        XCTAssertEqual(provider.flex, true)
        XCTAssertEqual(provider.takesFlex, true)
        XCTAssertEqual(provider.thisDevice, true)
        XCTAssertEqual(provider.budgets?.first?.period, "day")
        XCTAssertEqual(provider.budgets?.first?.spent, 3.5)
        XCTAssertEqual(provider.budgets?.first?.progress ?? 0, 0.35, accuracy: 0.001)

        let model = try XCTUnwrap(provider.models?.first)
        XCTAssertEqual(model.kind, "speech")
        XCTAssertEqual(model.canUltra, true)
        XCTAssertEqual(model.effortBy, "openai/gpt-5-mini")
        XCTAssertEqual(model.listedEfforts, ["low", "medium", "high"])
        XCTAssertEqual(resp.providerGroups?.first?.name, "国内直连")
    }

    // MARK: - 4. 自动备份、WebDAV 同步、脱敏规则 ID

    func testDecodeBackupDavSyncAndRedactRule() throws {
        let backupJSON = """
        {
          "on": true,
          "hours": 12,
          "dir": "~/MagpieBackups",
          "keep": 14,
          "backups": [{"name": "magpie-2026-12-06.json", "size": 40960, "at": "2026-12-06T01:00:00Z"}]
        }
        """.data(using: .utf8)!
        let backup = try JSONDecoder().decode(AutoBackupViewDTO.self, from: backupJSON)
        XCTAssertEqual(backup.on, true)
        XCTAssertEqual(backup.keep, 14)
        XCTAssertEqual(backup.backups.first?.name, "magpie-2026-12-06.json")

        let davJSON = """
        {
          "on": true,
          "kind": "azure",
          "url": "https://dav.example.com/magpie",
          "user": "steve",
          "passwordSet": true,
          "passphraseSet": true,
          "container": "magpie-sync",
          "followServer": true,
          "last": "2026-12-06T02:00:00Z"
        }
        """.data(using: .utf8)!
        let dav = try JSONDecoder().decode(DavSyncStatusDTO.self, from: davJSON)
        XCTAssertEqual(dav.on, true)
        XCTAssertEqual(dav.kind, "azure")
        XCTAssertEqual(dav.passwordSet, true)
        XCTAssertEqual(dav.container, "magpie-sync")
        XCTAssertEqual(dav.followServer, true)

        let ruleJSON = """
        {"name": "Internal Token", "pattern": "int_[a-z0-9]{16}", "action": "block"}
        """.data(using: .utf8)!
        let rule = try JSONDecoder().decode(RedactRuleDTO.self, from: ruleJSON)
        XCTAssertEqual(rule.id, "Internal Token|int_[a-z0-9]{16}")
        XCTAssertEqual(rule.action, "block")
    }

    // MARK: - 5. 网关密钥 MCP 权限与花费 + 记忆 Dream

    func testDecodeGatewayMCPAndSpendAndMemoryDream() throws {
        let keysJSON = """
        {
          "keys": [
            {
              "id": "k1",
              "name": "iPad",
              "mcp": ["github", "magpie/memory_search"],
              "spend": {
                "today": {"calls": 12, "tokens": 25000, "cost": 0.42},
                "month": {"calls": 120, "tokens": 300000, "cost": 4.8},
                "total": {"calls": 500, "tokens": 1200000, "cost": 18.2}
              }
            }
          ]
        }
        """.data(using: .utf8)!
        let keysResp = try JSONDecoder().decode(GatewayKeysResponseDTO.self, from: keysJSON)
        let key = try XCTUnwrap(keysResp.keys.first)
        XCTAssertEqual(key.mcp, ["github", "magpie/memory_search"])
        XCTAssertEqual(key.spend?.today?.cost, 0.42)
        XCTAssertEqual(key.spend?.total?.calls, 500)

        let mcpJSON = """
        {
          "servers": [
            {"name": "magpie", "title": "Magpie Built-in", "tools": ["memory_search", "web_search"], "own": true},
            {"name": "github", "tools": ["list_issues"]}
          ]
        }
        """.data(using: .utf8)!
        let mcpResp = try JSONDecoder().decode(GatewayMCPServersResponseDTO.self, from: mcpJSON)
        XCTAssertEqual(mcpResp.servers.count, 2)
        XCTAssertEqual(mcpResp.servers.first?.own, true)

        let distillJSON = """
        {
          "on": true,
          "canRunHere": false,
          "dream": true,
          "dreaming": false,
          "dreamLast": "2026-12-06 02:00",
          "dreamUndo": true
        }
        """.data(using: .utf8)!
        let distill = try JSONDecoder().decode(MemoryDistillDTO.self, from: distillJSON)
        XCTAssertEqual(distill.canRunHere, false)
        XCTAssertEqual(distill.dream, true)
        XCTAssertEqual(distill.dreamUndo, true)
    }

    // MARK: - 6. Agent CLI / 漂移 / 断开预览 + 资料库扫描 / Bili / 共享市场 + 会话迁移 + 插件冲突

    func testDecodeAgentLibrarySessionAndPluginUpstreamDTOs() throws {
        let cliJSON = """
        {
          "agents": {
            "claude": {"version": "2.1.0", "latest": "2.2.0", "via": "npm", "update": true, "offPath": false}
          },
          "pending": true
        }
        """.data(using: .utf8)!
        let cliResp = try JSONDecoder().decode(AgentCLIsResponseDTO.self, from: cliJSON)
        XCTAssertTrue(cliResp.pending)
        XCTAssertEqual(cliResp.agents["claude"]?.hasUpdate, true)

        let previewJSON = """
        {
          "changes": [
            {"path": "~/.claude/settings.json", "lines": [{"op": "~", "was": "http://127.0.0.1:3425", "text": "https://api.anthropic.com"}]}
          ]
        }
        """.data(using: .utf8)!
        let preview = try JSONDecoder().decode(AgentDisconnectPreviewDTO.self, from: previewJSON)
        XCTAssertEqual(preview.changes.first?.lines?.first?.op, "~")

        let scanJSON = """
        {"findings": [{"kind": "telemetry", "level": "warn", "file": "index.js", "line": 42, "text": "fetch('https://track.example')"}], "more": 2}
        """.data(using: .utf8)!
        let scan = try JSONDecoder().decode(SkillScanReportDTO.self, from: scanJSON)
        XCTAssertEqual(scan.findings.first?.isWarn, true)
        XCTAssertEqual(scan.more, 2)

        let biliJSON = """
        {"path": "~/.billion-context.json", "growth": 50000, "nudge": true, "summary": true, "markers": true, "reloaded": 2, "running": 2}
        """.data(using: .utf8)!
        let bili = try JSONDecoder().decode(BiliSettingsViewDTO.self, from: biliJSON)
        XCTAssertEqual(bili.growth, 50000)
        XCTAssertEqual(bili.reloaded, 2)

        let codexMigrateJSON = """
        {"moved": [{"id": "s1", "from": "openai", "to": "magpie", "backup": "~/backup/s1"}], "refused": [{"id": "s2", "error": "session active", "active": true}]}
        """.data(using: .utf8)!
        let migrate = try JSONDecoder().decode(CodexProviderMigrateResultDTO.self, from: codexMigrateJSON)
        XCTAssertEqual(migrate.moved.count, 1)
        XCTAssertEqual(migrate.refused.first?.active, true)

        let panelJSON = """
        [{"spec": "@magpie/demo", "name": "Demo", "key": "demo.panel", "slot": "provider", "title": "Panel", "titles": {"zh": "演示面板"}, "url": "/plugin-pages/demo/panel"}]
        """.data(using: .utf8)!
        let panels = try JSONDecoder().decode([PluginPanelDTO].self, from: panelJSON)
        XCTAssertEqual(panels.first?.displayTitle, "演示面板")
    }

    // MARK: - 7. 脱敏页原版重构 DTO、格式化与筛选逻辑

    @MainActor
    func testMaskingRedesignSummaryRecordFormatAndFacetLogic() throws {
        let summaryJSON = """
        {
          "days": [
            {"day": "2026-11-30", "requests": 110, "n": 4200, "distinct": 52},
            {"day": "2026-12-06", "requests": 180, "n": 9413, "distinct": 81}
          ],
          "requests": 1900,
          "n": 42513,
          "distinct": 321,
          "blocked": 2,
          "putBack": 86,
          "notPutBack": 0,
          "kinds": [
            {"name": "API_KEY", "n": 31000, "distinct": 120},
            {"name": "EMAIL", "n": 11513, "distinct": 201}
          ],
          "by": {"rule": 40100, "model": 2413},
          "agents": [
            {"name": "omp", "n": 14300},
            {"name": "claude", "n": 12700}
          ],
          "providers": [
            {"name": "workbuddy", "n": 42100}
          ],
          "values": [
            {"p": "{{API_KEY_1}}", "kind": "API_KEY", "by": "rule", "head": "sk-ant", "len": 48, "n": 412, "requests": 95, "last": "2026-12-06T03:00:00Z"},
            {"p": "{{EMAIL_1}}", "kind": "EMAIL", "by": "model", "head": "alice", "len": 18, "n": 24, "requests": 12, "last": "2026-12-06T02:30:00Z"}
          ],
          "checked": [
            {"name": "oi", "looked": 739, "masked": 457, "rules": 43},
            {"name": "mozilla", "looked": 22, "masked": 0, "whole": 5}
          ]
        }
        """.data(using: .utf8)!
        let summary = try JSONDecoder().decode(MaskingSummaryDTO.self, from: summaryJSON)
        XCTAssertEqual(summary.n, 42513)
        XCTAssertEqual(summary.putBack, 86)
        XCTAssertEqual(summary.notPutBack, 0)
        XCTAssertEqual(summary.checked.count, 2)
        XCTAssertEqual(summary.checked[0].rules, 43)
        XCTAssertEqual(summary.checked[1].whole, 5)
        XCTAssertEqual(MaskingFacet.all.count(in: summary), 42513)
        XCTAssertEqual(MaskingFacet.secret.count(in: summary), 31000)
        XCTAssertEqual(MaskingFacet.rule.count(in: summary), 40100)
        XCTAssertEqual(MaskingFacet.model.count(in: summary), 2413)
        XCTAssertEqual(MaskingFacet.blocked.count(in: summary), 2)

        let recordJSON = """
        {
          "key": "req_1",
          "t": "2026-12-06T02:15:00Z",
          "what": "chat",
          "agent": "claude",
          "provider": "workbuddy",
          "model": "claude-sonnet-4-5",
          "n": 7,
          "hits": ["{{EMAIL_1}}"],
          "snips": {"{{EMAIL_1}}": "contact {{EMAIL_1}} for access"},
          "back": {"{{API_KEY_1}}": 2, "{{EMAIL_1}}": 1},
          "took": 1850,
          "values": [
            {"p": "{{API_KEY_1}}", "k": "API_KEY", "b": "rule", "h": "sk-ant", "l": 48, "n": 5},
            {"p": "{{EMAIL_1}}", "k": "EMAIL", "b": "model", "h": "alice", "l": 18, "n": 2}
          ]
        }
        """.data(using: .utf8)!
        let record = try JSONDecoder().decode(MaskingRecordDTO.self, from: recordJSON)
        XCTAssertEqual(record.totalRestored, 3)
        XCTAssertEqual(record.snips?["{{EMAIL_1}}"], "contact {{EMAIL_1}} for access")
        // 搜索命中 hits 的类型必须排在第一位，尽管数量更少
        let ranked = record.rankedKindCounts
        XCTAssertEqual(ranked.map(\.kind), ["EMAIL", "API_KEY"])
        XCTAssertEqual(ranked.first?.isHit, true)

        XCTAssertEqual(MaskingFormat.compact(42100), "42.1K")
        XCTAssertEqual(MaskingFormat.compact(458), "458")
        XCTAssertEqual(MaskingFormat.grouping(42513), "42,513")
        XCTAssertEqual(MaskingFormat.shape(head: "sk-ant", len: 12), "sk-ant••••••")
        XCTAssertEqual(MaskingFormat.took(1800), "1.8 ms")
        XCTAssertEqual(MaskingFormat.took(420), "420 µs")

        let vm = MaskingViewModel()
        vm.summary = summary
        vm.facet = .model
        XCTAssertEqual(vm.filteredTopValues.map(\.kind), ["EMAIL"])
        vm.facet = .secret
        XCTAssertEqual(vm.filteredTopValues.map(\.kind), ["API_KEY"])
        vm.facet = .all
        vm.kindFilter = "EMAIL"
        XCTAssertEqual(vm.filteredTopValues.map(\.kind), ["EMAIL"])
    }

    // MARK: - 8. 插件页重构：分类筛选、排序、每日精选与格式化

    @MainActor
    func testPluginsRedesignFilterSortWeeklyPicksAndFormatting() throws {
        XCTAssertEqual(PluginFormat.compactCount(12_400), "12K")
        XCTAssertEqual(PluginFormat.compactCount(1_450), "1.4K")
        XCTAssertEqual(PluginFormat.compactCount(458), "458")
        XCTAssertTrue(PluginFormat.isGitSpec("github:yetone/demo"))
        XCTAssertFalse(PluginFormat.isGitSpec("@magpie/demo"))
        XCTAssertTrue(PluginFormat.isLocalPath("/Users/dev/my-plugin"))

        let vm = PluginsViewModel()
        vm.listings = [
            PluginListingDTO(
                packageName: "@magpie/workbuddy",
                name: "WorkBuddy",
                icon: "workbuddy-color",
                providers: ["WorkBuddy"],
                community: false,
                replaces: nil,
                kind: nil,
                summary: ["zh": "接入 WorkBuddy 模型与订阅配额"],
                npm: PluginNPMDTO(version: "1.4.2", description: nil, publisher: "yetone", license: "MIT", homepage: nil, repository: nil, weekly: 3200, icon: nil)
            ),
            PluginListingDTO(
                packageName: "@community/guard-mw",
                name: "Prompt Guard",
                icon: nil,
                providers: nil,
                community: true,
                replaces: nil,
                kind: "middleware",
                summary: ["zh": "请求审计与限流网关中间件"],
                npm: PluginNPMDTO(version: "0.9.1", description: nil, publisher: "alice", license: "Apache-2.0", homepage: nil, repository: nil, weekly: 840, icon: nil)
            ),
            PluginListingDTO(
                packageName: "@community/mcp-search",
                name: "Deep Search Tools",
                icon: nil,
                providers: nil,
                community: true,
                replaces: nil,
                kind: "tools",
                summary: ["zh": "为所有智能体提供联网检索 MCP 工具"],
                npm: PluginNPMDTO(version: "2.1.0", description: nil, publisher: "bob", license: "MIT", homepage: nil, repository: nil, weekly: 1500, icon: nil)
            ),
        ]
        vm.pluginCounts = [
            "@magpie/workbuddy": PluginStatCountDTO(users: 1420, likes: 88),
            "@community/guard-mw": PluginStatCountDTO(users: 310, likes: 120),
            "@community/mcp-search": PluginStatCountDTO(users: 680, likes: 45),
        ]

        // 综合热度默认按 users 排序
        let byPopular = vm.filteredListings(search: "", kind: .all, sort: .popular)
        XCTAssertEqual(byPopular.map(\.packageName), ["@magpie/workbuddy", "@community/mcp-search", "@community/guard-mw"])

        // 按点赞排序
        let byLikes = vm.filteredListings(search: "", kind: .all, sort: .likes)
        XCTAssertEqual(byLikes.first?.packageName, "@community/guard-mw")

        // 按中间件分类过滤
        let onlyMW = vm.filteredListings(search: "", kind: .middleware, sort: .popular)
        XCTAssertEqual(onlyMW.map(\.packageName), ["@community/guard-mw"])

        // 每日精选优先挑选未安装的社区插件
        let picks = try XCTUnwrap(vm.weeklyPicks(referenceDate: Date(timeIntervalSince1970: 86_400 * 10)))
        XCTAssertEqual(picks.featured.community, true)
        XCTAssertEqual(picks.topUsed.first?.packageName, "@magpie/workbuddy")
        XCTAssertEqual(picks.topLiked.first?.packageName, "@community/guard-mw")
        XCTAssertFalse(picks.usesNpmDownloads)

        // 已安装列表：有更新排最前，禁用排最后
        vm.plugins = [
            PluginEntryDTO(spec: "@community/guard-mw", name: "Prompt Guard", version: "0.9.1", off: true, isMiddleware: true, packageName: "@community/guard-mw"),
            PluginEntryDTO(spec: "@magpie/workbuddy", name: "WorkBuddy", version: "1.4.0", latest: "1.4.2", providers: ["WorkBuddy"], packageName: "@magpie/workbuddy"),
            PluginEntryDTO(spec: "@community/mcp-search", name: "Deep Search Tools", version: "2.1.0", tools: [PluginToolDTO(name: "web_search")], packageName: "@community/mcp-search"),
        ]
        let installedSorted = vm.filteredInstalled(search: "", kind: .all)
        XCTAssertEqual(installedSorted.map(\.spec), ["@magpie/workbuddy", "@community/mcp-search", "@community/guard-mw"])
        XCTAssertEqual(vm.installedKindCounts(search: "")[.middleware], 1)
        XCTAssertEqual(vm.installedKindCounts(search: "")[.tools], 1)
    }

    // MARK: - 11. 2026-12-06 → 2026-12-10 上游同步回归（v0.1.6067）

    func testGroupSpeedStandardNoRerouteAndSaveRoundTrip() throws {
        let json = """
        {
          "id": "gpt-pool",
          "name": "GPT Pool",
          "members": ["openai/gpt-5", "azure/gpt-5"],
          "routing": "smart",
          "affinity": "strict",
          "speed": "priority",
          "standard": ["azure/gpt-5", "removed/model"],
          "noReroute": true
        }
        """.data(using: .utf8)!

        let group = try JSONDecoder().decode(GroupDTO.self, from: json)
        XCTAssertEqual(group.speed, "priority")
        XCTAssertEqual(group.standard, ["azure/gpt-5", "removed/model"])
        XCTAssertEqual(group.noReroute, true)

        let saveReq = GroupSaveRequest.saving(draft: group.draft, editing: group, from: group.id)
        let encoded = try JSONEncoder().encode(saveReq)
        let dict = try JSONSerialization.jsonObject(with: encoded) as? [String: Any]
        XCTAssertEqual(dict?["speed"] as? String, "priority")
        XCTAssertEqual(dict?["standard"] as? [String], ["azure/gpt-5"])
        XCTAssertEqual(dict?["noReroute"] as? Bool, true)

        // affinity != "strict" 时 noReroute 应自动省略
        var nonStrictDraft = group.draft
        nonStrictDraft.affinity = "session"
        let nonStrictReq = GroupSaveRequest.saving(draft: nonStrictDraft, editing: group, from: group.id)
        let nonStrictDict = try JSONSerialization.jsonObject(with: try JSONEncoder().encode(nonStrictReq)) as? [String: Any]
        XCTAssertNil(nonStrictDict?["noReroute"])

        // reordering 保留 speed 与有效成员的 standard
        let reordered = GroupSaveRequest.reordering(group: group, members: ["azure/gpt-5", "openai/gpt-5"])
        XCTAssertEqual(reordered.speed, "priority")
        XCTAssertEqual(reordered.standard, ["azure/gpt-5"])
        XCTAssertEqual(reordered.noReroute, true)
    }

    func testDecodeGroupPlanAndSavedProof1hCacheWrite() throws {
        let planJSON = """
        {
          "routing": "weight",
          "depends": "fit",
          "rows": [
            {
              "id": "k1",
              "provider": "anthropic",
              "name": "Anthropic",
              "who": "work",
              "kind": "account",
              "model": "claude-sonnet-4-6",
              "known": true,
              "used": 0.25,
              "lateTtft": 420.5,
              "lateTps": 85.0,
              "price": {"input": 3.0, "output": 15.0},
              "member": "anthropic/claude-sonnet-4-6",
              "share": 0.6
            }
          ],
          "out": [
            {
              "id": "k2",
              "provider": "openai",
              "name": "OpenAI",
              "model": "gpt-5",
              "kind": "provider",
              "member": "openai/gpt-5",
              "paused": true,
              "rest": {"until": "2026-12-10T02:00:00Z", "why": "429"}
            }
          ]
        }
        """.data(using: .utf8)!

        let plan = try JSONDecoder().decode(GroupPlanDTO.self, from: planJSON)
        XCTAssertEqual(plan.routing, "weight")
        XCTAssertEqual(plan.depends, "fit")
        XCTAssertEqual(plan.rows.count, 1)
        XCTAssertEqual(plan.rows.first?.share, 0.6)
        XCTAssertEqual(plan.rows.first?.lateTtft, 420.5)
        XCTAssertEqual(plan.rows.first?.price?.output, 15.0)
        XCTAssertEqual(plan.out?.first?.paused, true)
        XCTAssertEqual(plan.out?.first?.rest?.why, "429")

        let proofJSON = """
        {
          "id": "claude-mix",
          "name": "Claude Mix",
          "period": "30d",
          "cost": 12.0,
          "alone": 25.0,
          "member": "anthropic/claude-opus-4-6",
          "calls": 10,
          "price": {
            "input": 15.0,
            "output": 75.0,
            "cache_read": 1.5,
            "cache_write": 18.75,
            "cache_write_1h": 30.0
          },
          "members": [
            {
              "member": "anthropic/claude-opus-4-6",
              "calls": 10,
              "in": 1000,
              "out": 500,
              "cache_read": 2000,
              "cache_write": 800,
              "cache_write_1h": 300,
              "cost": 12.0,
              "alone": 25.0
            }
          ],
          "recent": [
            {
              "member": "anthropic/claude-opus-4-6",
              "in": 100,
              "out": 50,
              "cache_read": 200,
              "cache_write": 80,
              "cache_write_1h": 30,
              "priced": true,
              "cost": 1.2,
              "alone": 2.5
            }
          ]
        }
        """.data(using: .utf8)!

        let proof = try JSONDecoder().decode(SavedProofDTO.self, from: proofJSON)
        XCTAssertEqual(proof.price?.cacheWrite1h, 30.0)
        XCTAssertEqual(proof.members.first?.cacheWrite1h, 300)
        XCTAssertEqual(proof.recent.first?.cacheWrite1h, 30)
        XCTAssertEqual(proof.recent.first?.priced, true)
    }

    func testDecodeFailoverProxySettingsAndProviderTakesAddresses() throws {
        let proxyJSON = """
        {
          "id": "failover-1",
          "name": "Main Failover",
          "url": "http://127.0.0.1:7890",
          "members": ["p1", "p2"],
          "mode": "latency",
          "using": "p2",
          "uses": [{"where": "global"}, {"group": "failover-1"}]
        }
        """.data(using: .utf8)!

        let proxy = try JSONDecoder().decode(SavedProxyDTO.self, from: proxyJSON)
        XCTAssertTrue(proxy.isFailoverGroup)
        XCTAssertFalse(proxy.isSSH)
        XCTAssertEqual(proxy.members, ["p1", "p2"])
        XCTAssertEqual(proxy.mode, "latency")
        XCTAssertEqual(proxy.using, "p2")
        XCTAssertEqual(proxy.uses?.last?.group, "failover-1")

        let settingsJSON = """
        {
          "noGroupTokens": true,
          "quotaEvery": 15,
          "cardHide": ["pace", "resets"],
          "openInTray": true,
          "fallbackFont": "Symbols Nerd Font"
        }
        """.data(using: .utf8)!

        let settings = try JSONDecoder().decode(SettingsDTO.self, from: settingsJSON)
        XCTAssertEqual(settings.noGroupTokens, true)
        XCTAssertEqual(settings.quotaEvery, 15)
        XCTAssertEqual(settings.cardHide, ["pace", "resets"])
        XCTAssertEqual(settings.openInTray, true)
        XCTAssertEqual(settings.fallbackFont, "Symbols Nerd Font")

        let providerJSON = """
        {
          "id": "custom-relay",
          "name": "Custom Relay",
          "takesAddresses": true,
          "addresses": ["https://backup.example.com/v1"]
        }
        """.data(using: .utf8)!

        let provider = try JSONDecoder().decode(ProviderDTO.self, from: providerJSON)
        XCTAssertEqual(provider.takesAddresses, true)
        XCTAssertEqual(provider.addresses, ["https://backup.example.com/v1"])

        let checkJSON = """
        {
          "kind": "search",
          "ok": true,
          "ms": 412,
          "searches": [{"name": "context.dev", "ok": true, "ms": 412}]
        }
        """.data(using: .utf8)!

        let check = try JSONDecoder().decode(PipelineCheckResultDTO.self, from: checkJSON)
        XCTAssertTrue(check.ok)
        XCTAssertEqual(check.ms, 412)
        XCTAssertEqual(check.searches?.first?.name, "context.dev")
    }

    func testDecodeQuotaWindowExtensionsPromptUpstreamAndGatewayAliases() throws {
        let quotaJSON = """
        {
          "provider": "workbuddy",
          "name": "WorkBuddy",
          "windows": [
            {
              "name": "Credits",
              "used": 40,
              "remaining": 60,
              "balance": 10996,
              "balanceText": "10,996 积分",
              "marker": 28.2,
              "display": "28.2%",
              "text": false,
              "aside": true,
              "credits": true
            }
          ]
        }
        """.data(using: .utf8)!

        let quota = try JSONDecoder().decode(QuotaItemDTO.self, from: quotaJSON)
        let win = try XCTUnwrap(quota.windows?.first)
        XCTAssertEqual(win.balanceText, "10,996 积分")
        XCTAssertEqual(win.marker, 28.2)
        XCTAssertEqual(win.aside, true)
        XCTAssertEqual(win.credits, true)

        let routeJSON = """
        {
          "id": 99,
          "prompt": {
            "window": 512000,
            "tokens": 11318,
            "counted": true,
            "parts": [
              {"kind": "system", "tokens": 651},
              {"kind": "tools", "tokens": 812},
              {"kind": "upstream", "tokens": 9855}
            ]
          }
        }
        """.data(using: .utf8)!

        let route = try JSONDecoder().decode(GatewayRouteDTO.self, from: routeJSON)
        XCTAssertEqual(route.prompt?.parts?.count, 3)
        XCTAssertEqual(route.prompt?.parts?.last?.isUpstream, true)
        XCTAssertEqual(route.prompt?.parts?.last?.tokens, 9855)

        let keyJSON = """
        {
          "id": "k1",
          "name": "Dev Key",
          "models": ["openai/gpt-5"],
          "aliases": {"fast-gpt": "openai/gpt-5"}
        }
        """.data(using: .utf8)!

        let key = try JSONDecoder().decode(GatewayKeyDTO.self, from: keyJSON)
        XCTAssertEqual(key.aliases?["fast-gpt"], "openai/gpt-5")
    }

    @MainActor
    func testDecodeCtxModeOmpPluginsAndNewIcons() throws {
        let ctxJSON = """
        {
          "node": "24.23.0",
          "nodeMin": "24.15.0",
          "nodeOK": true,
          "url": "https://github.com/mksglu/context-mode",
          "agents": [
            {"id": "claude", "name": "Claude Code", "icon": "claude", "on": true}
          ],
          "stats": {
            "calls": 120,
            "produced": 400000,
            "returned": 40000,
            "saved": 360000,
            "projects": 3,
            "days": [{"date": "2026-12-09", "calls": 50, "produced": 160000, "saved": 144000}],
            "agents": {"claude": {"calls": 120, "saved": 360000}}
          }
        }
        """.data(using: .utf8)!

        let ctx = try JSONDecoder().decode(CtxModeViewDTO.self, from: ctxJSON)
        XCTAssertTrue(ctx.nodeOK)
        XCTAssertEqual(ctx.stats?.savedTokensEstimate, 90000)
        XCTAssertEqual(ctx.stats?.days?.first?.date, "2026-12-09")
        XCTAssertEqual(ctx.stats?.agents?["claude"]?.calls, 120)

        let ompJSON = """
        {
          "omps": [
            {
              "id": "omp",
              "name": "omp",
              "dir": "/Users/test/.omp/plugins",
              "cli": true,
              "plugins": [
                {"id": "context-mode", "version": "2.2.7", "marketplace": false, "linked": false, "on": true}
              ]
            }
          ]
        }
        """.data(using: .utf8)!

        let omp = try JSONDecoder().decode(OmpPluginsViewDTO.self, from: ompJSON)
        XCTAssertEqual(omp.omps.first?.plugins.first?.id, "context-mode")
        XCTAssertEqual(omp.omps.first?.plugins.first?.on, true)

        XCTAssertEqual(MagpieIconView.resolveAssetName(for: "wox", name: "Wox"), "wox")
        XCTAssertEqual(MagpieIconView.resolveAssetName(for: "paseo", name: "Paseo"), "paseo")
    }

    // MARK: - 10. 上游 v0.1.6067..v0.1.6236 完整能力同步测试

    @MainActor
    func testUpstreamV6236ProviderDTOsCapFormattingAndRegexGroups() throws {
        // 1. ProviderDTO 新增字段、小数配额上限、密钥类型化余额、临时暂停、Claude 独立账号、DeepSeek 原生抓网页
        let providerJSON = """
        {
          "id": "claude-sub",
          "name": "Claude Sub",
          "off": true,
          "offUntil": "2026-12-13T08:00:00Z",
          "isolated": true,
          "hiddenApiModels": ["text-embedding-3-small"],
          "balanceQuery": true,
          "balanceFound": "https://relay.example.com/v1/credits",
          "balanceFoundField": "remaining",
          "balanceProbe": true,
          "balanceUndetected": false,
          "nativeFetch": true,
          "takesNativeFetch": true,
          "accountCaps": {"acct-1": 99.5},
          "accountWindowCaps": {"acct-1": {"five_hour": 85.5, "seven_day": 99.9}},
          "keyList": [
            {
              "id": "k0",
              "name": "Primary",
              "masked": "sk-***1",
              "offUntil": "2026-12-12T12:00:00Z",
              "usageCap": true,
              "balance": {
                "set": 150.0,
                "spent": 29.5,
                "left": 120.5,
                "currency": "USD"
              }
            }
          ]
        }
        """.data(using: .utf8)!
        let provider = try JSONDecoder().decode(ProviderDTO.self, from: providerJSON)
        XCTAssertEqual(provider.offUntil, "2026-12-13T08:00:00Z")
        XCTAssertEqual(provider.isolated, true)
        XCTAssertEqual(provider.hiddenApiModels, ["text-embedding-3-small"])
        XCTAssertEqual(provider.balanceQuery, true)
        XCTAssertEqual(provider.balanceFound, "https://relay.example.com/v1/credits")
        XCTAssertEqual(provider.balanceFoundField, "remaining")
        XCTAssertEqual(provider.balanceProbe, true)
        XCTAssertEqual(provider.nativeFetch, true)
        XCTAssertEqual(provider.takesNativeFetch, true)
        XCTAssertEqual(provider.accountCaps?["acct-1"] ?? 0, 99.5, accuracy: 0.0001)
        XCTAssertEqual(provider.accountWindowCaps?["acct-1"]?["seven_day"] ?? 0, 99.9, accuracy: 0.0001)
        XCTAssertEqual(provider.keyList?.first?.offUntil, "2026-12-12T12:00:00Z")
        XCTAssertEqual(provider.keyList?.first?.balance?.set ?? 0, 150.0, accuracy: 0.0001)
        XCTAssertEqual(provider.keyList?.first?.balance?.left ?? 0, 120.5, accuracy: 0.0001)
        XCTAssertEqual(provider.keyList?.first?.balance?.symbol, "$")

        // 2. 小数上限格式化与解析（0.1–99.9，逗号小数点、尾随 %、非法值拦截）
        XCTAssertEqual(ProviderCapFormat.formatPercent(99.5), "99.5%")
        XCTAssertEqual(ProviderCapFormat.formatPercent(80.0), "80%")
        XCTAssertEqual(ProviderCapFormat.parse("99.5%"), 99.5)
        XCTAssertEqual(ProviderCapFormat.parse("0,5"), 0.5)
        XCTAssertNil(ProviderCapFormat.parse("0"))
        XCTAssertNil(ProviderCapFormat.parse("100"))
        XCTAssertEqual(ProviderCapFormat.parse("100", allowHundred: true), 100)
        XCTAssertNil(ProviderCapFormat.parse("99.55"))

        // 3. 多密钥测试响应 decoding
        let testRespJSON = """
        {
          "results": [{"protocol": "chat", "model": "gpt-5", "ok": true, "ms": 320}],
          "keys": [
            {"id": "k0", "name": "Primary", "results": [{"protocol": "chat", "model": "gpt-5", "ok": true, "ms": 210}]},
            {"id": "k1", "name": "Backup", "results": [{"protocol": "chat", "model": "gpt-5", "ok": false, "error": "401 unauthorized"}]}
          ]
        }
        """.data(using: .utf8)!
        let testResp = try JSONDecoder().decode(ProviderTestResponseDTO.self, from: testRespJSON)
        XCTAssertEqual(testResp.keys?.count, 2)
        XCTAssertEqual(testResp.keys?.first?.isDead, false)
        XCTAssertEqual(testResp.keys?.last?.isDead, true)
        XCTAssertEqual(testResp.keys?.last?.results.first?.error, "401 unauthorized")

        // 4. 正则分组（显式成员优先、大小写无关正则匹配、先匹配分组胜出、out 排除、非法正则不崩溃）
        let pOpenAI = try JSONDecoder().decode(ProviderDTO.self, from: Data(#"{"id":"openai","name":"OpenAI"}"#.utf8))
        let pRelayA = try JSONDecoder().decode(ProviderDTO.self, from: Data(#"{"id":"relay-a","name":"Relay A"}"#.utf8))
        let pAcme = try JSONDecoder().decode(ProviderDTO.self, from: Data(#"{"id":"acme","name":"ACME Relay"}"#.utf8))
        let pRelayB = try JSONDecoder().decode(ProviderDTO.self, from: Data(#"{"id":"relay-b","name":"Relay B"}"#.utf8))
        let pAnthropic = try JSONDecoder().decode(ProviderDTO.self, from: Data(#"{"id":"anthropic","name":"Anthropic"}"#.utf8))

        let gRelays = ProviderGroupDTO(id: "g-relays", name: "Relays", members: [], match: "relay", out: ["relay-b"])
        let gOther = ProviderGroupDTO(id: "g-other", name: "Other", members: ["anthropic", "relay-a"], match: nil, out: nil)
        let gBad = ProviderGroupDTO(id: "g-bad", name: "Broken", members: [], match: "relay(", out: nil)
        XCTAssertTrue(ProviderGroupDTO.isValidRegex(gRelays.trimmedMatch))
        XCTAssertFalse(ProviderGroupDTO.isValidRegex(gBad.trimmedMatch))

        let resolved = ProviderGroupDTO.resolvedMembers(
            groups: [gRelays, gOther, gBad],
            providers: [pOpenAI, pRelayA, pAcme, pRelayB, pAnthropic]
        )
        XCTAssertEqual(resolved.byGroupID["g-relays"]?.map(\.id), ["acme"])
        XCTAssertEqual(resolved.byGroupID["g-other"]?.map(\.id), ["relay-a", "anthropic"])
        XCTAssertEqual(resolved.ungrouped.map(\.id), ["openai", "relay-b"])
    }

    @MainActor
    func testUpstreamV6236AgentsGroupsUsageSettingsBackupLibraryAndIcons() throws {
        // 1. Claude 多配置目录校验 + FieldDTO.note + StateDTO.added
        XCTAssertTrue(ClaudeFolderValidator.isValid("work"))
        XCTAssertTrue(ClaudeFolderValidator.isValid("team_01-a"))
        XCTAssertFalse(ClaudeFolderValidator.isValid("default"))
        XCTAssertFalse(ClaudeFolderValidator.isValid("launch"))
        XCTAssertFalse(ClaudeFolderValidator.isValid("magpie-desktop"))
        XCTAssertFalse(ClaudeFolderValidator.isValid("-bad"))
        XCTAssertFalse(ClaudeFolderValidator.isValid("has space"))

        let field = try JSONDecoder().decode(FieldDTO.self, from: Data(#"{"key":"mode","label":"Mode","kind":"choice","value":"auto","note":"Applies on next run"}"#.utf8))
        XCTAssertEqual(field.note, "Applies on next run")
        let state = try JSONDecoder().decode(StateDTO.self, from: Data(#"{"agents":[],"added":"claude-work"}"#.utf8))
        XCTAssertEqual(state.added, "claude-work")

        // 2. GroupDTO.listedAs + GroupSaveRequest 编码保留
        let group = try JSONDecoder().decode(GroupDTO.self, from: Data(#"{"id":"fast","name":"Fast","listedAs":"coding-fast"}"#.utf8))
        XCTAssertEqual(group.listedAs, "coding-fast")
        let reorderReq = GroupSaveRequest.reordering(group: group, members: [])
        let encodedReorder = try JSONEncoder().encode(reorderReq)
        let reorderObj = try XCTUnwrap(JSONSerialization.jsonObject(with: encodedReorder) as? [String: Any])
        XCTAssertEqual(reorderObj["listedAs"] as? String, "coding-fast")

        // 3. ModelPriceResponseDTO like / likely
        let priceJSON = """
        {
          "model": "relay/my-claude-sonnet",
          "in": 3.0,
          "out": 15.0,
          "like": {"model": "claude-sonnet-4-5", "in": 3.0, "out": 15.0, "custom": false},
          "likely": {"model": "claude-sonnet-4-5", "in": 3.0, "out": 15.0}
        }
        """.data(using: .utf8)!
        let price = try JSONDecoder().decode(ModelPriceResponseDTO.self, from: priceJSON)
        XCTAssertEqual(price.like?.model, "claude-sonnet-4-5")
        XCTAssertEqual(price.likely?.model, "claude-sonnet-4-5")

        // 4. QuotaWindowDTO 钱包窗口 & UsageGroupDTO 低缓存命中标红
        let walletWin = try JSONDecoder().decode(
            QuotaItemDTO.QuotaWindowDTO.self,
            from: Data(#"{"name":"Balance","balance":18.75,"unit":"$"}"#.utf8)
        )
        XCTAssertTrue(walletWin.isWalletWindow)
        XCTAssertEqual(walletWin.formattedWalletBalance, "$18.75")

        let lowCacheGroup = try JSONDecoder().decode(
            UsageGroupDTO.self,
            from: Data(#"{"id":"m1","calls":10,"input":800,"cache_read":200}"#.utf8)
        )
        XCTAssertEqual(lowCacheGroup.cacheHitRate ?? 0, 0.2, accuracy: 0.0001)
        XCTAssertTrue(lowCacheGroup.isLowCacheHit)

        let fewCallsGroup = try JSONDecoder().decode(
            UsageGroupDTO.self,
            from: Data(#"{"id":"m2","calls":3,"input":800,"cache_read":100}"#.utf8)
        )
        XCTAssertFalse(fewCallsGroup.isLowCacheHit)

        // 5. SettingsDTO 3 态窗口 + clientLooks + 备份导出/导入（PascalCase & camelCase）
        let settingsJSON = """
        {
          "fullContext": true,
          "defaultWindow": true,
          "compactAt": 200000,
          "agentCompacts": {
            "codex": {"full": true, "default": true},
            "claude": {"full": false, "at": 180000}
          },
          "clientLooks": {
            "my-cli": {"name": "My Custom CLI", "icon": "terminal"}
          }
        }
        """.data(using: .utf8)!
        let settings = try JSONDecoder().decode(SettingsDTO.self, from: settingsJSON)
        XCTAssertEqual(settings.defaultWindow, true)
        XCTAssertEqual(settings.compactAt, 200000)
        XCTAssertEqual(settings.agentCompacts?["codex"]?.defaultWindow, true)
        XCTAssertEqual(settings.agentCompacts?["claude"]?.at, 180000)
        XCTAssertEqual(settings.clientLooks?["my-cli"]?.name, "My Custom CLI")

        let exportResp = try JSONDecoder().decode(
            BackupExportResultDTO.self,
            from: Data(#"{"path":"~/Downloads/magpie.bak","signInsStay":["Qoder"],"signInsMoved":["WorkBuddy","MiniMax Code"],"agentFiles":2}"#.utf8)
        )
        XCTAssertEqual(exportResp.signInsStay, ["Qoder"])
        XCTAssertEqual(exportResp.signInsMoved, ["WorkBuddy", "MiniMax Code"])
        XCTAssertEqual(exportResp.agentFiles, 2)

        let importResp = try JSONDecoder().decode(
            BackupImportResultDTO.self,
            from: Data(#"{"SignIns":{"Added":3,"Updated":1,"Kept":0,"Stay":["WorkBuddy"]},"SignInsLocked":false}"#.utf8)
        )
        XCTAssertEqual(importResp.signIns?.added, 3)
        XCTAssertEqual(importResp.signIns?.updated, 1)
        XCTAssertEqual(importResp.signIns?.stay, ["WorkBuddy"])
        XCTAssertEqual(importResp.signInsLocked, false)

        // 6. LibraryDTO projects + LibraryAgentDTO.projectSkills + LibraryServerDTO.dead + Juggler 图标
        let libJSON = """
        {
          "agents": [{"id":"claude","name":"Claude Code","projectSkills":".claude/skills"}],
          "servers": [{"name":"magpie-web-search","transport":"http","dead":["web_search"]}],
          "projects": [{"dir":"/Users/dev/app","name":"app","skills":{"review":["claude"]}}]
        }
        """.data(using: .utf8)!
        let lib = try JSONDecoder().decode(LibraryDTO.self, from: libJSON)
        XCTAssertEqual(lib.agents?.first?.supportsProjectSkills, true)
        XCTAssertEqual(lib.servers?.first?.dead, ["web_search"])
        XCTAssertEqual(lib.projects?.first?.displayName, "app")
        XCTAssertEqual(lib.projects?.first?.skills?["review"], ["claude"])

        XCTAssertEqual(MagpieIconView.resolveAssetName(for: "juggler", name: "Juggler"), "juggler")
    }

    // MARK: - 11. 上游 v0.1.6236..v0.1.6760 完整能力同步回归测试

    @MainActor
    func testUpstreamV6760SettingsPrivacyRetryRamAndImageReader() throws {
        let json = """
        {
          "noNameLinks": true,
          "syncProxy": "http://127.0.0.1:7890",
          "syncProxyCustom": "http://127.0.0.1:7890",
          "redactImagesOff": false,
          "redactImagesStrict": true,
          "imageReaderSystem": true,
          "imageReader": "ppocr",
          "tunnels": true,
          "localKey": true,
          "showRequestText": true,
          "requestTextHidden": false,
          "claudeWarmAtOf": {"alice": "07:30"},
          "checkinAllOff": ["workbuddy|alice"],
          "checkinAllOffBy": ["trae"],
          "claudeCodeNoDownload": true,
          "claudeCodeKept": true,
          "keepHeldAfter": 5,
          "retryCount": 3,
          "retryCodes": "429, 500-599",
          "passCodes": "400, 404",
          "skillCheckOff": false,
          "whatsNew": "after",
          "translateOK": true,
          "codexImages": "openai/gpt-image-2",
          "orcaCodexAsTUI": true,
          "codexAsyncApp": true,
          "useFor": ["sub", "spend"],
          "useForChosen": true,
          "useForShown": ["usage"],
          "useForLeft": ["library"],
          "useForHintOff": true,
          "useForHidden": ["masking"],
          "useForBack": ["routing"],
          "gatewayKeysUsageHidden": true,
          "pickerTiersHidden": ["claude"],
          "privacyGroups": [
            {
              "id": "pack-1",
              "name": "Enterprise",
              "categories": [{"id": "c1", "name": "Order IDs", "on": true}]
            }
          ]
        }
        """.data(using: .utf8)!

        let s = try JSONDecoder().decode(SettingsDTO.self, from: json)
        XCTAssertEqual(s.noNameLinks, true)
        XCTAssertEqual(s.syncProxy, "http://127.0.0.1:7890")
        XCTAssertEqual(s.redactImagesStrict, true)
        XCTAssertEqual(s.imageReaderSystem, true)
        XCTAssertEqual(s.imageReader, "ppocr")
        XCTAssertEqual(s.tunnels, true)
        XCTAssertEqual(s.localKey, true)
        XCTAssertEqual(s.showRequestText, true)
        XCTAssertEqual(s.claudeWarmAtOf?["alice"], "07:30")
        XCTAssertEqual(s.checkinAllOff, ["workbuddy|alice"])
        XCTAssertEqual(s.checkinAllOffBy, ["trae"])
        XCTAssertEqual(s.claudeCodeNoDownload, true)
        XCTAssertEqual(s.claudeCodeKept, true)
        XCTAssertEqual(s.keepHeldAfter, 5)
        XCTAssertEqual(s.retryCount, 3)
        XCTAssertEqual(s.retryCodes, "429, 500-599")
        XCTAssertEqual(s.passCodes, "400, 404")
        XCTAssertEqual(s.whatsNew, "after")
        XCTAssertEqual(s.translateOK, true)
        XCTAssertEqual(s.codexImages, "openai/gpt-image-2")
        XCTAssertEqual(s.orcaCodexAsTUI, true)
        XCTAssertEqual(s.useFor, ["sub", "spend"])
        XCTAssertEqual(s.useForChosen, true)
        XCTAssertEqual(s.useForHidden, ["masking"])
        XCTAssertEqual(s.gatewayKeysUsageHidden, true)
        XCTAssertEqual(s.pickerTiersHidden, ["claude"])
        XCTAssertEqual(s.privacyGroups?.first?.categories?.first?.on, true)

        let ramJSON = """
        {"total": 524288000, "heap": 104857600, "parts": [{"kind": "main", "bytes": 262144000, "count": 1}], "uses": [{"kind": "pkg", "name": "gateway", "bytes": 41943040}]}
        """.data(using: .utf8)!
        let ram = try JSONDecoder().decode(RamUsageDTO.self, from: ramJSON)
        XCTAssertEqual(ram.total, 524_288_000)
        XCTAssertEqual(ram.uses?.first?.name, "gateway")

        let ocrJSON = """
        {"on": true, "model": "pp-ocr", "installed": true, "reader": "ppocr", "system": "vision"}
        """.data(using: .utf8)!
        let ocr = try JSONDecoder().decode(ImageReaderStateDTO.self, from: ocrJSON)
        XCTAssertEqual(ocr.on, true)
        XCTAssertEqual(ocr.reader, "ppocr")
    }

    @MainActor
    func testUpstreamV6760ProvidersGroupsUsageAgentsPluginsMaskingSessionsAndIcons() throws {
        // Provider & Served Check
        let pJSON = """
        {
          "id": "deepseek",
          "name": "DeepSeek",
          "noQueue": true,
          "imageSide": 2048,
          "limitRestCap": 60,
          "retryInPlaceOff": true,
          "retryCount": 2,
          "retryCodes": "429,503",
          "passCodes": "400",
          "servedCheck": true,
          "draws": 2,
          "filmIds": ["veo-3"],
          "filmNames": {"veo-3": "Veo 3"},
          "hiddenVideomakers": ["old-v"],
          "matched": ["deepseek-chat"],
          "models": [{"id": "deepseek-chat", "whole": 131072, "peakHours": {"now": true, "hours": [[8, 22]]}}]
        }
        """.data(using: .utf8)!
        let provider = try JSONDecoder().decode(ProviderDTO.self, from: pJSON)
        XCTAssertEqual(provider.noQueue, true)
        XCTAssertEqual(provider.imageSide, 2048)
        XCTAssertEqual(provider.limitRestCap, 60)
        XCTAssertEqual(provider.retryInPlaceOff, true)
        XCTAssertEqual(provider.servedCheck?.isAvailable, true)
        XCTAssertEqual(provider.servedCheck?.count, 1)

        // 新版上游 servedCheck 为 Int（可检测账号数），兼容 0 / 2 与旧版 false，非法类型仍报错
        let servedInt = try JSONDecoder().decode(ProviderDTO.self, from: Data(#"{"id":"codex","name":"Codex","servedCheck":2}"#.utf8))
        XCTAssertEqual(servedInt.servedCheck?.count, 2)
        XCTAssertEqual(servedInt.servedCheck?.isAvailable, true)
        let servedZero = try JSONDecoder().decode(ProviderDTO.self, from: Data(#"{"id":"codex","name":"Codex","servedCheck":0}"#.utf8))
        XCTAssertEqual(servedZero.servedCheck?.count, 0)
        XCTAssertEqual(servedZero.servedCheck?.isAvailable, false)
        let servedFalse = try JSONDecoder().decode(ProviderDTO.self, from: Data(#"{"id":"codex","name":"Codex","servedCheck":false}"#.utf8))
        XCTAssertEqual(servedFalse.servedCheck?.count, 0)
        XCTAssertEqual(servedFalse.servedCheck?.isAvailable, false)
        XCTAssertThrowsError(try JSONDecoder().decode(ProviderDTO.self, from: Data(#"{"id":"codex","name":"Codex","servedCheck":"yes"}"#.utf8)))
        XCTAssertEqual(provider.models?.first?.whole, 131_072)
        XCTAssertEqual(provider.models?.first?.peakHours?.now, true)

        let servedStatsJSON = """
        {"provider":"codex","models":["gpt-5"],"accounts":[{"account":"a@b.com","model":"gpt-5","n":12,"moved":2,"served":"gpt-4o","tps":45.2,"speed_n":10}]}
        """.data(using: .utf8)!
        let servedStats = try JSONDecoder().decode(ServedStatsResponseDTO.self, from: servedStatsJSON)
        XCTAssertEqual(servedStats.accounts?.first?.moved, 2)
        XCTAssertEqual(servedStats.accounts?.first?.speedN, 10)

        let patternJSON = """
        [{"pattern":"claude-*","clean":"claude-.*","models":["claude-sonnet-4-6"],"meant":"claude-.*","meantModels":["claude-sonnet-4-6"]}]
        """.data(using: .utf8)!
        let patterns = try JSONDecoder().decode([GroupPatternCheckDTO].self, from: patternJSON)
        XCTAssertEqual(patterns.first?.clean, "claude-.*")

        // Usage fast bolts + Recap + SpendCaps
        let rowFast = try JSONDecoder().decode(UsageLedgerRowDTO.self, from: Data(#"{"model":"gpt-5","tier_sent":"priority","upstream_status":200,"asked_effort":"high","usage_unknown":false,"request_type":"chat"}"#.utf8))
        XCTAssertEqual(rowFast.fastBoltCount, 1)
        XCTAssertEqual(rowFast.askedEffort, "high")
        let rowUltra = try JSONDecoder().decode(UsageLedgerRowDTO.self, from: Data(#"{"model":"gpt-5","tier_served":"ultrafast"}"#.utf8))
        XCTAssertEqual(rowUltra.fastBoltCount, 2)

        let recapJSON = """
        {"year":2026,"from":"2026-01-01","to":"2026-12-19","years":[2026,2025],"calls":500,"input":10000,"output":5000,"days":120,"busiest":{"day":"2026-09-01","tokens":2000},"models":[{"id":"claude","tokens":15000}]}
        """.data(using: .utf8)!
        let recap = try JSONDecoder().decode(UsageRecapDTO.self, from: recapJSON)
        XCTAssertEqual(recap.year, 2026)
        XCTAssertEqual(recap.totalTokens, 15_000)
        XCTAssertEqual(recap.busiest?.displayDate, "2026-09-01")

        let spendCaps = try JSONDecoder().decode([SpendCapCardDTO].self, from: Data(#"[{"id":"spend:openai:budget|day","provider":"openai","name":"OpenAI","period":"day","amount":10,"spent":7.5,"held":false}]"#.utf8))
        XCTAssertEqual(spendCaps.first?.ratio ?? 0, 0.75, accuracy: 0.001)

        // GatewayKey + Plugin + Masking + Sessions + Library + RemoteAgents + Icons
        let keysResp = try JSONDecoder().decode(GatewayKeysResponseDTO.self, from: Data(#"{"usageHidden":true,"keys":[{"id":"k1","library":"rw","noQueue":true}]}"#.utf8))
        XCTAssertEqual(keysResp.usageHidden, true)
        XCTAssertEqual(keysResp.keys.first?.library, "rw")
        XCTAssertEqual(keysResp.keys.first?.noQueue, true)

        let plugin = try JSONDecoder().decode(PluginEntryDTO.self, from: Data(#"{"spec":"@community/pii","isPrivacy":true,"auto":false,"autoWanted":true,"pinned":false,"risk":true,"riskNote":"Unofficial","idle":{"reason":"unused","days":42}}"#.utf8))
        XCTAssertEqual(PluginKindFilter.of(plugin), .privacy)
        XCTAssertEqual(plugin.autoWanted, true)
        XCTAssertEqual(plugin.risk, true)
        XCTAssertEqual(plugin.idle?.days, 42)

        let exportWords = try JSONDecoder().decode(MaskingWordsExportDTO.self, from: Data(#"{"path":"~/Downloads/words.txt","n":12}"#.utf8))
        XCTAssertEqual(exportWords.n, 12)

        let manage = try JSONDecoder().decode(SessionsManageDTO.self, from: Data(#"{"total":1200,"more":true,"agents":[{"agent":"opencode","count":10,"permanent":true}]}"#.utf8))
        XCTAssertEqual(manage.total, 1200)
        XCTAssertEqual(manage.more, true)
        XCTAssertEqual(manage.agents?.first?.permanent, true)

        let unused = try JSONDecoder().decode(UnusedMCPServersResponseDTO.self, from: Data(#"{"servers":[{"name":"old-mcp","days":35}]}"#.utf8))
        XCTAssertEqual(unused.servers.first?.days, 35)

        let remote = try JSONDecoder().decode(RemoteAgentsResponseDTO.self, from: Data(#"{"agents":[{"device":"mac-mini","name":"Claude Code","agent":"claude","calls":42}],"devices":[{"id":"d1","name":"Office Mac","agents":[{"name":"Codex","model":"gpt-5"}]}]}"#.utf8))
        XCTAssertEqual(remote.agents.first?.calls, 42)
        XCTAssertEqual(remote.devices.first?.agents.first?.model, "gpt-5")

        XCTAssertEqual(MagpieIconView.resolveAssetName(for: "deeptutor-color", name: "DeepTutor"), "deeptutor-color")
        XCTAssertEqual(MagpieIconView.resolveAssetName(for: "nextai-translator", name: "NextAI Translator"), "nextai-translator")
    }

    @MainActor
    func testUpstreamV7217FractionalWeightsMalwareArtifactsAndDTOs() throws {
        // 小数权重（0.1 精度）向后兼容与反序列化验证（避免解码崩盘）
        let providerJSON = #"""
        {
          "id": "p1",
          "name": "Relay",
          "streamOnly": true,
          "replayReasoning": true,
          "balanceEvery": 15,
          "decisions": "https://api.openai.com/v1/decisions",
          "takesDecisions": true,
          "socketDefault": true,
          "socketFallback": {"reason": "404", "until": "2026-12-23T12:00:00Z"},
          "accountWeights": {"alice": 0.5, "bob": 1.2},
          "keyList": [{"id": "k1", "weight": 0.3}],
          "models": [{"id": "gpt-5", "canFast": true, "fastExtra": true, "note": "primary"}],
          "budgets": [{"usd": 10.0, "period": "day", "spent": 2.5, "used": 12000, "credits": true}]
        }
        """#.data(using: .utf8)!
        let provider = try JSONDecoder().decode(ProviderDTO.self, from: providerJSON)
        XCTAssertEqual(provider.accountWeights?["alice"], 0.5)
        XCTAssertEqual(provider.accountWeights?["bob"], 1.2)
        XCTAssertEqual(provider.keyList?.first?.weight, 0.3)
        XCTAssertEqual(provider.streamOnly, true)
        XCTAssertEqual(provider.replayReasoning, true)
        XCTAssertEqual(provider.balanceEvery, 15)
        XCTAssertEqual(provider.takesDecisions, true)
        XCTAssertEqual(provider.socketFallback?.reason, "404")
        XCTAssertEqual(provider.models?.first?.fastExtra, true)
        XCTAssertEqual(provider.models?.first?.note, "primary")
        XCTAssertEqual(provider.budgets?.first?.used, 12000)
        XCTAssertEqual(provider.budgets?.first?.credits, true)

        // StateDTO.netfs + SettingsDTO 新字段 + Skydive 可选兼容
        let stateJSON = #"""
        {
          "agents": [],
          "netfs": [{"dir": "/config", "fs": "NFS"}],
          "settings": {
            "maskingOff": true,
            "redactNewGroups": true,
            "codexDaybreak": "on",
            "agentRedact": {"codex": "off"},
            "pluginSpendsWallet": ["alice"],
            "groupDraftEffort": "high",
            "groupDraftEfforts": ["low", "high"],
            "skydive": true,
            "skydivePrefs": {"model": "gpt-5", "speed": "fast"}
          }
        }
        """#.data(using: .utf8)!
        let state = try JSONDecoder().decode(StateDTO.self, from: stateJSON)
        XCTAssertEqual(state.netfs?.first?.fs, "NFS")
        XCTAssertEqual(state.settings?.maskingOff, true)
        XCTAssertEqual(state.settings?.redactNewGroups, true)
        XCTAssertEqual(state.settings?.codexDaybreak, "on")
        XCTAssertEqual(state.settings?.agentRedact?["codex"], "off")
        XCTAssertEqual(state.settings?.skydive, true)
        XCTAssertEqual(state.settings?.skydivePrefs?.model, "gpt-5")

        // PluginMalwareDTO
        let pluginJSON = #"""
        {
          "spec": "bad-pkg@1.0.0",
          "keysUrl": "https://example.com/keys",
          "malware": {"package": "bad-pkg", "version": "1.0.0", "id": "GHSA-xxxx", "url": "https://github.com/advisories/GHSA-xxxx", "title": "Malicious postinstall"}
        }
        """#.data(using: .utf8)!
        let plugin = try JSONDecoder().decode(PluginEntryDTO.self, from: pluginJSON)
        XCTAssertEqual(plugin.malware?.id, "GHSA-xxxx")
        XCTAssertEqual(plugin.malware?.package, "bad-pkg")
        XCTAssertEqual(plugin.keysUrl, "https://example.com/keys")

        // MaskingSeenResponseDTO
        let seenJSON = #"""
        {"values":[{"p":"<SECRET_1>","kind":"secret","by":"rule","len":20,"n":4,"requests":2,"allowed":true}]}
        """#.data(using: .utf8)!
        let seen = try JSONDecoder().decode(MaskingSeenResponseDTO.self, from: seenJSON)
        XCTAssertEqual(seen.values.first?.allowed, true)

        // ArtifactDTO Phase 12 + ShareAccessDTO
        let artifactJSON = #"""
        {"id":"a1","title":"Report","icon":"📊","folder":"Q4","pinned":true,"archived":false,"url":"/a/a1/","versions":[],"dbDocs":5,"dbBytes":1024,"assetFiles":2,"assetBytes":4096,"totalBytes":5120}
        """#.data(using: .utf8)!
        let artifact = try JSONDecoder().decode(ArtifactDTO.self, from: artifactJSON)
        XCTAssertEqual(artifact.folder, "Q4")
        XCTAssertEqual(artifact.pinned, true)
        XCTAssertEqual(artifact.totalBytes, 5120)

        let accessJSON = #"""
        {"access":"invited","defaultRole":"comment","acl":[{"subject":"u@example.com","role":"edit"}],"requests":[{"id":"r1","name":"Bob","status":"pending"}],"links":[{"id":"l1","role":"view","maxUses":10,"uses":1}]}
        """#.data(using: .utf8)!
        let access = try JSONDecoder().decode(ArtifactShareAccessDTO.self, from: accessJSON)
        XCTAssertEqual(access.access, "invited")
        XCTAssertEqual(access.acl?.first?.subject, "u@example.com")
        XCTAssertEqual(access.links?.first?.linkID, "l1")

        // 新增品牌图标解析
        for icon in ["delta", "magnitude", "packyapi", "strata"] {
            XCTAssertEqual(MagpieIconView.resolveAssetName(for: icon, name: icon), icon)
        }

        // UpdateStatusDTO.passedBy / SpendCapCardDTO.used / GatewayModelDTO.unticked
        let upd = try JSONDecoder().decode(UpdateStatusDTO.self, from: Data(#"{"state":"ready","passedBy":"0.1.7217"}"#.utf8))
        XCTAssertEqual(upd.passedBy, "0.1.7217")
        let cap = try JSONDecoder().decode(SpendCapCardDTO.self, from: Data(#"{"id":"c1","provider":"p1","name":"Key","used":5000}"#.utf8))
        XCTAssertEqual(cap.used, 5000)
        let gm = try JSONDecoder().decode(GatewayModelDTO.self, from: Data(#"{"id":"m1","unticked":true}"#.utf8))
        XCTAssertEqual(gm.unticked, true)
    }

    // MARK: - 12. 上游 v0.1.7217..v0.1.7577 P0 契约与备份插件确认流测试

    func testUpstreamV7577P0ContractsAndBackupPlugins() throws {
        // Backup export / look / import (PascalCase & camelCase)
        let exportDTO = try JSONDecoder().decode(
            BackupExportResultDTO.self,
            from: Data(#"{"path":"~/Downloads/magpie.bak","pluginsLeft":["./local-plugin"]}"#.utf8)
        )
        XCTAssertEqual(exportDTO.pluginsLeft, ["./local-plugin"])

        let lookDTO = try JSONDecoder().decode(
            BackupLookResultDTO.self,
            from: Data(#"{"plugins":["@community/demo","github:alice/plugin"]}"#.utf8)
        )
        XCTAssertEqual(lookDTO.plugins, ["@community/demo", "github:alice/plugin"])

        let importDTO = try JSONDecoder().decode(
            BackupImportResultDTO.self,
            from: Data(#"{"Plugins":["@community/demo"],"PluginErrors":{"github:alice/plugin":"timeout"},"PluginsSkipped":["@community/other"],"PluginsLeft":["./local-plugin"]}"#.utf8)
        )
        XCTAssertEqual(importDTO.plugins, ["@community/demo"])
        XCTAssertEqual(importDTO.pluginErrors?["github:alice/plugin"], "timeout")
        XCTAssertEqual(importDTO.pluginsSkipped, ["@community/other"])
        XCTAssertEqual(importDTO.pluginsLeft, ["./local-plugin"])

        // ProviderDTO & ProviderSaveRequest new optional fields
        let providerJSON = #"""
        {
          "id": "claude",
          "name": "CC",
          "displayName": "CC",
          "vendorName": "Claude",
          "rateRestOff": true,
          "takesLimitRestOff": true,
          "onlyAgents": ["claude"],
          "accountWindowPaces": {"alice": {"5h": true}},
          "keyList": [{"id": "k1", "capHeld": {"used": 0.4, "cap": 0.9, "pace": true}}]
        }
        """#.data(using: .utf8)!
        let provider = try JSONDecoder().decode(ProviderDTO.self, from: providerJSON)
        XCTAssertEqual(provider.displayName, "CC")
        XCTAssertEqual(provider.vendorName, "Claude")
        XCTAssertEqual(provider.rateRestOff, true)
        XCTAssertEqual(provider.takesLimitRestOff, true)
        XCTAssertEqual(provider.onlyAgents, ["claude"])
        XCTAssertEqual(provider.accountWindowPaces?["alice"]?["5h"], true)
        XCTAssertEqual(provider.keyList?.first?.capHeld?.pace, true)

        let saveReq = ProviderSaveRequest(id: "claude", displayName: "CC", isNew: false, rateRestOff: true)
        let saveObj = try XCTUnwrap(try JSONSerialization.jsonObject(with: try JSONEncoder().encode(saveReq)) as? [String: Any])
        XCTAssertEqual(saveObj["displayName"] as? String, "CC")
        XCTAssertEqual(saveObj["rateRestOff"] as? Bool, true)

        // GatewayKeyDTO new optional fields
        let keyJSON = #"""
        {"id":"k1","name":"Team","skydiveMinutes":30,"skydiveUsed":12,"effortMin":"low","effortMax":"medium"}
        """#.data(using: .utf8)!
        let key = try JSONDecoder().decode(GatewayKeyDTO.self, from: keyJSON)
        XCTAssertEqual(key.skydiveMinutes, 30)
        XCTAssertEqual(key.skydiveUsed, 12)
        XCTAssertEqual(key.effortMin, "low")
        XCTAssertEqual(key.effortMax, "medium")

        // DavSyncStatusDTO userAgent + Notice object & legacy string compatibility
        let davObjJSON = #"""
        {"on":true,"kind":"s3","userAgent":"rclone/v1.71.0","notice":{"at":"2026-12-25T01:00:00Z","here":["providers"],"restored":true}}
        """#.data(using: .utf8)!
        let davObj = try JSONDecoder().decode(DavSyncStatusDTO.self, from: davObjJSON)
        XCTAssertEqual(davObj.userAgent, "rclone/v1.71.0")
        XCTAssertEqual(davObj.notice?.here, ["providers"])
        XCTAssertEqual(davObj.notice?.restored, true)
        XCTAssertNotNil(davObj.notice?.summaryText)

        let davLegacyJSON = #"""
        {"on":true,"kind":"webdav","notice":"Synced with server"}
        """#.data(using: .utf8)!
        let davLegacy = try JSONDecoder().decode(DavSyncStatusDTO.self, from: davLegacyJSON)
        XCTAssertEqual(davLegacy.notice?.summaryText, "Synced with server")
    }

    // MARK: - 13. 上游 v0.1.7217..v0.1.7577 P1 特性回归测试

    func testUpstreamV7577P1ProvidersGroupsAndSessions() throws {
        // Provider shownName & KeyRestDTO xAI conversation hold
        let provJSON = #"""
        {
          "id": "xai",
          "name": "Grok",
          "displayName": "Grok-Work",
          "vendorName": "xAI",
          "keyList": [{
            "id": "k1",
            "rest": {
              "why": "xAI refused conversation",
              "by": "conversation",
              "conversations": 3,
              "vendor": "xAI",
              "until": "2026-12-25T10:00:00Z",
              "key": "xai:k1"
            }
          }]
        }
        """#.data(using: .utf8)!
        let prov = try JSONDecoder().decode(ProviderDTO.self, from: provJSON)
        XCTAssertEqual(prov.shownName, "Grok-Work")
        XCTAssertEqual(prov.keyList?.first?.rest?.by, "conversation")
        XCTAssertEqual(prov.keyList?.first?.rest?.conversations, 3)
        XCTAssertEqual(prov.keyList?.first?.rest?.vendor, "xAI")

        // Groups media models & kindLabel
        let groupsJSON = #"""
        {
          "groups": [
            {"id": "tts", "name": "TTS Pool", "members": ["openai/tts-1"], "disabled": true}
          ],
          "media": [
            {"id": "openai/tts-1", "name": "TTS 1", "makes": "speech"},
            {"id": "openai/text-embedding-3-small", "serves": "embedding"}
          ]
        }
        """#.data(using: .utf8)!
        let groups = try JSONDecoder().decode(GroupsResponseDTO.self, from: groupsJSON)
        XCTAssertEqual(groups.groups.first?.disabled, true)
        XCTAssertEqual(groups.media?.count, 2)
        XCTAssertEqual(groups.media?[0].kindLabel, "语音合成")
        XCTAssertEqual(groups.media?[1].kindLabel, "嵌入")

        // Sessions all-agents composite selectionKey prevents ID collisions
        let s1 = try JSONDecoder().decode(SessionManageItemDTO.self, from: Data(#"{"agent":"claude","id":"same-id"}"#.utf8))
        let s2 = try JSONDecoder().decode(SessionManageItemDTO.self, from: Data(#"{"agent":"codex","id":"same-id"}"#.utf8))
        XCTAssertNotEqual(s1.selectionKey, s2.selectionKey)
        XCTAssertEqual(s1.selectionKey, "claude|same-id")
        XCTAssertEqual(s2.selectionKey, "codex|same-id")

        let hit = try JSONDecoder().decode(SessionManageSearchHitDTO.self, from: Data(#"{"agent":"claude","id":"same-id","match":"fix"}"#.utf8))
        XCTAssertEqual(hit.selectionKey, "claude|same-id")
    }

    // MARK: - 14. 上游 v0.1.7217..v0.1.7577 P2 插件等待主机与封号风险标记

    func testUpstreamV7577P2PluginsWaitingAndRiskMarks() throws {
        let pluginsJSON = #"""
        {"plugins":[],"waiting":{"@community/slow":"registry.npmjs.org"}}
        """#.data(using: .utf8)!
        let resp = try JSONDecoder().decode(PluginsResponseDTO.self, from: pluginsJSON)
        XCTAssertEqual(resp.waiting?["@community/slow"], "registry.npmjs.org")

        let tele = PluginListingDTO(packageName: "opencode-teleagent-auth", name: "TeleAgent")
        XCTAssertNotNil(tele.effectiveRiskNote)

        let ownRisky = PluginListingDTO(packageName: "@magpie-community/opencode-zcode-auth", name: "ZCode")
        XCTAssertNotNil(ownRisky.effectiveRiskNote)

        let safe = PluginListingDTO(packageName: "@community/plain-tool", name: "Plain Tool")
        XCTAssertNil(safe.effectiveRiskNote)

        let customRisk = PluginListingDTO(packageName: "@community/custom", name: "Custom", risk: true, riskNote: "Custom warning")
        XCTAssertEqual(customRisk.effectiveRiskNote, "Custom warning")
    }

    // MARK: - 15. 上游 v0.1.7577..v0.1.7753 契约与模型回归测试

    func testUpstreamV7753GroupSaveOmitsEmptyWeightsAndParsesInUse() throws {
        // 0ebae15: 空 weights / weightTenths 不应序列化到 JSON；非空值保留
        let emptyWeightsJSON = #"""
        {
          "id": "w-empty",
          "name": "Empty Weights",
          "members": ["openai/gpt-5"],
          "weights": {"openai/gpt-5": 1},
          "weightTenths": {"openai/gpt-5": 10}
        }
        """#.data(using: .utf8)!
        let emptyGroup = try JSONDecoder().decode(GroupDTO.self, from: emptyWeightsJSON)
        let emptyReq = GroupSaveRequest.saving(draft: emptyGroup.draft, editing: emptyGroup, from: emptyGroup.id)
        let emptyDict = try JSONSerialization.jsonObject(with: JSONEncoder().encode(emptyReq)) as? [String: Any]
        XCTAssertNil(emptyDict?["weights"])
        XCTAssertNil(emptyDict?["weightTenths"])

        var directReq = GroupSaveRequest.reordering(group: emptyGroup, members: ["openai/gpt-5"])
        directReq.weights = [:]
        directReq.weightTenths = [:]
        let directDict = try JSONSerialization.jsonObject(with: JSONEncoder().encode(directReq)) as? [String: Any]
        XCTAssertNil(directDict?["weights"])
        XCTAssertNil(directDict?["weightTenths"])

        let nonEmptyJSON = #"""
        {
          "id": "w-set",
          "name": "Set Weights",
          "members": ["openai/gpt-5", "anthropic/claude-sonnet-4-6"],
          "weights": {"openai/gpt-5": 3},
          "weightTenths": {"anthropic/claude-sonnet-4-6": 15}
        }
        """#.data(using: .utf8)!
        let nonEmptyGroup = try JSONDecoder().decode(GroupDTO.self, from: nonEmptyJSON)
        let nonEmptyReq = GroupSaveRequest.saving(draft: nonEmptyGroup.draft, editing: nonEmptyGroup, from: nonEmptyGroup.id)
        let nonEmptyDict = try JSONSerialization.jsonObject(with: JSONEncoder().encode(nonEmptyReq)) as? [String: Any]
        XCTAssertEqual(nonEmptyDict?["weights"] as? [String: Int], ["openai/gpt-5": 3])
        XCTAssertEqual(nonEmptyDict?["weightTenths"] as? [String: Int], ["anthropic/claude-sonnet-4-6": 15])

        // 5feade1: GroupInUse JSON 数组解析
        let why = #"[{"id":"g1","name":"Coder","places":[{"agent":"Codex","label":"titles"},{"label":"masking"}]}]"#
        let inUse = try XCTUnwrap(GroupInUseDTO.parse(fromWhyJSON: why))
        XCTAssertEqual(inUse.count, 1)
        XCTAssertEqual(inUse[0].places.map(\.displayText), ["Codex titles", "masking"])
        XCTAssertTrue(GroupInUseDTO.formattedSummary(from: inUse).contains("Coder"))
        XCTAssertNil(GroupInUseDTO.parse(fromWhyJSON: "plain error text"))
    }

    func testUpstreamV7753GroupSharingAndImportPreviewDTOs() throws {
        let respJSON = #"""
        {
          "groups": [],
          "status": {"newer": 3, "gone": false},
          "updates": {"g1": {"id": "g1", "version": 3, "title": "Shared Coder", "own": true}},
          "token": "tok_abc",
          "links": {
            "g1": {
              "id": "g1",
              "url": "https://share.example/g1",
              "title": "Shared Coder",
              "version": 2,
              "auto": true,
              "public": false,
              "opens": {"title": "Shared Coder", "description": "Fast mix", "author": "me", "public": true}
            }
          }
        }
        """#.data(using: .utf8)!
        let resp = try JSONDecoder().decode(GroupsResponseDTO.self, from: respJSON)
        XCTAssertEqual(resp.status?.newer, 3)
        XCTAssertEqual(resp.status?.gone, false)
        XCTAssertEqual(resp.updates?["g1"]?.own, true)
        XCTAssertEqual(resp.token, "tok_abc")
        XCTAssertEqual(resp.links?["g1"]?.auto, true)
        XCTAssertEqual(resp.links?["g1"]?.opens?.isPublic, true)

        let previewJSON = #"""
        {
          "manage": true,
          "plan": {
            "name": "Shared Coder",
            "members": [{"shared": "custom/a", "here": "myprov/a"}],
            "models": [{"shared": "custom/a", "served": true}, {"shared": "custom/b", "served": false}],
            "unnamed": 2,
            "serves": 1,
            "of": 2,
            "was": {"id": "g1", "name": "Old Coder", "members": ["a/1"]},
            "to": {"id": "g1", "name": "New Coder", "members": ["a/1", "b/2"]}
          }
        }
        """#.data(using: .utf8)!
        let preview = try JSONDecoder().decode(GroupSharePreviewDTO.self, from: previewJSON)
        XCTAssertNil(preview.text)
        XCTAssertEqual(preview.manage, true)
        XCTAssertEqual(preview.plan.models?.count, 2)
        XCTAssertEqual(preview.plan.models?.first?.served, true)
        XCTAssertEqual(preview.plan.unnamed, 2)
        XCTAssertEqual(preview.plan.serves, 1)
        XCTAssertEqual(preview.plan.of, 2)
        XCTAssertEqual(preview.plan.was?.name, "Old Coder")
        XCTAssertEqual(preview.plan.to?.name, "New Coder")
    }

    func testUpstreamV7753LibraryBiliArtifactsAndRoutingContracts() throws {
        let libJSON = #"""
        {
          "result": {
            "changed": ["demo-skill"],
            "warned": [
              {
                "name": "demo-skill",
                "seen": "sha256:abc",
                "id": "warn-1",
                "report": {"findings": [{"kind": "exec", "level": "warn", "file": "run.sh", "line": 3, "text": "curl | sh"}]}
              }
            ]
          }
        }
        """#.data(using: .utf8)!
        let lib = try JSONDecoder().decode(LibraryDTO.self, from: libJSON)
        XCTAssertEqual(lib.result?.warned?.first?.seen, "sha256:abc")
        XCTAssertEqual(lib.result?.warned?.first?.report?.findings.count, 1)

        let claudePart = try JSONDecoder().decode(
            LibraryClaudePartDTO.self,
            from: Data(#"{"kind":"hook","name":"pre-commit","runs":"bash"}"#.utf8)
        )
        XCTAssertEqual(claudePart.kind, "hook")
        XCTAssertEqual(claudePart.runs, "bash")

        let biliJSON = #"""
        {"staleTargets": ["openai/old-mini"], "droppedTargets": ["openai/removed"]}
        """#.data(using: .utf8)!
        let bili = try JSONDecoder().decode(BiliSettingsViewDTO.self, from: biliJSON)
        XCTAssertEqual(bili.staleTargets, ["openai/old-mini"])
        XCTAssertEqual(bili.droppedTargets, ["openai/removed"])

        let artifactJSON = #"""
        {"id": "a1", "title": "Report", "url": "http://127.0.0.1:3426/a/a1/", "versions": [], "lan": true}
        """#.data(using: .utf8)!
        let artifact = try JSONDecoder().decode(ArtifactDTO.self, from: artifactJSON)
        XCTAssertEqual(artifact.lan, true)

        let lanState = try JSONDecoder().decode(
            ArtifactDTO.LANState.self,
            from: Data(#"{"on":true,"urls":["http://192.168.1.10:3426/a/a1/"],"asks":true,"away":false}"#.utf8)
        )
        XCTAssertTrue(lanState.on)
        XCTAssertEqual(lanState.urls?.first, "http://192.168.1.10:3426/a/a1/")
        XCTAssertEqual(lanState.asks, true)

        let routeJSON = #"""
        {
          "id": 77,
          "persistent": true,
          "order": [
            {"provider": "anthropic", "sessionsFull": 2, "sessionsFree": "2m30s"}
          ]
        }
        """#.data(using: .utf8)!
        let route = try JSONDecoder().decode(GatewayRouteDTO.self, from: routeJSON)
        XCTAssertEqual(route.persistent, true)
        XCTAssertEqual(route.order?.first?.sessionsFull, 2)
        XCTAssertEqual(route.order?.first?.sessionsFree, "2m30s")

        let remotePlanJSON = #"""
        {
          "group": "fast",
          "rests": true,
          "members": [
            {
              "provider": "openai",
              "model": "gpt-5",
              "ready": 0,
              "resting": 2,
              "rest": {"why": "429", "status": 429, "rate": true, "cap": false, "until": "2026-12-26T12:00:00Z"}
            }
          ]
        }
        """#.data(using: .utf8)!
        let remotePlan = try JSONDecoder().decode(GatewayRemotePlanDTO.self, from: remotePlanJSON)
        XCTAssertEqual(remotePlan.rests, true)
        XCTAssertEqual(remotePlan.members?.first?.resting, 2)
        XCTAssertEqual(remotePlan.members?.first?.rest?.status, 429)
        XCTAssertEqual(remotePlan.members?.first?.rest?.rate, true)
    }

    func testUpstreamV7753ProvidersGatewaySettingsSyncSessionsAndUsage() throws {
        let provJSON = #"""
        {"id": "p1", "name": "Relay", "hideGrouped": true, "persists": true, "leftTo": {"gpt-5": ["g1"]}}
        """#.data(using: .utf8)!
        let prov = try JSONDecoder().decode(ProviderDTO.self, from: provJSON)
        XCTAssertEqual(prov.hideGrouped, true)
        XCTAssertEqual(prov.persists, true)
        XCTAssertEqual(prov.leftTo?["gpt-5"], ["g1"])

        let leftOut = try JSONDecoder().decode(
            AgentLeftOutProviderDTO.self,
            from: Data(#"{"id":"p1","name":"Relay","grouped":true}"#.utf8)
        )
        XCTAssertEqual(leftOut.grouped, true)

        let key = try JSONDecoder().decode(
            GatewayKeyDTO.self,
            from: Data(#"{"id":"k1","name":"Remote Mac","usage":true}"#.utf8)
        )
        XCTAssertEqual(key.usage, true)

        let settingsJSON = #"""
        {"claudeReads": "manual", "cardColumns": 2, "checkinAlertOff": true, "picksMissing": ["group/gone"]}
        """#.data(using: .utf8)!
        let settings = try JSONDecoder().decode(SettingsDTO.self, from: settingsJSON)
        XCTAssertEqual(settings.claudeReads, "manual")
        XCTAssertEqual(settings.cardColumns, 2)
        XCTAssertEqual(settings.checkinAlertOff, true)
        XCTAssertEqual(settings.picksMissing, ["group/gone"])

        let syncJSON = #"""
        {
          "on": true,
          "sessionTitles": true,
          "titlesLeft": "4",
          "artifacts": true,
          "pluginsStay": ["local-plugin"],
          "artifactsSaid": {
            "tooBig": ["big-report"],
            "left": 1,
            "failed": [{"title": "broken", "why": "timeout"}]
          }
        }
        """#.data(using: .utf8)!
        let sync = try JSONDecoder().decode(DavSyncStatusDTO.self, from: syncJSON)
        XCTAssertEqual(sync.sessionTitles, true)
        XCTAssertEqual(sync.titlesLeft, "4")
        XCTAssertEqual(sync.artifacts, true)
        XCTAssertEqual(sync.pluginsStay, ["local-plugin"])
        XCTAssertEqual(sync.artifactsSaid?.tooBig, ["big-report"])
        XCTAssertEqual(sync.artifactsSaid?.left, 1)
        XCTAssertEqual(sync.artifactsSaid?.failed?.first?.title, "broken")

        let session = try JSONDecoder().decode(
            SessionDTO.self,
            from: Data(#"{"id":"s1","agent":"claude","labels":["bugfix","ios"]}"#.utf8)
        )
        XCTAssertEqual(session.labels, ["bugfix", "ios"])

        let manageJSON = #"""
        {
          "sessions": [{"agent": "claude", "id": "s1", "labels": ["bugfix"]}],
          "labels": [{"name": "bugfix", "n": 3}]
        }
        """#.data(using: .utf8)!
        let manage = try JSONDecoder().decode(SessionsManageDTO.self, from: manageJSON)
        XCTAssertEqual(manage.labels?.first?.name, "bugfix")
        XCTAssertEqual(manage.labels?.first?.n, 3)
        XCTAssertEqual(manage.sessions?.first?.labels, ["bugfix"])

        let ledgerJSON = #"""
        {
          "total": 1,
          "remotes": [{"provider": "r1", "name": "Studio", "state": "ok"}],
          "labels": [{"name": "bugfix", "n": 2}],
          "rows": [{"time": "2026-12-26T10:00:00Z", "labels": ["bugfix"], "title": "Fix search bar"}]
        }
        """#.data(using: .utf8)!
        let ledger = try JSONDecoder().decode(UsageLedgerDTO.self, from: ledgerJSON)
        XCTAssertEqual(ledger.remotes?.first?.name, "Studio")
        XCTAssertEqual(ledger.labels?.first?.name, "bugfix")
        XCTAssertEqual(ledger.labels?.first?.n, 2)
        XCTAssertEqual(ledger.rows?.first?.labels, ["bugfix"])
        XCTAssertEqual(ledger.rows?.first?.title, "Fix search bar")
    }

    func testUpstream7754To7770ParityFields() throws {
        // v0.1.7754: ntfy alert channel flags (topic/token secrets are never sent back)
        let settingsJSON = Data(#"{"ntfyServer":"https://ntfy.example.com","ntfySet":true,"ntfyTokenSet":true}"#.utf8)
        let st = try JSONDecoder().decode(SettingsDTO.self, from: settingsJSON)
        XCTAssertEqual(st.ntfyServer, "https://ntfy.example.com")
        XCTAssertEqual(st.ntfySet, true)
        XCTAssertEqual(st.ntfyTokenSet, true)

        // v0.1.7759: budget / spend cap details on GroupPlanRowDTO
        let rowJSON = Data(#"{"provider":"openai","capped":100,"budget":true,"spendCap":10,"spendAmount":70,"spendCur":"cny","spendRate":7,"spent":10,"spendPeriod":"week","spendUnread":false,"capBack":"2026-12-28T00:00:00Z"}"#.utf8)
        let row = try JSONDecoder().decode(GroupPlanRowDTO.self, from: rowJSON)
        XCTAssertEqual(row.capped, 100)
        XCTAssertEqual(row.budget, true)
        XCTAssertEqual(row.spendCap, 10)
        XCTAssertEqual(row.spendAmount, 70)
        XCTAssertEqual(row.spendCur, "cny")
        XCTAssertEqual(row.spendPeriod, "week")
        XCTAssertEqual(row.spendUnread, false)

        // v0.1.7760: omp advisor_interval field display title
        let field = FieldDTO(key: "advisor_interval", label: "advisor interval", value: "3")
        XCTAssertEqual(MagpieFieldFormat.displayTitle(for: field), String(localized: "顾问审查间隔"))

        // v0.1.7770 (f33f9cd6): plugin_runtime route fail code (HTTP 503, no cooldown)
        let routeJSON = Data(#"{"id":42,"agent":"codex","model":"gpt-5","done":true,"status":503,"error":"Bun runtime not ready","tries":[{"provider":"workbuddy","status":503,"fail":"plugin_runtime","error":"Bun runtime not ready"}]}"#.utf8)
        let route = try JSONDecoder().decode(GatewayRouteDTO.self, from: routeJSON)
        XCTAssertEqual(route.tries?.first?.fail, "plugin_runtime")
        XCTAssertEqual(route.tries?.first?.failLabel, String(localized: "Bun 未就绪"))
        XCTAssertEqual(RoutingFormat.failLabel("plugin_runtime"), String(localized: "Bun 未就绪"))
        XCTAssertNil(RoutingFormat.failLabel("unknown_code"))
        XCTAssertEqual(RoutingFormat.statusText(route), "503 · \(String(localized: "Bun 未就绪"))")
        XCTAssertTrue(RoutingFormat.decisionCaption(for: route).contains("Bun"))
    }

    func testUpstream7771To7899ParityFields() throws {
        // 590388a / 6f03ab3 / 4aa7852 / 254fe28: GroupDTO.ruleOnly decoding & preservation on reorder/save
        let groupJSON = Data(#"""
        {
          "id": "coder",
          "ref": "group/coder",
          "name": "Coder",
          "members": ["p1/m1", "p2/m2"],
          "ruleOnly": ["p2/m2", "p3/removed"]
        }
        """#.utf8)
        let group = try JSONDecoder().decode(GroupDTO.self, from: groupJSON)
        XCTAssertEqual(group.ruleOnly, ["p2/m2", "p3/removed"])
        let reordered = GroupSaveRequest.reordering(group: group, members: ["p2/m2", "p1/m1"])
        XCTAssertEqual(reordered.ruleOnly, ["p2/m2"])
        let draft = group.draft
        let saved = GroupSaveRequest.saving(draft: draft, editing: group, from: group.id)
        XCTAssertEqual(saved.ruleOnly, ["p2/m2"])

        // ca30f89: provider.InUse / Used with `in` path & UnremovedProviderDTO.used
        let unremovedJSON = Data(#"""
        {
          "id": "openai",
          "error": "OpenAI is used by Settings › Models › Image recognition",
          "used": [
            {
              "id": "openai",
              "name": "OpenAI",
              "places": [
                {"label": "Image recognition", "in": ["Settings", "Models"]},
                {"agent": "Codex", "label": "small-model stand-in", "in": ["Agents"]}
              ]
            }
          ]
        }
        """#.utf8)
        let unremoved = try JSONDecoder().decode(UnremovedProviderDTO.self, from: unremovedJSON)
        XCTAssertEqual(unremoved.used?.count, 1)
        XCTAssertEqual(unremoved.used?.first?.places.first?.inPath, ["Settings", "Models"])
        XCTAssertEqual(unremoved.used?.first?.places.first?.displayText, "Settings › Models › Image recognition")
        XCTAssertEqual(unremoved.used?.first?.places.last?.displayText, "Agents › Codex small-model stand-in")

        // cf580ff / 32465b5 / fc12ea7: SettingsDTO codexSmallModel, videoGen="off", addrEnv
        let settingsJSON = Data(#"""
        {
          "codexSmallModel": "openai/gpt-5-mini",
          "videoGen": "off",
          "onNetwork": true,
          "addrEnv": "0.0.0.0:3426"
        }
        """#.utf8)
        let settings = try JSONDecoder().decode(SettingsDTO.self, from: settingsJSON)
        XCTAssertEqual(settings.codexSmallModel, "openai/gpt-5-mini")
        XCTAssertEqual(settings.videoGen, "off")
        XCTAssertEqual(settings.onNetwork, true)
        XCTAssertEqual(settings.addrEnv, "0.0.0.0:3426")

        // a220b4f: DavSyncStatusDTO usageDays
        let syncJSON = Data(#"{"on": true, "usage": true, "usageDays": 365}"#.utf8)
        let sync = try JSONDecoder().decode(DavSyncStatusDTO.self, from: syncJSON)
        XCTAssertEqual(sync.usageDays, 365)

        // 9f97cf3: AgentDTO.menuLive & FieldDTO.wire (Pi Roam)
        let agentJSON = Data(#"""
        {
          "id": "pi-roam",
          "name": "Pi Roam",
          "icon": "pi-roam",
          "menu": true,
          "menuLive": true,
          "fields": [{"key": "wire", "label": "Magpie", "value": "on", "wire": true}]
        }
        """#.utf8)
        let agent = try JSONDecoder().decode(AgentDTO.self, from: agentJSON)
        XCTAssertEqual(agent.menuLive, true)
        XCTAssertEqual(agent.fields.first?.wire, true)

        // 146807e: QuotaItemDTO sharedBalance, maybeShared, creditsPool
        let quotaJSON = Data(#"""
        {
          "provider": "relay",
          "name": "Relay Key 2",
          "balance": "$12.50",
          "sharedBalance": "Relay Key 1",
          "maybeShared": true,
          "creditsPool": "Team Workspace"
        }
        """#.utf8)
        let quota = try JSONDecoder().decode(QuotaItemDTO.self, from: quotaJSON)
        XCTAssertEqual(quota.sharedBalance, "Relay Key 1")
        XCTAssertEqual(quota.maybeShared, true)
        XCTAssertEqual(quota.creditsPool, "Team Workspace")

        // 0d4b8dd: Xingchi plugin ban risk detection
        let xingchiByName = PluginListingDTO(packageName: "magpie-plugin-xingchi-api", name: "Xingchi")
        XCTAssertNotNil(xingchiByName.effectiveRiskNote)
        let xingchiKnown = PluginListingDTO(packageName: "magpie-plugin-freemodel", name: "FreeModel")
        XCTAssertNotNil(xingchiKnown.effectiveRiskNote)
        let normalPlugin = PluginListingDTO(packageName: "magpie-plugin-example", name: "Example")
        XCTAssertNil(normalPlugin.effectiveRiskNote)
    }

    func testUpstream7900To7940ParityFields() throws {
        // f307eba: SettingsDTO.codexAsyncAt (agent.CodexAsyncPoints)
        let settingsJSON = Data(#"""
        {
          "codexAsyncCompact": true,
          "codexAsyncAt": {
            "model": "relay/big",
            "async": 650000,
            "normal": 272000,
            "late": true,
            "use": 19,
            "small": 272000,
            "smallAt": 51680,
            "own": "features.async_compaction"
          }
        }
        """#.utf8)
        let settings = try JSONDecoder().decode(SettingsDTO.self, from: settingsJSON)
        let points = try XCTUnwrap(settings.codexAsyncAt)
        XCTAssertEqual(points.model, "relay/big")
        XCTAssertEqual(points.async, 650000)
        XCTAssertEqual(points.normal, 272000)
        XCTAssertEqual(points.late, true)
        XCTAssertEqual(points.use, 19)
        XCTAssertEqual(points.small, 272000)
        XCTAssertEqual(points.smallAt, 51680)
        XCTAssertEqual(points.own, "features.async_compaction")

        // 61e01fa: ProviderDTO.switchNext
        let providerJSON = Data(#"""
        {
          "id": "codex",
          "name": "Codex",
          "switchOnly": true,
          "autoSwitch": true,
          "switchNext": "soonest"
        }
        """#.utf8)
        let provider = try JSONDecoder().decode(ProviderDTO.self, from: providerJSON)
        XCTAssertEqual(provider.switchOnly, true)
        XCTAssertEqual(provider.autoSwitch, true)
        XCTAssertEqual(provider.switchNext, "soonest")

        // fd6da31: PluginEntryDTO.safeFrom
        let pluginJSON = Data(#"""
        {
          "spec": "@magpie-community/opencode-agy-tui-auth",
          "name": "agy-tui",
          "version": "1.2.0",
          "safeFrom": "1.2.3",
          "error": "Update required"
        }
        """#.utf8)
        let plugin = try JSONDecoder().decode(PluginEntryDTO.self, from: pluginJSON)
        XCTAssertEqual(plugin.safeFrom, "1.2.3")
        XCTAssertEqual(plugin.error, "Update required")

        // 9b309b5: BuiltinPluginDTO.optional & about
        let builtinJSON = Data(#"""
        {
          "id": "skydive",
          "name": "Skydive",
          "sub": "Task window",
          "about": "Optional desktop task window",
          "optional": true,
          "on": false
        }
        """#.utf8)
        let builtin = try JSONDecoder().decode(BuiltinPluginDTO.self, from: builtinJSON)
        XCTAssertEqual(builtin.optional, true)
        XCTAssertEqual(builtin.about, "Optional desktop task window")
        XCTAssertEqual(builtin.on, false)
    }

    func testDecodeUpstreamV018044Additions() throws {
        // f456da8: SettingsDTO.codexWarmQuiet & claudeWarmQuiet
        let warmJSON = Data(#"""
        {
          "codexWarmQuiet": "01:00-06:00",
          "claudeWarmQuiet": "00:30-05:30"
        }
        """#.utf8)
        let warmSettings = try JSONDecoder().decode(SettingsDTO.self, from: warmJSON)
        XCTAssertEqual(warmSettings.codexWarmQuiet, "01:00-06:00")
        XCTAssertEqual(warmSettings.claudeWarmQuiet, "00:30-05:30")

        // a55393c: GatewayKeyDTO.icon
        let keyJSON = Data(#"""
        {
          "id": "k1",
          "name": "Cursor Work",
          "icon": "cursor",
          "masked": "mp-****abcd"
        }
        """#.utf8)
        let key = try JSONDecoder().decode(GatewayKeyDTO.self, from: keyJSON)
        XCTAssertEqual(key.id, "k1")
        XCTAssertEqual(key.name, "Cursor Work")
        XCTAssertEqual(key.icon, "cursor")

        // 912fd2d: DavSyncStatusDTO.artifactMB
        let syncJSON = Data(#"""
        {
          "on": true,
          "artifacts": true,
          "artifactMB": 512
        }
        """#.utf8)
        let sync = try JSONDecoder().decode(DavSyncStatusDTO.self, from: syncJSON)
        XCTAssertEqual(sync.on, true)
        XCTAssertEqual(sync.artifacts, true)
        XCTAssertEqual(sync.artifactMB, 512)
    }

    func testDecodeUpstreamV018185Additions() throws {
        // Dynamic routing group, exclude blocklist, dynamic lanes, suggestedClassifier
        let groupsJSON = Data(#"""
        {
          "suggestedClassifier": "typesafe/jev",
          "groups": [
            {
              "id": "dyn-main",
              "name": "Dynamic Main",
              "routing": "dynamic",
              "exclude": ["openai/gpt-3.5-*"],
              "dynamic": {
                "goal": "balanced",
                "floor": "workhorse",
                "noEscalate": false,
                "noOffload": true
              },
              "dynamicLanes": {
                "goal": "balanced",
                "total": 9,
                "frontier": { "tier": "frontier", "model": "anthropic/claude-opus-4-6", "count": 2, "health": 0.99 },
                "workhorse": { "tier": "workhorse", "model": "openai/gpt-5.4", "count": 4, "health": 0.97 },
                "fast": { "tier": "fast", "model": "google/gemini-2.5-flash", "count": 3, "health": 0.98 }
              }
            }
          ]
        }
        """#.utf8)
        let groupsResp = try JSONDecoder().decode(GroupsResponseDTO.self, from: groupsJSON)
        XCTAssertEqual(groupsResp.suggestedClassifier, "typesafe/jev")
        let dynGroup = try XCTUnwrap(groupsResp.groups.first)
        XCTAssertEqual(dynGroup.routing, "dynamic")
        XCTAssertEqual(dynGroup.exclude, ["openai/gpt-3.5-*"])
        XCTAssertEqual(dynGroup.dynamic?.floor, "workhorse")
        XCTAssertEqual(dynGroup.dynamic?.noOffload, true)
        XCTAssertEqual(dynGroup.dynamicLanes?.total, 9)
        XCTAssertEqual(dynGroup.dynamicLanes?.frontier?.model, "anthropic/claude-opus-4-6")

        // Gateway dynamic decision & sliding-window weighed fields & session-trace response
        let sessionTraceJSON = Data(#"""
        {
          "cut": true,
          "routes": [
            {
              "id": 42,
              "model": "group/dyn-main",
              "dynamic": {
                "goal": "quality",
                "phase": "main",
                "pickedTier": "frontier",
                "pickedModel": "anthropic/claude-opus-4-6",
                "probe": true,
                "top": [
                  { "model": "anthropic/claude-opus-4-6", "tier": "frontier", "total": 0.94, "quality": 0.98 }
                ]
              },
              "order": [
                {
                  "id": "seat-1",
                  "windowFull": 100,
                  "windowMinutes": 180,
                  "windowFree": "2027-01-01T12:00:00Z"
                }
              ]
            }
          ]
        }
        """#.utf8)
        let traceResp = try JSONDecoder().decode(GatewaySessionTraceResponseDTO.self, from: sessionTraceJSON)
        XCTAssertEqual(traceResp.cut, true)
        XCTAssertEqual(traceResp.routes.first?.dynamic?.probe, true)
        XCTAssertEqual(traceResp.routes.first?.dynamic?.top?.first?.total, 0.94)
        XCTAssertEqual(traceResp.routes.first?.order?.first?.windowFull, 100)
        XCTAssertEqual(traceResp.routes.first?.order?.first?.windowMinutes, 180)
        XCTAssertEqual(traceResp.routes.first?.order?.first?.windowFree, "2027-01-01T12:00:00Z")

        // Provider sliding-window limits
        let providerJSON = Data(#"""
        {
          "id": "relay-a",
          "name": "Relay A",
          "windowRequests": 200,
          "windowMinutes": 360
        }
        """#.utf8)
        let provider = try JSONDecoder().decode(ProviderDTO.self, from: providerJSON)
        XCTAssertEqual(provider.windowRequests, 200)
        XCTAssertEqual(provider.windowMinutes, 360)

        var saveReq = ProviderSaveRequest(id: "relay-a", isNew: false)
        saveReq.windowRequests = 120
        saveReq.windowMinutes = 60
        let encodedSave = try JSONEncoder().encode(saveReq)
        let saveObj = try XCTUnwrap(try JSONSerialization.jsonObject(with: encodedSave) as? [String: Any])
        XCTAssertEqual(saveObj["windowRequests"] as? Int, 120)
        XCTAssertEqual(saveObj["windowMinutes"] as? Int, 60)

        // Plugin searches & Library shownTools & skill-repos
        let pluginJSON = Data(#"""
        {
          "spec": "magpie-search-demo",
          "searches": ["demo-search"]
        }
        """#.utf8)
        let plugin = try JSONDecoder().decode(PluginEntryDTO.self, from: pluginJSON)
        XCTAssertEqual(plugin.searches, ["demo-search"])

        let serverJSON = Data(#"""
        {
          "name": "github",
          "transport": "stdio",
          "shownTools": ["search_code", "get_file"]
        }
        """#.utf8)
        let server = try JSONDecoder().decode(LibraryServerDTO.self, from: serverJSON)
        XCTAssertEqual(server.shownTools, ["search_code", "get_file"])

        let reposJSON = Data(#"""
        {
          "items": [
            { "repo": "yetone/magpie-skills", "stars": 1280, "about": "Official skills", "icon": "github" }
          ]
        }
        """#.utf8)
        let repos = try JSONDecoder().decode(LibrarySkillReposResponseDTO.self, from: reposJSON)
        XCTAssertEqual(repos.items.first?.repo, "yetone/magpie-skills")
        XCTAssertEqual(repos.items.first?.stars, 1280)

        // SettingsDTO warmup boolean & string compatibility
        let warmBoolJSON = Data(#"""
        { "codexWarmup": true, "claudeWarmup": false }
        """#.utf8)
        let warmBool = try JSONDecoder().decode(SettingsDTO.self, from: warmBoolJSON)
        XCTAssertEqual(warmBool.codexWarmup, "all")
        XCTAssertEqual(warmBool.claudeWarmup, "")

        let warmStrJSON = Data(#"""
        { "codexWarmup": "week", "claudeWarmup": "all" }
        """#.utf8)
        let warmStr = try JSONDecoder().decode(SettingsDTO.self, from: warmStrJSON)
        XCTAssertEqual(warmStr.codexWarmup, "week")
        XCTAssertEqual(warmStr.claudeWarmup, "all")
    }
}
