import SwiftData
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// 被动观察底栏触摸并在「更多」区域接管滑选手势；未接管前不拦截原生 `UITabBarController` 点击与拖拽透镜，也不干扰页面内容滚动。
@MainActor
private final class BarTouchObserverGesture: UIGestureRecognizer {
    var onTouchBegan: ((CGPoint) -> Void)?
    var onTouchMoved: ((CGPoint) -> Void)?
    var onTouchEnded: ((CGPoint) -> Void)?
    var onTouchCancelled: (() -> Void)?

    func claimOwnership() {
        if state == .possible {
            state = .began
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        guard touches.count == 1, let touch = touches.first else {
            state = .failed
            return
        }
        onTouchBegan?(touch.location(in: view))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)
        guard let touch = touches.first else { return }
        let pt = touch.location(in: view)
        if state == .began || state == .changed {
            state = .changed
        }
        onTouchMoved?(pt)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesEnded(touches, with: event)
        let pt = touches.first?.location(in: view) ?? .zero
        if state == .began || state == .changed {
            state = .ended
        } else {
            state = .failed
        }
        onTouchEnded?(pt)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesCancelled(touches, with: event)
        if state == .began || state == .changed {
            state = .cancelled
        } else {
            state = .failed
        }
        onTouchCancelled?()
    }
}

/// 承载单个固定槽或「更多」溢出槽页面内容的稳定容器控制器。
/// 每个 `UITab` 独占一个容器实例，切换固定/未固定状态时仅转移子 `UIHostingController`，
/// 避免 UIKit 抛出 `UIViewController cannot be shared between multiple UITab` 崩溃，同时保持页面状态常驻保活。
@MainActor
private final class PageSlotContainerViewController: UIViewController {
    private(set) weak var currentChild: UIViewController?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        if let child = currentChild {
            attach(child)
        }
    }

    override var childForStatusBarStyle: UIViewController? {
        currentChild
    }

    override var childForStatusBarHidden: UIViewController? {
        currentChild
    }

    override var childForHomeIndicatorAutoHidden: UIViewController? {
        currentChild
    }

    func show(_ child: UIViewController) {
        if currentChild === child, (!isViewLoaded || child.parent === self) {
            return
        }
        detachCurrent()
        currentChild = child
        if isViewLoaded {
            attach(child)
        }
        setNeedsStatusBarAppearanceUpdate()
    }

    func clearContent() {
        detachCurrent()
        currentChild = nil
        setNeedsStatusBarAppearanceUpdate()
    }

    private func attach(_ child: UIViewController) {
        if let existingParent = child.parent, existingParent !== self {
            child.willMove(toParent: nil)
            child.viewIfLoaded?.removeFromSuperview()
            child.removeFromParent()
        }
        if child.parent !== self {
            addChild(child)
        }
        child.view.frame = view.bounds
        child.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        if child.view.superview !== view {
            view.addSubview(child.view)
        }
        child.didMove(toParent: self)
    }

    private func detachCurrent() {
        guard let old = currentChild else { return }
        if old.parent === self {
            old.willMove(toParent: nil)
            old.viewIfLoaded?.removeFromSuperview()
            old.removeFromParent()
        } else if old.viewIfLoaded?.superview === view {
            old.viewIfLoaded?.removeFromSuperview()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let child = currentChild, child.viewIfLoaded?.frame != view.bounds {
            child.view.frame = view.bounds
        }
    }
}

/// 包装真原生 iOS 26/27 `UITabBarController`（2–4 个常用固定页 + 「更多」溢出槽），
/// 由 `UITabBarController` 直接托管真实业务页面，让 UIKit/SwiftUI 原生协调安全区、大标题折叠与底部搜索栏；
/// 并在同级顶层叠放 `LiquidTabOverflowMenu` 以支持点击或按住拖向「更多」自动展开连续滑选。
@MainActor
final class MagpieTabBarController: UIViewController, UITabBarControllerDelegate, UIGestureRecognizerDelegate {
    let systemBar = UITabBarController()
    let overflowMenu = LiquidTabOverflowMenu()

