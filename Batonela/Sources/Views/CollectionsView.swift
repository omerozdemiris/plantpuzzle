import SwiftUI

/// Infinite-loop 3D Album Carousel + Modal Magazine Book opener (`CollectionsView`).
/// Tapping the centered album smoothly lifts it forward into a front-facing modal magazine with real 3D page-curl!
struct CollectionsView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var storeKit: StoreKitManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let onSelectLevel: (FlowerLevel) -> Void
    let onBackToMenu: () -> Void

    @State private var continuousIndex: Double = 0
    @State private var dragStartIndex: Double = 0
    @State private var isDragging = false
    @State private var openedGroup: FlowerGroup?

    private var groups: [FlowerGroup] { FlowerCatalog.groups }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                headerBar

                BatonelaHairline(thickness: 1)

                GeometryReader { geo in
                    carouselStage(in: geo.size)
                }
            }
            .background {
                PaperBackgroundView()
            }
            .blur(radius: openedGroup != nil ? 2.5 : 0)
            .scaleEffect(openedGroup != nil ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.32), value: openedGroup != nil)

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
                    // Subtle left book-spine shadow
                    .overlay(alignment: .leading) {
                        LinearGradient(
                            colors: [Color.black.opacity(0.14), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: 14)
                        .allowsHitTesting(false)
                    }
                    .shadow(color: Color.black.opacity(0.20), radius: 18, x: 0, y: 10)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
                .transition(.scale(scale: 0.72).combined(with: .opacity))
            }
        }
        .onAppear {
            // Focus carousel on the user's current active album
            if let active = progressStore.currentContinueLevel(purchasedProductIDs: storeKit.purchasedProductIDs),
               let idx = groups.firstIndex(where: { $0.id == active.groupID }) {
                continuousIndex = Double(idx)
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

    // MARK: - Infinite 3D Loop Carousel

    private func carouselStage(in size: CGSize) -> some View {
        let isLandscape = size.width > size.height
        let cardW = isLandscape
            ? min(size.height * 0.62 * (4.0 / 5.0), 250)
            : min(size.width * 0.62, size.height * 0.56 * (4.0 / 5.0), 290)
        let cardH = cardW * (5.0 / 4.0)
        let spacing = cardW * 0.74
        let count = groups.count

        let activeWrappedIndex: Int = {
            guard count > 0 else { return 0 }
            let rounded = Int(round(continuousIndex))
            return ((rounded % count) + count) % count
        }()

        return VStack(spacing: 18) {
            Spacer(minLength: 8)

            ZStack {
                ForEach(Array(groups.enumerated()), id: \.element.id) { index, group in
                    let delta = wrappedDelta(for: index, center: continuousIndex, count: count)
                    if abs(delta) <= 3.2 {
                        let absD = abs(delta)
                        let scale = max(0.68, 1.0 - absD * 0.14)
                        let angle = max(-42.0, min(42.0, -delta * 24.0))
                        let xOffset = delta * spacing
                        let opacity = max(0.0, 1.0 - absD * 0.24)
                        let zOrder = 100.0 - absD * 10.0

                        albumBookCover(group: group, isCentered: absD < 0.25)
                            .frame(width: cardW, height: cardH)
                            .scaleEffect(scale)
                            .rotation3DEffect(
                                .degrees(angle),
                                axis: (x: 0, y: 1, z: 0),
                                perspective: 0.45
                            )
                            .offset(x: xOffset)
                            .opacity(opacity)
                            .zIndex(zOrder)
                            .onTapGesture {
                                if absD < 0.3 {
                                    openModal(for: group)
                                } else {
                                    withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
                                        continuousIndex += delta
                                    }
                                }
                            }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: cardH + 24)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 6)
                    .onChanged { value in
                        if !isDragging {
                            isDragging = true
                            dragStartIndex = continuousIndex
                        }
                        let step = Double(value.translation.width / max(120, spacing))
                        continuousIndex = dragStartIndex - step
                    }
                    .onEnded { value in
                        isDragging = false
                        let predictedStep = Double(value.predictedEndTranslation.width / max(120, spacing))
                        let target = round(dragStartIndex - predictedStep)
                        // Limit fling jump to +/- 2 albums for smooth control
                        let clampedTarget = max(round(continuousIndex) - 2, min(round(continuousIndex) + 2, target))
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
                            continuousIndex = clampedTarget
                        }
                    }
            )

            // Active album caption + Open hint
            if count > 0 {
                let activeGroup = groups[activeWrappedIndex]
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
                    colors: [Color.black.opacity(0.18), Color.white.opacity(0.12), .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 10)
                Spacer()
            }

            // Museum cover plaque inside framed album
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

    private func wrappedDelta(for index: Int, center: Double, count: Int) -> Double {
        guard count > 0 else { return 0 }
        let n = Double(count)
        var d = Double(index) - center
        d = d.truncatingRemainder(dividingBy: n)
        if d > n / 2 { d -= n }
        if d < -n / 2 { d += n }
        return d
    }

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
