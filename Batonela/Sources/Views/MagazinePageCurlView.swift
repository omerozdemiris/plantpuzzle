import SwiftUI
import UIKit

/// Hardware-accelerated realistic 3D paper-curl magazine (`UIPageViewController(transitionStyle: .pageCurl)`).
/// Hardened against rapid back-and-forth curl crashes by:
/// 1. Tracking `isTransitioning` via `UIPageViewControllerDelegate` so `setViewControllers` never collides with an active curl.
/// 2. Coordinating the custom right-swipe recognizer so it yields whenever `UIPageViewController`'s native curl gesture is active.
/// 3. Caching `IndexedPageHostingController` instances for the open album so rapid flips reuse views cleanly.
struct MagazinePageCurlView: UIViewControllerRepresentable {
    let group: FlowerGroup
    let initialPageIndex: Int
    let progressStore: ProgressStore
    let storeKit: StoreKitManager
    let onPlayLevel: (FlowerLevel) -> Void
    let onUnlockAlbum: (String) -> Void
    let onClose: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let pageVC = UIPageViewController(
            transitionStyle: .pageCurl,
            navigationOrientation: .horizontal,
            options: [.spineLocation: NSNumber(value: UIPageViewController.SpineLocation.min.rawValue)]
        )
        pageVC.dataSource = context.coordinator
        pageVC.delegate = context.coordinator
        pageVC.view.backgroundColor = UIColor(BatonelaTheme.paper)
        pageVC.isDoubleSided = false

        let clampedIndex = max(0, min(group.levels.count - 1, initialPageIndex))
        let firstVC = context.coordinator.pageController(at: clampedIndex, showCurlHint: true)
        pageVC.setViewControllers([firstVC], direction: .forward, animated: false)

        let rightSwipe = UISwipeGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleSwipeToPrevious(_:))
        )
        rightSwipe.direction = .right
        rightSwipe.cancelsTouchesInView = false
        rightSwipe.delegate = context.coordinator
        pageVC.view.addGestureRecognizer(rightSwipe)

        context.coordinator.pageVC = pageVC
        return pageVC
    }

    func updateUIViewController(_ uiViewController: UIPageViewController, context: Context) {
        context.coordinator.parent = self
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate, UIGestureRecognizerDelegate {
        var parent: MagazinePageCurlView
        weak var pageVC: UIPageViewController?
        private var isTransitioning = false
        private var cachedPages: [Int: IndexedPageHostingController] = [:]

        init(_ parent: MagazinePageCurlView) {
            self.parent = parent
        }

        func pageController(at index: Int, showCurlHint: Bool = false) -> IndexedPageHostingController {
            if let existing = cachedPages[index] {
                return existing
            }
            let level = parent.group.levels[index]
            let view = MagazineSpecimenPage(
                group: parent.group,
                level: level,
                pageIndex: index,
                totalPages: parent.group.levels.count,
                showInitialCurlHint: showCurlHint,
                onPlay: { [weak self] in
                    self?.parent.onPlayLevel(level)
                },
                onUnlockAlbum: { [weak self] pid in
                    self?.parent.onUnlockAlbum(pid)
                },
                onClose: { [weak self] in
                    self?.parent.onClose()
                }
            )
            let host = IndexedPageHostingController(rootView: view, pageIndex: index)
            host.view.backgroundColor = UIColor(BatonelaTheme.paper)
            cachedPages[index] = host
            return host
        }

        // MARK: - UIGestureRecognizerDelegate

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            // Do not fire custom right-swipe simultaneously with UIPageViewController's native pan curl
            return false
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            // Yield to UIPageViewController's built-in pan/curl recognizer if it already claimed the drag
            return otherGestureRecognizer is UIPanGestureRecognizer
        }

        @objc func handleSwipeToPrevious(_ gesture: UISwipeGestureRecognizer) {
            guard !isTransitioning,
                  let pageVC,
                  let current = pageVC.viewControllers?.first as? IndexedPageHostingController,
                  current.pageIndex > 0 else {
                return
            }
            isTransitioning = true
            let prevVC = pageController(at: current.pageIndex - 1)
            pageVC.setViewControllers([prevVC], direction: .reverse, animated: true) { [weak self] _ in
                self?.isTransitioning = false
            }
        }

        // MARK: - UIPageViewControllerDelegate

        func pageViewController(_ pageViewController: UIPageViewController, willTransitionTo pendingViewControllers: [UIViewController]) {
            isTransitioning = true
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController],
            transitionCompleted completed: Bool
        ) {
            isTransitioning = false
        }

        // MARK: - UIPageViewControllerDataSource

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerBefore viewController: UIViewController
        ) -> UIViewController? {
            guard let indexed = viewController as? IndexedPageHostingController,
                  indexed.pageIndex > 0 else {
                return nil
            }
            return pageController(at: indexed.pageIndex - 1)
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerAfter viewController: UIViewController
        ) -> UIViewController? {
            guard let indexed = viewController as? IndexedPageHostingController,
                  indexed.pageIndex + 1 < parent.group.levels.count else {
                return nil
            }
            return pageController(at: indexed.pageIndex + 1)
        }
    }
}

