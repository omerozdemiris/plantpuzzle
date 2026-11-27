import SwiftUI

/// Rock-solid 3D Book Shelf Carousel (`ScrollView(.horizontal)` + `.scrollTargetBehavior(.viewAligned)` + `.visualEffect`)
/// where 3D hardcover botanical albums stand vertically side by side.
/// Tapping the centered book lifts it forward out of the shelf into a front-facing Page-Curl Magazine modal.
struct CollectionsView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var storeKit: StoreKitManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let onSelectLevel: (FlowerLevel) -> Void
    let onBackToMenu: () -> Void

    @State private var centeredGroupID: String?
    @State private var openedGroup: FlowerGroup?

    private var groups: [FlowerGroup] { FlowerCatalog.groups }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                headerBar

                BatonelaHairline(thickness: 1)

                GeometryReader { geo in
                    shelfStage(in: geo.size)
                }
            }
            .background {
                PaperBackgroundView()
            }
            .blur(radius: openedGroup != nil ? 2.5 : 0)
            .scaleEffect(openedGroup != nil ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.30), value: openedGroup != nil)

            // Front-facing Modal Magazine Book with real Paper-Curl
            if let group = openedGroup {
                Color.black.opacity(0.32)
                    .ignoresSafeArea()
                    .onTapGesture {
                        closeModal()
                    }
                    .transition(.opacity)

                GeometryReader { geo in
                    let isLandscape = geo.size.width > geo.size.height
                    let bookW = isLandscape
                        ? min(geo.size.width * 0.56, geo.size.height * 0.85 * (4.0 / 5.0), 460)
                        : min(geo.size.width * 0.88, 430)
                    let bookH = min(geo.size.height * 0.86, bookW * 1.38)

                    MagazinePageCurlView(
                        group: group,
                        initialPageIndex: initialPageIndex(for: group),
                        progressStore: progressStore,
                        storeKit: storeKit,
                        onPlayLevel: { level in
                            openedGroup = nil
                            onSelectLevel(level)
                        },
                        onUnlockAlbum: { pid in
                            Task {
                                await storeKit.purchase(productID: pid)
                            }
                        },
                        onClose: {
                            closeModal()
                        }
                    )
                    .frame(width: bookW, height: bookH)
                    .clipShape(RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius))
                    .overlay(
                        RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                            .strokeBorder(BatonelaTheme.ink.opacity(0.35), lineWidth: 1)
                    )
                    .overlay(alignment: .leading) {
                        LinearGradient(
                            colors: [Color.black.opacity(0.14), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: 14)
                        .allowsHitTesting(false)
                    }
                    .shadow(color: Color.black.opacity(0.22), radius: 20, x: 0, y: 12)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
                .transition(.scale(scale: 0.72).combined(with: .opacity))
            }
        }
        .onAppear {
            if centeredGroupID == nil {
                if let active = progressStore.currentContinueLevel(purchasedProductIDs: storeKit.purchasedProductIDs) {
                    centeredGroupID = active.groupID
                } else {
                    centeredGroupID = groups.first?.id
                }
            }
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            Button(action: onBackToMenu) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(BatonelaTheme.ink)
                    .frame(width: 44, height: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(progressStore.localized("back_button"))

            Text(progressStore.localized("albums_title"))
                .font(BatonelaTypography.screenTitle)
                .foregroundStyle(BatonelaTheme.ink)

            Spacer()

            Text(progressStore.difficulty.title(for: progressStore.language))
                .font(BatonelaTypography.label)
                .tracking(0.8)
                .textCase(.uppercase)
                .foregroundStyle(BatonelaTheme.inkSoft)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
    }

    // MARK: - Native 3D Vertical Book Shelf

    private func shelfStage(in size: CGSize) -> some View {
        let isLandscape = size.width > size.height
        let cardW = isLandscape
            ? min(size.height * 0.58 * (4.0 / 5.0), 230)
            : min(size.width * 0.56, size.height * 0.54 * (4.0 / 5.0), 270)
        let cardH = cardW * (5.0 / 4.0)
        let sideMargin = max(24, (size.width - cardW) / 2)

        let activeGroup = groups.first(where: { $0.id == centeredGroupID }) ?? groups.first

        return VStack(spacing: 16) {
            Spacer(minLength: 8)

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 22) {
                        ForEach(groups) { group in
                            let isCentered = (centeredGroupID == group.id)
                            albumBookCover(group: group, isCentered: isCentered)
                                .frame(width: cardW, height: cardH)
                                .id(group.id)
                                .visualEffect { content, geometry in
                                    let frame = geometry.frame(in: .scrollView(axis: .horizontal))
                                    let scrollCenter = size.width / 2
                                    let distance = frame.midX - scrollCenter
                                    let normalized = max(-1.5, min(1.5, distance / max(1, cardW + 22)))
                                    let absN = abs(normalized)

                                    return content
                                        .scaleEffect(max(0.78, 1.0 - absN * 0.14))
                                        .rotation3DEffect(
                                            .degrees(Double(-normalized * 26.0)),
                                            axis: (x: 0, y: 1, z: 0),
                                            perspective: 0.45
                                        )
                                        .opacity(max(0.42, 1.0 - absN * 0.28))
                                }
                                .onTapGesture {
                                    if isCentered {
                                        openModal(for: group)
                                    } else {
                                        withAnimation(.easeInOut(duration: 0.36)) {
                                            centeredGroupID = group.id
                                            proxy.scrollTo(group.id, anchor: .center)
                                        }
                                    }
                                }
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.vertical, 24)
                }
                .contentMargins(.horizontal, sideMargin, for: .scrollContent)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $centeredGroupID)
                .onAppear {
                    if let target = centeredGroupID {
                        proxy.scrollTo(target, anchor: .center)
                    }
                }
            }

            if let activeGroup {
                VStack(spacing: 6) {
                    Text(activeGroup.subtitle(for: progressStore.language))
                        .font(BatonelaTypography.body)
                        .foregroundStyle(BatonelaTheme.inkSoft)
                        .multilineTextAlignment(.center)

                    Button {
                        openModal(for: activeGroup)
                    } label: {
                        Text(progressStore.localized("open_album_action"))
                    }
                    .buttonStyle(BatonelaSecondaryButtonStyle(height: 44))
                    .padding(.top, 4)
                }
                .padding(.horizontal, 24)
            }

            Spacer(minLength: 12)
        }
    }

    private func albumBookCover(group: FlowerGroup, isCentered: Bool) -> some View {
        let isUnlocked = progressStore.isGroupUnlocked(group, purchasedProductIDs: storeKit.purchasedProductIDs)
        let isCompleted = progressStore.isGroupCompleted(group)
        let completedInGroup = group.levels.filter { progressStore.completedLevelIDs.contains($0.id) }.count
        let coverLevel = group.levels.first

        return ZStack {
            RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                .fill(BatonelaTheme.paperDeep)

            if let coverLevel, let uiImage = ArtworkLoader.image(for: coverLevel) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .clipped()
                    .saturation(isUnlocked ? 1.0 : 0.25)
                    .opacity(isUnlocked ? 1.0 : 0.42)
            } else {
                Image("SplashFlower")
                    .resizable()
                    .scaledToFit()
                    .padding(32)
                    .opacity(isUnlocked ? 0.45 : 0.18)
            }

            // Book spine edge on left
            HStack(spacing: 0) {
                LinearGradient(
                    colors: [Color.black.opacity(0.20), Color.white.opacity(0.14), .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 11)
                Spacer()
            }

            VStack {
                HStack {
                    Text(String(format: "%02d", group.order + 1))
                        .font(BatonelaTypography.label)
                        .tracking(0.8)
                        .foregroundStyle(BatonelaTheme.ink.opacity(isUnlocked ? 0.82 : 0.55))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(BatonelaTheme.paper.opacity(0.86))

                    Spacer()

                    if !isUnlocked {
                        Image(systemName: "lock")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(BatonelaTheme.inkSoft)
                            .padding(5)
                            .background(BatonelaTheme.paper.opacity(0.86))
                    } else if isCompleted {
                        Rectangle()
                            .fill(BatonelaTheme.sageDeep)
                            .frame(width: 14, height: 2)
                            .padding(5)
                            .background(BatonelaTheme.paper.opacity(0.86))
                    }
                }
                .padding(10)

                Spacer()

                VStack(alignment: .leading, spacing: 3) {
                    Text(group.title(for: progressStore.language))
                        .font(BatonelaTypography.levelTitle)
                        .foregroundStyle(BatonelaTheme.ink.opacity(isUnlocked ? 1.0 : 0.70))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text("\(completedInGroup) / \(group.levels.count)")
                        .font(BatonelaTypography.label)
                        .tracking(0.6)
                        .foregroundStyle(BatonelaTheme.inkSoft)
                        .monospacedDigit()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(BatonelaTheme.paper.opacity(isUnlocked ? 0.92 : 0.80))
                .overlay(alignment: .top) {
                    BatonelaHairline(thickness: 0.75)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                .strokeBorder(
                    isCentered ? BatonelaTheme.ink.opacity(0.55) : BatonelaTheme.hairline,
                    lineWidth: isCentered ? 1.1 : 0.75
                )
        )
        .shadow(
            color: Color.black.opacity(isCentered ? 0.14 : 0.06),
            radius: isCentered ? 12 : 5,
            x: 0,
            y: isCentered ? 6 : 2
        )
    }

    // MARK: - Helpers

    private func initialPageIndex(for group: FlowerGroup) -> Int {
        if let firstIncomplete = group.levels.firstIndex(where: { !progressStore.completedLevelIDs.contains($0.id) }) {
            return firstIncomplete
        }
        return 0
    }

    private func openModal(for group: FlowerGroup) {
        if reduceMotion {
            openedGroup = group
        } else {
            withAnimation(.spring(response: 0.44, dampingFraction: 0.84)) {
                openedGroup = group
            }
        }
    }

    private func closeModal() {
        if reduceMotion {
            openedGroup = nil
        } else {
            withAnimation(.easeInOut(duration: 0.28)) {
                openedGroup = nil
            }
        }
    }
}