    private let moreIdentifier = "magpie.tab.more"
    private let overflowContainer = PageSlotContainerViewController()
    private var pinnedContainers: [AppPage: PageSlotContainerViewController] = [:]

    private var pinnedItems: [AppPage: UITab] = [:]
    private var hostedPageProvider: ((AppPage) -> UIViewController)?
    private lazy var moreTab: UITab = UITab(
        title: String(localized: "更多"),
        image: UIImage(systemName: "ellipsis.circle"),
        identifier: moreIdentifier
    ) { [weak self] _ in
        self?.overflowContainer ?? UIViewController()
    }

    private var currentSelection: AppPage = .agents
    private var currentPinnedTabs: [AppPage] = []
    private var currentUnpinnedTabs: [AppPage] = []

    private var restingPlatterFrame: CGRect?
    private var restingMoreFrame: CGRect?

    // 按住底栏拖到 More 时无缝接管并连续滑选
    private var touchObserver: BarTouchObserverGesture?
    private var trackingPressSession = false
    private var inMoreZone = false
    private var enteredMorePoint: CGPoint?
    private var lastTouchPoint: CGPoint = .zero
    private var dwellTask: Task<Void, Never>?

    var onSelectPage: ((AppPage) -> Void)?
    var onOpenCustomization: (() -> Void)?

    func configurePageProvider(_ provider: @escaping (AppPage) -> UIViewController) {
        hostedPageProvider = provider
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        addChild(systemBar)
        systemBar.view.frame = view.bounds
        systemBar.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        systemBar.view.backgroundColor = .clear
        systemBar.delegate = self
        systemBar.tabBarMinimizeBehavior = .never
        systemBar.tabBar.tintColor = UIColor(MagpieTheme.accent)
        view.addSubview(systemBar.view)
        systemBar.didMove(toParent: self)

        overflowMenu.frame = view.bounds
        overflowMenu.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overflowMenu.onSelect = { [weak self] action in
            guard let self else { return }
            switch action {
            case .page(let page):
                self.onSelectPage?(page)
            case .customize:
                self.onOpenCustomization?()
            }
        }
        overflowMenu.onMorphStateChanged = { [weak self] morphing in
            self?.setNativeBarHidden(morphing)
        }
        overflowMenu.onDismissed = { [weak self] in
            self?.syncSelectedTab()
        }
        view.addSubview(overflowMenu)

        // 挂载在宿主 view 上而非 tabBar 上，保证原生栏隐藏形变期间持续接收触控移动事件。
        let observer = BarTouchObserverGesture(target: nil, action: nil)
        observer.cancelsTouchesInView = false
        observer.delaysTouchesBegan = false
        observer.delaysTouchesEnded = false
        observer.delegate = self
        observer.onTouchBegan = { [weak self] pt in
            self?.handleTouchBegan(at: pt)
        }
        observer.onTouchMoved = { [weak self] pt in
            self?.handleTouchMoved(at: pt)
        }
        observer.onTouchEnded = { [weak self] pt in
            self?.handleTouchEnded(at: pt)
        }
        observer.onTouchCancelled = { [weak self] in
            self?.handleTouchCancelled()
        }
        view.addGestureRecognizer(observer)
        touchObserver = observer
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        systemBar.tabBar.layoutIfNeeded()
        cacheRestingGeometryIfIdle()
    }

    // MARK: - 状态同步

    func apply(
        selection: AppPage,
        pinnedTabs: [AppPage],
        unpinnedTabs: [AppPage]
    ) {
        loadViewIfNeeded()
        currentSelection = selection
        currentUnpinnedTabs = unpinnedTabs

        if pinnedTabs != currentPinnedTabs || systemBar.tabs.isEmpty {
            currentPinnedTabs = pinnedTabs
            rebuildTabs(pinnedTabs: pinnedTabs)
        }

        syncSelectedTab()
        cacheRestingGeometryIfIdle()
    }

