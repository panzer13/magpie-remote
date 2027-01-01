<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/app-icon-dark.png">
    <img src="MagpieRemote/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" alt="Magpie Remote" width="112" height="112">
  </picture>
</p>

<h1 align="center">Magpie Remote</h1>

<p align="center">
  <strong>English</strong> · <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <strong>A native Apple control center built for <a href="https://github.com/yetone/magpie">yetone/magpie</a></strong><br>
  1:1 with the official web console · iOS 26 / 27 Liquid Glass · pure SwiftUI · zero third-party dependencies
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Swift-6.4-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6.4" />
  <img src="https://img.shields.io/badge/iOS-26.0%2B-000000?style=flat-square&logo=apple&logoColor=white" alt="iOS 26.0+" />
  <img src="https://img.shields.io/badge/iPadOS-26.0%2B-157EFB?style=flat-square&logo=apple&logoColor=white" alt="iPadOS 26.0+" />
  <img src="https://img.shields.io/badge/Dependencies-0-success?style=flat-square" alt="Zero Dependencies" />
  <img src="https://img.shields.io/badge/License-MIT-blue?style=flat-square" alt="MIT License" />
  <img src="https://img.shields.io/github/actions/workflow/status/zxfccmm4/magpie-remote/release.yml?branch=main&style=flat-square&label=Build%20IPA" alt="Build Status" />
</p>

## ✨ Why Magpie Remote