final class IndexedPageHostingController: UIHostingController<MagazineSpecimenPage> {
    let pageIndex: Int

    init(rootView: MagazineSpecimenPage, pageIndex: Int) {
        self.pageIndex = pageIndex
        super.init(rootView: rootView)
    }

    @MainActor @preconcurrency required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// Individual botanical catalog magazine page with an automatic top-right corner curl hint 1s after opening.
struct MagazineSpecimenPage: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var storeKit: StoreKitManager

    let group: FlowerGroup
    let level: FlowerLevel
    let pageIndex: Int
    let totalPages: Int
    let showInitialCurlHint: Bool
    let onPlay: () -> Void
    let onUnlockAlbum: (String) -> Void
    let onClose: () -> Void

    @State private var curlProgress: CGFloat = 0

    var body: some View {
        let groupUnlocked = progressStore.isGroupUnlocked(group, purchasedProductIDs: storeKit.purchasedProductIDs)
        let isCompleted = progressStore.completedLevelIDs.contains(level.id)
        let isUnlocked = groupUnlocked && progressStore.isLevelUnlocked(
            level,
            purchasedProductIDs: storeKit.purchasedProductIDs
        )
        let dims = level.gridDimensions(for: progressStore.difficulty)

        ZStack(alignment: .topTrailing) {
            PaperBackgroundView()

            VStack(spacing: 0) {
                // Magazine top running header
                HStack(alignment: .center) {
                    Text(group.title(for: progressStore.language).uppercased(with: Locale(identifier: progressStore.language.rawValue)))
                        .font(BatonelaTypography.label)
                        .tracking(0.8)
                        .foregroundStyle(BatonelaTheme.inkSoft)
                        .lineLimit(1)

                    Spacer()

                    Text(String(format: "%02d / %02d", pageIndex + 1, totalPages))
                        .font(BatonelaTypography.label)
                        .tracking(0.8)
                        .foregroundStyle(BatonelaTheme.inkSoft)
                        .monospacedDigit()

                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(BatonelaTheme.ink)
                            .frame(width: 36, height: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 6)

                BatonelaHairline(thickness: 0.75)
                    .padding(.horizontal, 18)

                Spacer(minLength: 10)

                // 4:5 Watercolor Specimen Plate
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                        .fill(BatonelaTheme.paperDeep)

                    if let uiImage = ArtworkLoader.image(for: level) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .aspectRatio(4.0 / 5.0, contentMode: .fit)
                            .clipped()
                            .saturation(isUnlocked ? 1.0 : 0.25)
                            .opacity(isUnlocked ? 1.0 : 0.40)
                    } else {
                        Image("SplashFlower")
                            .resizable()
                            .scaledToFit()
                            .padding(32)
                            .opacity(isUnlocked ? 0.45 : 0.18)
                    }

                    if isCompleted {
                        Text(progressStore.localized("completed_badge"))
                            .font(BatonelaTypography.label)
                            .tracking(0.6)
                            .foregroundStyle(BatonelaTheme.paper)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(BatonelaTheme.sageDeep)
                            .padding(.top, 12)
                    }
                }
                .aspectRatio(4.0 / 5.0, contentMode: .fit)
                .frame(maxHeight: 330)
                .clipShape(RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                        .strokeBorder(BatonelaTheme.hairline, lineWidth: 0.75)
                )
                .padding(.horizontal, 28)

                Spacer(minLength: 10)

                // Specimen Plaque Details
                VStack(spacing: 4) {
                    Text(level.title(for: progressStore.language))
                        .font(BatonelaTypography.screenTitle)
                        .foregroundStyle(BatonelaTheme.ink)
                        .lineLimit(1)

                    Text(level.latinName)
                        .font(BatonelaTypography.label)
                        .italic()
                        .foregroundStyle(BatonelaTheme.inkSoft)

                    if isCompleted {
                        HStack(spacing: 6) {
                            Rectangle()
                                .fill(BatonelaTheme.sage)
                                .frame(width: 16, height: 1.5)
                            Text(progressStore.localized("completed_badge"))
                                .font(BatonelaTypography.label)
                                .foregroundStyle(BatonelaTheme.sageDeep)
                        }
                        .padding(.top, 2)
                    } else {
                        Text("\(dims.rows) × \(dims.cols) · \(String(format: progressStore.localized("pieces_format"), dims.rows * dims.cols))")
                            .font(BatonelaTypography.label)
                            .foregroundStyle(BatonelaTheme.inkSoft)
                            .padding(.top, 2)
                    }
                }
                .padding(.horizontal, 20)

                Spacer(minLength: 12)

                // Page Footer Action
                VStack(spacing: 6) {
                    if isUnlocked {
                        Button(action: onPlay) {
                            Text(progressStore.localized("menu_play"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BatonelaPrimaryButtonStyle(fullWidth: true))
                        .frame(maxWidth: 230)
                    } else if !groupUnlocked {
                        Button {
                            onUnlockAlbum(StoreKitManager.unlockAllProductID)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "lock")
                                    .font(.system(size: 12))
                                Text("\(progressStore.localized("unlock_all_arts_title")) · \(storeKit.displayPrice(for: StoreKitManager.unlockAllProductID, language: progressStore.language))")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BatonelaSecondaryButtonStyle(height: 46))
                        .frame(maxWidth: 260)
                        .disabled(storeKit.isPurchasing)
                    } else {
                        HStack(spacing: 6) {
                            Image(systemName: "lock")
                                .font(.system(size: 12))
                            Text(progressStore.localized("locked_badge"))
                                .font(BatonelaTypography.body)
                        }
                        .foregroundStyle(BatonelaTheme.inkSoft)
                        .frame(height: 46)
                    }

                    Text(progressStore.localized("magazine_swipe_hint"))
                        .font(BatonelaTypography.label)
                        .foregroundStyle(BatonelaTheme.inkSoft.opacity(0.65))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }

            if curlProgress > 0.005 {
                TopRightCornerCurlOverlay(progress: curlProgress)
                    .allowsHitTesting(false)
            }
        }
        .task {
            guard showInitialCurlHint else { return }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.75)) {
                curlProgress = 1.0
            }
            try? await Task.sleep(nanoseconds: 900_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.75)) {
                curlProgress = 0.0
            }
        }
    }
}