    private func syncSelectedTab() {
        if currentPinnedTabs.contains(currentSelection) {
            if let targetVC = hostedPageProvider?(currentSelection) {
                if overflowContainer.currentChild === targetVC {
                    overflowContainer.clearContent()
                }
                pinnedContainer(for: currentSelection).show(targetVC)
            }
            moreTab.title = String(localized: "更多")
            moreTab.image = UIImage(systemName: "ellipsis.circle")
            if let item = pinnedItems[currentSelection], systemBar.selectedTab !== item {
                systemBar.selectedTab = item
            }
        } else {
            if let targetVC = hostedPageProvider?(currentSelection) {
                pinnedContainers[currentSelection]?.clearContent()
                overflowContainer.show(targetVC)
            }
            moreTab.title = currentSelection.shortTitle
            moreTab.image = Self.renderOverflowSlotImage(for: currentSelection)
            if systemBar.selectedTab !== moreTab {
                systemBar.selectedTab = moreTab
            }
        }
    }

    private func pinnedContainer(for page: AppPage) -> PageSlotContainerViewController {
        if let existing = pinnedContainers[page] {
            return existing
        }
        let container = PageSlotContainerViewController()
        pinnedContainers[page] = container
        return container
    }

    private func rebuildTabs(pinnedTabs: [AppPage]) {
        let pinnedSet = Set(pinnedTabs)
        for (page, container) in pinnedContainers where !pinnedSet.contains(page) {
            container.clearContent()
        }

        var tabs: [UITab] = pinnedTabs.map { page in
            let container = pinnedContainer(for: page)
            // 仅对当前选中的固定页立即挂载 SwiftUI 内容，其余固定页待用户切换时按需挂入，
            // 避免启动时一次性构建所有固定页。
            if page == currentSelection, let vc = hostedPageProvider?(page) {
                if overflowContainer.currentChild === vc {
                    overflowContainer.clearContent()
                }
                container.show(vc)
            }
            if let existing = pinnedItems[page] {
                return existing
            }
            let item = UITab(
                title: page.shortTitle,
                image: UIImage(systemName: page.icon),
                identifier: "magpie.tab.\(page.rawValue)"
            ) { [weak container] _ in
                container ?? UIViewController()
            }
            item.accessibilityLabel = page.title
            pinnedItems[page] = item
            return item
        }
        tabs.append(moreTab)
        systemBar.tabs = tabs
    }

    // MARK: - 几何测量

    private func measurePrimaryPlatterFrame() -> CGRect? {
        let rects = liveSlotFrames()
        guard let firstRect = rects.first, let lastRect = rects.last else { return nil }
        let union = rects.reduce(CGRect.null) { $0.union($1) }

        let firstCenter = CGPoint(x: firstRect.midX, y: firstRect.midY)
        let lastCenter = CGPoint(x: lastRect.midX, y: lastRect.midY)
        let maxWidth = view.bounds.width * 0.95

        var best: (frame: CGRect, area: CGFloat)?
        for sub in systemBar.tabBar.subviews {
            guard !sub.isHidden, sub.alpha > 0.01 else { continue }
            let rect = sub.convert(sub.bounds, to: view)
            guard rect.width > 1, rect.height > 1, rect.width < maxWidth,
                  rect.contains(firstCenter), rect.contains(lastCenter) else { continue }
            let area = rect.width * rect.height
            if let current = best {
                if area < current.area {
                    best = (rect, area)
                }
            } else {
                best = (rect, area)
            }
        }
        return best?.frame ?? union.insetBy(dx: -6, dy: -4)
    }

    private func liveSlotFrames() -> [CGRect] {
        var rects: [CGRect] = []
        for page in currentPinnedTabs {
            if let rect = pinnedItems[page]?.frame(in: view), !rect.isEmpty {
                rects.append(rect)
            }
        }
        if let moreRect = moreTab.frame(in: view), !moreRect.isEmpty {
            rects.append(moreRect)
        }
        return rects
    }

    private func moreHitFrame() -> CGRect? {
        if let live = moreTab.frame(in: view), !live.isEmpty {
            return live
        }
        if let restingMoreFrame, !restingMoreFrame.isEmpty {
            return restingMoreFrame
        }
        guard let platter = restingPlatterFrame ?? measurePrimaryPlatterFrame() else { return nil }
        let count = CGFloat(max(1, currentPinnedTabs.count + 1))
        let slotWidth = platter.width / count
        let isRTL = view.effectiveUserInterfaceLayoutDirection == .rightToLeft
        let x = isRTL ? platter.minX : platter.maxX - slotWidth
        return CGRect(x: x, y: platter.minY, width: slotWidth, height: platter.height)
    }

