import SwiftUI
import UIKit

/// Hardware-accelerated realistic 3D paper-curl magazine (`UIPageViewController(transitionStyle: .pageCurl)`).
/// Pages bend, curl around the left book spine, show translucent reverse paper, and cast dynamic shadows.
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
        let firstVC = context.coordinator.pageController(at: clampedIndex)
        pageVC.setViewControllers([firstVC], direction: .forward, animated: false)
        return pageVC
    }

    func updateUIViewController(_ uiViewController: UIPageViewController, context: Context) {
        context.coordinator.parent = self
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: MagazinePageCurlView

        init(_ parent: MagazinePageCurlView) {
            self.parent = parent
        }

        func pageController(at index: Int) -> UIHostingController<MagazineSpecimenPage> {
            let level = parent.group.levels[index]
            let view = MagazineSpecimenPage(
                group: parent.group,
                level: level,
                pageIndex: index,
                totalPages: parent.group.levels.count,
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
            return host
        }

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

private final class IndexedPageHostingController: UIHostingController<MagazineSpecimenPage> {
    let pageIndex: Int

    init(rootView: MagazineSpecimenPage, pageIndex: Int) {
        self.pageIndex = pageIndex
        super.init(rootView: rootView)
    }

    @MainActor @preconcurrency required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// Individual botanical catalog magazine page rendered inside the 3D page-curl book.
struct MagazineSpecimenPage: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var storeKit: StoreKitManager

    let group: FlowerGroup
    let level: FlowerLevel
    let pageIndex: Int
    let totalPages: Int
    let onPlay: () -> Void
    let onUnlockAlbum: (String) -> Void
    let onClose: () -> Void

    var body: some View {
        let groupUnlocked = progressStore.isGroupUnlocked(group, purchasedProductIDs: storeKit.purchasedProductIDs)
        let isCompleted = progressStore.completedLevelIDs.contains(level.id)
        let isUnlocked = groupUnlocked && progressStore.isLevelUnlocked(
            level,
            purchasedProductIDs: storeKit.purchasedProductIDs
        )
        let dims = level.gridDimensions(for: progressStore.difficulty)

        ZStack {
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
                ZStack {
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

                // Page Footer Action: Play button (or Unlock Album / Locked notice)
                VStack(spacing: 6) {
                    if isUnlocked {
                        Button(action: onPlay) {
                            Text(progressStore.localized("menu_play"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BatonelaPrimaryButtonStyle(fullWidth: true))
                        .frame(maxWidth: 230)
                    } else if !groupUnlocked, let productID = group.iapProductID, storeKit.isProductAvailable(productID) {
                        Button {
                            onUnlockAlbum(productID)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "lock")
                                    .font(.system(size: 12))
                                Text("\(progressStore.localized("unlock_now")) · \(storeKit.displayPrice(for: productID, language: progressStore.language))")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BatonelaSecondaryButtonStyle(height: 46))
                        .frame(maxWidth: 250)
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

                    // Subtle swipe cue for page curl
                    Text(progressStore.localized("magazine_swipe_hint"))
                        .font(BatonelaTypography.label)
                        .foregroundStyle(BatonelaTheme.inkSoft.opacity(0.65))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
        }
    }
}