private struct TopRightCornerCurlOverlay: View {
    let progress: CGFloat

    var body: some View {
        let foldSize = 54.0 * progress

        ZStack(alignment: .topTrailing) {
            Path { path in
                path.move(to: CGPoint(x: 80 - foldSize, y: 0))
                path.addLine(to: CGPoint(x: 80, y: 0))
                path.addLine(to: CGPoint(x: 80, y: foldSize))
                path.closeSubpath()
            }
            .fill(
                LinearGradient(
                    colors: [BatonelaTheme.paperDeep, BatonelaTheme.ink.opacity(0.18)],
                    startPoint: .topTrailing,
                    endPoint: .bottomLeading
                )
            )

            Path { path in
                path.move(to: CGPoint(x: 80 - foldSize, y: 0))
                path.addLine(to: CGPoint(x: 80, y: foldSize))
                path.addQuadCurve(
                    to: CGPoint(x: 80 - foldSize, y: 0),
                    control: CGPoint(x: 80 - foldSize * 0.92, y: foldSize * 0.92)
                )
            }
            .fill(
                LinearGradient(
                    colors: [BatonelaTheme.ivory, BatonelaTheme.paperDeep],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .shadow(color: Color.black.opacity(0.18 * progress), radius: 5, x: -2, y: 3)
        }
        .frame(width: 80, height: 80)
    }
}