    private func cacheRestingGeometryIfIdle() {
        guard !overflowMenu.isActive else { return }
        if let platter = measurePrimaryPlatterFrame(), !platter.isEmpty {
            restingPlatterFrame = platter
        }
        if let more = moreTab.frame(in: view), !more.isEmpty {
            restingMoreFrame = more
        }
    }

    private func setNativeBarHidden(_ hidden: Bool) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // 只隐藏 tabBar 本身，保持底层真实页面可见，以便溢出菜单玻璃材质正确折射页面内容。
        systemBar.tabBar.layer.opacity = hidden ? 0 : 1
        systemBar.tabBar.isUserInteractionEnabled = !hidden
        CATransaction.commit()
    }

    // MARK: - 打开菜单 & 拖拽滑选

    func presentOverflowMenu(tracking: Bool, at point: CGPoint?) {
        guard !overflowMenu.isActive else { return }
        cacheRestingGeometryIfIdle()

        guard let platter = restingPlatterFrame ?? measurePrimaryPlatterFrame(),
              let more = moreHitFrame() else {
            return
        }

        let anchor = LiquidOverflowAnchor(
            platterFrame: platter,
            moreSlotFrame: more,
            bottomMargin: max(0, view.bounds.height - platter.maxY)
        )

        var menuItems: [LiquidOverflowItem] = currentUnpinnedTabs.map { page in
            LiquidOverflowItem(
                id: page.id,
                title: page.shortTitle,
                icon: page.icon,
                tintColor: UIColor(page.primaryColor),
                isSelected: currentSelection == page,
                action: .page(page)
            )
        }
        menuItems.append(
            LiquidOverflowItem(
                id: "customize",
                title: String(localized: "自定义底栏"),
                icon: "slider.horizontal.3",
                tintColor: UIColor(MagpieTheme.accent),
                isSelected: false,
                action: .customize
            )
        )

        overflowMenu.present(items: menuItems, anchor: anchor, tracking: tracking, initialPoint: point)
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    private func isInsideMoreZone(_ point: CGPoint) -> Bool {
        guard let more = moreHitFrame() else { return false }
        return more.insetBy(dx: -8, dy: -10).contains(point)
    }

    private func armDwell(after seconds: TimeInterval) {
        guard dwellTask == nil, !overflowMenu.isActive else { return }
        dwellTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled,
                  let self,
                  self.trackingPressSession,
                  !self.overflowMenu.isActive else { return }
            let pt = self.lastTouchPoint
            guard self.isInsideMoreZone(pt) else { return }
            self.triggerDragOpen(at: pt)
        }
    }

    private func cancelDwell() {
        dwellTask?.cancel()
        dwellTask = nil
    }

    private func cancelNativeTabBarTracking() {
        func resetRecognizers(in root: UIView) {
            if let recognizers = root.gestureRecognizers {
                for recognizer in recognizers where recognizer !== touchObserver && recognizer.isEnabled {
                    recognizer.isEnabled = false
                    recognizer.isEnabled = true
                }
            }
            for sub in root.subviews {
                resetRecognizers(in: sub)
            }
        }
        // 仅重置 tabBar 子树上的识别器，避免误打断业务页面的 ScrollView 手势。
        resetRecognizers(in: systemBar.tabBar)
    }

    private func triggerDragOpen(at point: CGPoint) {
        cancelDwell()
        touchObserver?.claimOwnership()
        cancelNativeTabBarTracking()
        MagpieHaptics.medium()
        presentOverflowMenu(tracking: true, at: point)
    }

    private func handleTouchBegan(at pt: CGPoint) {
        cacheRestingGeometryIfIdle()
        lastTouchPoint = pt
        let platterHit = (restingPlatterFrame ?? measurePrimaryPlatterFrame())?.insetBy(dx: -8, dy: -8).contains(pt) ?? false
        trackingPressSession = platterHit
        if platterHit && isInsideMoreZone(pt) {
            inMoreZone = true
            enteredMorePoint = pt
            armDwell(after: 0.14)
        } else {
            inMoreZone = false
            enteredMorePoint = nil
        }
    }

    private func handleTouchMoved(at pt: CGPoint) {
        guard trackingPressSession else { return }
        lastTouchPoint = pt

        if overflowMenu.isActive {
            overflowMenu.updateDrag(at: pt)
            return
        }

        if isInsideMoreZone(pt) {
            if !inMoreZone {
                inMoreZone = true
                enteredMorePoint = pt
                armDwell(after: 0.12)
            } else if let entry = enteredMorePoint, (entry.y - pt.y) >= 10 {
                triggerDragOpen(at: pt)
            }
        } else if inMoreZone,
                  let entry = enteredMorePoint,
                  let more = moreHitFrame(),
                  (entry.y - pt.y) >= 10,
                  abs(pt.x - more.midX) <= more.width {
            // 手指已经上拉离开「更多」热区顶边，直接无延迟展开并跟踪滑选
            triggerDragOpen(at: pt)
        } else {
            inMoreZone = false
            enteredMorePoint = nil
            cancelDwell()
        }
    }

    private func handleTouchEnded(at pt: CGPoint) {
        cancelDwell()
        let wasTracking = trackingPressSession
        trackingPressSession = false
        inMoreZone = false
        enteredMorePoint = nil
        if wasTracking && overflowMenu.isActive {
            overflowMenu.endDrag(at: pt)
        }
    }

    private func handleTouchCancelled() {
        cancelDwell()
        let wasTracking = trackingPressSession
        trackingPressSession = false
        inMoreZone = false
        enteredMorePoint = nil
        if wasTracking && overflowMenu.isActive {
            overflowMenu.cancelDrag()
        }
    }

    // MARK: - UITabBarControllerDelegate

    func tabBarController(_ controller: UITabBarController, shouldSelectTab tab: UITab) -> Bool {
        if tab === moreTab {
            cancelDwell()
            if overflowMenu.isActive {
                overflowMenu.dismiss()
            } else {
                MagpieHaptics.light()
                presentOverflowMenu(tracking: false, at: nil)
            }
            return false
        }
        // 在切换动画开始前预挂目标固定页内容，避免首次切换出现一帧空白。
        if let matched = pinnedItems.first(where: { $0.value === tab })?.key,
           let targetVC = hostedPageProvider?(matched) {
            if overflowContainer.currentChild === targetVC {
                overflowContainer.clearContent()
            }
            pinnedContainer(for: matched).show(targetVC)
        }
        return true
    }

    func tabBarController(_ controller: UITabBarController, didSelectTab selected: UITab, previousTab: UITab?) {
        if let matched = pinnedItems.first(where: { $0.value === selected })?.key, matched != currentSelection {
            if let targetVC = hostedPageProvider?(matched) {
                if overflowContainer.currentChild === targetVC {
                    overflowContainer.clearContent()
                }
                pinnedContainer(for: matched).show(targetVC)
            }
            MagpieHaptics.selection()
            onSelectPage?(matched)
        }
    }

    // MARK: - 「更多」回显动态图标绘制

    private static func renderOverflowSlotImage(for page: AppPage) -> UIImage? {
        let size = CGSize(width: 28, height: 22)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let img = renderer.image { _ in
            let mainCfg = UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
            if let mainSym = UIImage(systemName: page.icon, withConfiguration: mainCfg)?.withRenderingMode(.alwaysTemplate) {
                let s = mainSym.size
                mainSym.draw(in: CGRect(x: 1, y: (size.height - s.height) / 2, width: s.width, height: s.height))
            }
            let badgeCfg = UIImage.SymbolConfiguration(pointSize: 8.5, weight: .bold)
            if let badge = UIImage(systemName: "chevron.up.chevron.down", withConfiguration: badgeCfg)?.withRenderingMode(.alwaysTemplate) {
                let b = badge.size
                badge.draw(in: CGRect(x: size.width - b.width - 1, y: (size.height - b.height) / 2, width: b.width, height: b.height), blendMode: .normal, alpha: 0.72)
            }
        }
        return img.withRenderingMode(.alwaysTemplate)
    }
}