[magpie](https://github.com/yetone/magpie) is a powerful, elegant open-source AI agent gateway and routing middleware. Magpie Remote brings its daily operations to iPhone and iPad: live routing decisions, agent default models, platform quota check-ins, and session transcripts, all from your pocket.

- **Native first** — 100% SwiftUI, no WebView shell; instant launch with native haptic feedback.
- **Modern design** — Apple HIG and iOS 26 / 27 Liquid Glass layered materials, with automatic light/dark and dynamic color adaptation.
- **Smooth and responsive** — `@Observable` unidirectional data flow with layered rendering; long lists stay stable at 120Hz ProMotion.
- **Secure and clean** — zero third-party dependencies; Web Keys and passwords live in the system Keychain, and networking uses native `URLSession`.

## v0.7.5 Highlights

Synced with upstream [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.8045` → `v0.1.8185`** (from `v0.1.8044`, 141 official releases, 303 commits):

- **Dynamic Routing & Model Blocklist (`dynamic` / `exclude`)** — Adds `dynamic` routing mode, `GroupDTO.exclude`, `GroupDynamicConfigDTO`, `GroupDynamicLanesDTO` (live Frontier / Workhorse / Fast leader card in `GroupDetailView`), `GroupsResponseDTO.suggestedClassifier`, `GatewayRouteDTO.dynamic`, and `GET /api/gateway/session-trace`.
- **Per-Key/Account Sliding Window Limits (`windowRequests` / `windowMinutes`)** — Adds sliding-window request caps (up to 7 days) to `ProviderDTO`, `ProviderSaveRequest`, and `ProviderDetailView`, plus `windowFull`, `windowMinutes`, and `windowFree` on `GatewayWeighedDTO`.
- **Library Skill Repos, MCP Tool Pinning & Instruction Take** — Adds `GET /api/library/market/skill-repos` (`LibrarySkillRepoDTO`), `LibraryServerDTO.shownTools` with `POST /api/library/servers/tools-shown`, and `takeInstructions` (`POST /api/library/instructions/save` with `Take`).
- **Plugins, Cloud Sync & Warm-Up Resilience** — Adds `PluginEntryDTO.searches`, optional `all` flag on `POST /api/plugins/remove`, `POST /api/davsync/forget-picks` helper, and boolean/string resilient decoding for `SettingsDTO.codexWarmup` and `claudeWarmup`.

## v0.7.4 Highlights

Synced with upstream [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.7941` → `v0.1.8044`** (from `v0.1.7940`, 100 official releases `v0.1.7941`–`v0.1.8041` + 3 tags `v0.1.8042`–`v0.1.8044`, 155 commits):

- **Gateway Key Icons (`icon-key`)** — Adds `GatewayKeyDTO.icon`, renders custom icons ahead of key names, and adds `GatewayViewModel.setIcon` (`POST /api/caller-keys/icon-key`).
- **Artifacts Sync Page Size Limit (`artifactMB`)** — Adds `DavSyncStatusDTO.artifactMB` and a picker (`32 MB` / `128 MB` / `512 MB` / `1 GB`) backed by `POST /api/davsync/page-size` in Cloud Sync settings.
- **Warm-Up Quiet Hours (`codexWarmQuiet` / `claudeWarmQuiet`)** — Adds `codexWarmQuiet` and `claudeWarmQuiet` fields to `SettingsDTO` for Codex and Claude Code warm-up-on-reset quiet hours.
- **Langfuse Cloud Japan Region** — Adds quick-select presets for `EU`, `US`, and `Japan` (`https://jp.cloud.langfuse.com/api/public/otel`) in OTLP settings.
- **Lighter Usage & Ledger Payloads** — Sends `sessions=0` on `/api/usage` overview requests and `chart=0` on `/api/usage/requests` pagination fetches to reduce response size.

## v0.7.3 Highlights

Synced with upstream [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.7900` → `v0.1.7940`** (from `v0.1.7899`, 39 releases / 113 commits):

- **Codex Compaction Points (`codexAsyncAt`)** — Adds `CodexAsyncPointsDTO` and `SettingsDTO.codexAsyncAt` for background vs. normal compaction thresholds, recommended percentage, and config override source.
- **Account Switch Order (`switchNext`)** — Adds `ProviderDTO.switchNext` and `POST /api/provider/switchnext` picker (`List order` / `Resets soonest`) for Codex and Claude under Only-switch mode.
- **Plugin Vulnerability Notice (`safeFrom`)** — Adds `PluginEntryDTO.safeFrom` and displays an amber update warning banner on plugin details when magpie pauses traffic to an unsafe version.
- **Optional Built-In Plugins (`optional` / `about`)** — Adds `optional` and `about` fields to `BuiltinPluginDTO` to match optional built-ins such as Skydive.

## v0.7.2 Highlights

Synced with upstream [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.7771` → `v0.1.7899`** (on top of `v0.7.1`, which already included `v0.1.7754`–`v0.1.7770`):

- **Routing Groups (`ruleOnly`)** — Decodes `GroupDTO.ruleOnly` and preserves it across member reordering and group edits (`GroupSaveRequest`).
- **Structured In-Use Refusals (`used`)** — Parses `used` (and legacy `why`) error envelopes in `MagpieAPIClient`, decodes `UnremovedProviderDTO.used`, and displays `JobPick.in` breadcrumb paths (`Settings › Models › ...`).
- **Codex Small-Model Stand-In & Video Off** — Adds `SettingsDTO.codexSmallModel` with `POST /api/settings/codex-small` picker in Settings, and validates independent `videoGen = "off"` decoding.
- **Cloud Sync Usage Retention** — Adds `DavSyncStatusDTO.usageDays` and `POST /api/davsync/usage-days` selector (`90 days` / `1 year` / `All`) in Cloud Sync settings.
- **Agents, Quotas, `MAGPIE_ADDR` & Plugin Risk** — Adds `AgentDTO.menuLive` and `FieldDTO.wire` (for Pi Roam), `QuotaItemDTO.sharedBalance` / `maybeShared` / `creditsPool`, `SettingsDTO.addrEnv`, and Xingchi ban-risk detection in `PluginListingDTO`.

## v0.7.0 Highlights

Synced with upstream [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.7753`** (from `v0.1.7217`; `v0.7.1` subsequently synced `v0.1.7754`–`v0.1.7770`):

- **iPhone Compact Shell Fix (#9)** — Refactored `MagpieCompactShellController` to host live page containers directly inside `UITabBarController` (preserving SwiftUI hosting instances across pin/overflow changes), resolving overlap between `.searchable` bars and the floating Liquid Glass `UITabBar`.
- **Group Sharing, Conflict Guard & Weights** — Added share management tokens, auto-update toggle, overwrite-from-local (`over`), `GroupInUse` deletion conflict parsing, `weightTenths` with empty-map stripping (`weights` / `weightTenths`), and rich import overwrite previews (`serves`/`of`, `models`, `unnamed`, `was → to`).
- **Library Safety, Found Plugins & LAN Artifacts** — Added confirmation retry (`seen`) when skill or Claude plugin installs return security warnings, native installed plugin scans (`GET /api/library/check/found-plugins`), stale summary-model cleanup in Bili settings, and Artifact LAN sharing toggles with copyable URLs.
- **Sessions, Usage & Quota Controls** — Added cross-computer session labels (create/toggle) and dropped unused `effort` queries on session management; added `computer` (`remotes`) and `label` filters plus direct page jump in the usage ledger; added `claudeReads`, `cardColumns`, `checkinAlertOff`, and `credits` line toggle in Settings.
- **Providers, Gateway, Routing & Sync** — Upgraded provider listing to 3 states (`all` / `hideGrouped` / `only through groups`); added Gateway key `USAGE` sharing permission (`usage-key`); surfaced `sessionsFull` / `sessionsFree` and `Persistent` route indicators; added cloud sync toggles for redacted `sessionTitles` and `artifacts` plus `pluginsStay` notice.
- **Baseline Parity (`v0.1.7217 → v0.1.7577`)** — Includes `servedCheck` `Int`/`Bool` compatibility, `DavSyncStatusDTO.notice` object decoding, `POST /api/backup/look` plugin confirmation flow, 3-state provider cooldowns, `onlyAgents`, `Keep pace`, xAI `unrest`, per-key effort/Skydive quotas, cross-agent `All` sessions, custom sync `User-Agent`, and plugin ban-risk badges.

## v0.6.0 Highlights

Synced with upstream [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.7217`** (from `v0.1.6760`):

- **Fractional Weights & Provider Controls** — Upgraded `accountWeights` / `weight` to `Double` (0.1 precision, preventing decode failures), and added `streamOnly`, `replayReasoning`, `balanceEvery`, and OpenAI `decisions` endpoint support.
- **Privacy, Masking & Per-Agent Overrides** — Added global masking master switch (`maskingOff`), `redactNewGroups`, `codexDaybreak`, NFS/SMB `netfs` warning banner, per-agent masking policy (`POST /api/settings/agent-redact`), and `/api/masking/seen` allowlist filtering.
- **Plugin Security** — Prominent GHSA malware blocking banner with advisory link (`plugin.Malware`) and one-tap **Keep** action (`batch-keep`) on idle plugin notices.
- **Artifacts Phase 12 & Share ACL** — Item metadata (`icon`, `folder`, `pinned`, `archived`), DB/asset storage stats & clearing, duplicate, new artifact creation, import from share link, self-hosted share site setup, and full share access ACL / invite links / request approvals.
- **Routing, Library & Icons** — Added Remote magpie `remote-route` & `remote-plan` helpers, Gateway `unticked` badges, Library found skill/server security checks & instruction preview, plus `delta`, `magnitude`, `packyapi`, and `strata` vector icons.

## v0.5.0 Highlights

Synced with upstream [yetone/magpie](https://github.com/yetone/magpie) **`v0.1.6760`** (from `v0.1.6236`):

- **Privacy & Security** — Image text redaction toggles, local PP-OCR reader management (`/api/image-reader`), strict image blocking, global plugin/skill security check toggle, privacy plugin rule groups, and server-side word/allowlist export.
- **Usage & Spend Caps** — Year in Review recap sheet (`/api/usage/recap`), API key & provider spend cap cards (`/api/usage/spendcaps`), "include local agent sessions" toggle (`via=all`), Fast/Ultrafast lightning bolts on ledger rows, and upstream status/effort/type details.
- **Providers & Served Verification** — 7-day served-model stats and active probes (`/api/served/stats`, `/api/served/check`), no-queue overflow, image long-edge cap, rate-limit rest cap, retry rules (`retryCount` / `retryCodes` / `passCodes` / `keepHeldAfter`), and Claude Code download controls.
- **Agents, Sessions & Gateway** — Remote Agents & live CLI update status (`/api/agents/remote`, `/api/agents/cli/running`), agent website & localized description, paginated session management (500/page) with user-input-only search, gateway key usage visibility toggle, and `LIBRARY` / `NO QUEUE` badges.
- **Diagnostics, Icons & Localization** — Server RAM & Go heap breakdown (`/api/ram`), new `deeptutor-color` and `nextai-translator` vector icons, full German (`de`) app localization, and Korean (`ko`) / German (`de`) server language options.

## 💎 Core Features

| Module | Highlights | Native implementation |
| :--- | :--- | :--- |
| **🤖 Agents** | Manage Claude Code, Codex, Gemini, remote agents, and live CLI updates; multiple Profiles; model toggles and drag-to-reorder. | Native `NavigationSplitView` and customizable cards; changes apply instantly. |
| **🏢 Providers** | 70+ preset vendors; multi-account rotation pools and weights; served-model probes; retry/no-queue/image caps; Vertex AI and interactive sign-in. | Async test-status capsules and served-model verification sheets. |
| **🔀 Groups** | Strategy groups at a glance with online editing; affinity matching, regex pattern checks, multi-level fallback, rule classifiers, and templates. | Drag-to-reorder and native strategy micro-capsules. |
| **📊 Usage** | Real-time token stats, Year in Review recap, spend cap cards, and request ledger with Fast/Ultrafast indicators; one-tap check-ins; context tuning. | Apple Charts vector trends and haptic feedback. |
| **💬 Sessions** | Transcripts of historical interactions; native Markdown highlighting; cross-agent carry; paginated management, user-only search, trash and restore. | Virtualized long lists with one-tap save to the server. |
| **⚡ Routing** | Historical routing trace-back; real-time routing decision stream over long polling. | Animated active cards showing how requests hit and flow across providers. |
| **🔑 Gateway** | Gateway credential management; sliding-window quotas; optional usage-line hiding; `LIBRARY` and `NO QUEUE` permissions. | Native quota progress bars and live reset countdowns. |
| **🛡️ Masking** | Sensitive-entity & image OCR redaction; interactive preview sandbox; intercepted-request audit; word/allowlist export. | Live syntax diff and whitelist markers. |
| **📚 Library** | One-stop Skills and MCP server management; reconnect & 30-day unused cleanup; safety scans; skill diffs; built-in marketplaces and memory store. | Card-based marketplace with one-tap installation and auto-discovery. |
| **🧩 Plugins** | Community plugin center (incl. privacy model plugins), security scans, ban-risk & idle notices, NPM mirror switching, and option configuration. | Native forms and multi-source search. |
| **⚙️ Settings** | Adaptive appearance, 6 languages (`zh-Hans` / `zh-Hant` / `en` / `ja` / `ko` / `de`), tunnels/localKey, retry rules, RAM diagnostics, backup, and OTLP. | System-level grouped style that matches iOS Settings. |

## 🚀 Quick Start

### 1. Start the magpie server

Make sure [magpie](https://github.com/yetone/magpie) is deployed and running:

```bash
# Set a fixed Web Key and start the web service (LAN or public access)
export MAGPIE_WEB_KEY="your-custom-web-key"
magpie web --addr 0.0.0.0:3426 --lan --no-open
```

### 2. Install Magpie Remote

- **GitHub Releases (recommended)** — After a new version is published, GitHub Actions builds `MagpieRemote.ipa`. Download it from the [latest Release](../../releases/latest) and sideload it with **TrollStore**, **AltStore**, or **SideStore**.
- **AltStore / SideStore source** — Add `https://github.com/zxfccmm4/magpie-remote/releases/latest/download/altstore-source.json` as a source to get update notifications and one-tap updates.
- **Build locally** — Follow "Build from source" below to deploy to a device or simulator with Xcode.

### 3. Connect your instance

1. Open Magpie Remote.
2. Tap "Add Connection", then enter a name, server address (e.g. `http://192.168.1.100:3426` or your domain), and `MAGPIE_WEB_KEY`.
3. Tap "Connect"; the client performs a secure handshake and syncs the server state.

## 🛠️ Build from Source

The project is declaratively managed by [XcodeGen](https://github.com/yonaskolb/XcodeGen); `project.yml` is the single source of truth. Regenerate the project after adding or removing files.

| Environment | Requirements |
| :--- | :--- |
| macOS | Sequoia 15.6+ (Xcode 26.0–26.3) or Tahoe 26.2+ (Xcode 26.4+) |
| Xcode | 26.0+ (iOS 26 SDK; CI validates with 26.6, 27.x also works) |
| XcodeGen | `brew install xcodegen` |

```bash
# 1. Generate the Xcode project
xcodegen generate

# 2. Build for the simulator
xcodebuild -project MagpieRemote.xcodeproj \
  -scheme MagpieRemote \
  -destination 'generic/platform=iOS Simulator' \
  build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=""

# 3. Run unit tests
xcodebuild -project MagpieRemote.xcodeproj \
  -scheme MagpieRemote \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' \
  test \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=""
```

## 📦 Automated Builds and Releases

CI/CD is defined in [`.github/workflows/release.yml`](.github/workflows/release.yml):

- **Triggers** — every push to `main`, push a `v*` tag, publish a Release, or run the workflow manually.
- **Version** — main pushes automatically bump the patch version from the latest `v*` tag; tag pushes and manual runs can set an exact version.
- **Build** — On a `macos-26` runner, Xcode 26 creates an unsigned archive, exports `MagpieRemote.ipa`, and generates a SHA256 checksum.
- **Release** — every successful run creates or updates a GitHub Release with commit-based release notes, `MagpieRemote.ipa`, its SHA256 checksum, and `altstore-source.json` (AltStore / SideStore source keeping the latest 10 versions).

## 🤝 Contributing

Want to customize themes, add gateway analytics charts, or support more agent protocols? Read the [development guide](DEVELOPMENT.md) and the [AI agent collaboration guide](AGENTS.md).

## 📄 License

Released under the [MIT License](https://opensource.org/license/mit). Free for personal and commercial use, modification, and distribution.

With thanks to [yetone/magpie](https://github.com/yetone/magpie) for the excellent AI gateway foundation.