/// 紧凑屏（iPhone）原生 `UITabBarController` 壳层控制器：所有页面直接托管在 `UITab` 的专属 `PageSlotContainerViewController` 中，
/// 并通过 `hostedPages` 缓存保活，避免手动同步 `additionalSafeAreaInsets` 与 `.searchable` / 大标题折叠失步。
@MainActor
final class MagpieCompactShellController: UIViewController {
    let barController = MagpieTabBarController()
    private var hostedPages: [AppPage: UIHostingController<AnyView>] = [:]
    private var currentSelection: AppPage = .agents

    private let app: AppModel
    private let modelContainer: ModelContainer
    private var didOpenMoreOnLaunch = false

    init(app: AppModel, modelContainer: ModelContainer) {
        self.app = app
        self.modelContainer = modelContainer
        super.init(nibName: nil, bundle: nil)
        barController.configurePageProvider { [weak self] page in
            guard let self else { return UIViewController() }
            return self.hostedPage(for: page)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        addChild(barController)
        barController.view.frame = view.bounds
        barController.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(barController.view)
        barController.didMove(toParent: self)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if barController.view.frame != view.bounds {
            barController.view.frame = view.bounds
        }
    }

    func update(
        selection: AppPage,
        pinnedTabs: [AppPage],
        unpinnedTabs: [AppPage],
        openMoreOnAppear: Bool
    ) {
        loadViewIfNeeded()
        currentSelection = selection

        barController.apply(
            selection: selection,
            pinnedTabs: pinnedTabs,
            unpinnedTabs: unpinnedTabs
        )

        if openMoreOnAppear && !didOpenMoreOnLaunch {
            didOpenMoreOnLaunch = true
            DispatchQueue.main.async { [weak self] in
                self?.barController.presentOverflowMenu(tracking: false, at: nil)
            }
        }
    }

    private func hostedPage(for page: AppPage) -> UIHostingController<AnyView> {
        if let existing = hostedPages[page] {
            return existing
        }
        let root = AnyView(
            page.destination
                .environment(app)
                .modelContainer(modelContainer)
        )
        let host = UIHostingController(rootView: root)
        host.view.backgroundColor = .clear
        hostedPages[page] = host
        return host
    }
}

/// 将 `MagpieCompactShellController` 桥接到 SwiftUI `MainTabView`。
struct MagpieCompactShellRepresentable: UIViewControllerRepresentable {
    @Binding var selection: AppPage
    let pinnedTabs: [AppPage]
    let unpinnedTabs: [AppPage]
    let app: AppModel
    let modelContainer: ModelContainer
    let openMoreOnAppear: Bool
    let onOpenCustomization: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> MagpieCompactShellController {
        let controller = MagpieCompactShellController(app: app, modelContainer: modelContainer)
        let coordinator = context.coordinator
        controller.barController.onSelectPage = { page in
            coordinator.parent.selection = page
        }
        controller.barController.onOpenCustomization = {
            coordinator.parent.onOpenCustomization()
        }
        controller.update(
            selection: selection,
            pinnedTabs: pinnedTabs,
            unpinnedTabs: unpinnedTabs,
            openMoreOnAppear: openMoreOnAppear
        )
        return controller
    }

    func updateUIViewController(_ uiViewController: MagpieCompactShellController, context: Context) {
        context.coordinator.parent = self
        uiViewController.barController.onSelectPage = { page in
            context.coordinator.parent.selection = page
        }
        uiViewController.barController.onOpenCustomization = {
            context.coordinator.parent.onOpenCustomization()
        }
        uiViewController.update(
            selection: selection,
            pinnedTabs: pinnedTabs,
            unpinnedTabs: unpinnedTabs,
            openMoreOnAppear: openMoreOnAppear
        )
    }

    @MainActor
    final class Coordinator {
        var parent: MagpieCompactShellRepresentable

        init(_ parent: MagpieCompactShellRepresentable) {
            self.parent = parent
        }
    }
}
