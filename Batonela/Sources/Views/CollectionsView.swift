import SwiftUI

/// Main museum gallery screen (`design.md` §4, §5, §6, §7, §11):
/// - `paper` (`#FBF8F1`) background, 24pt edge margins, 32pt between sections
/// - Museum-label cards: 4:5 preview on `paper-deep` (2pt corners, 0.35 opacity when locked),
///   uppercase tracking label (`BAHAR ÇİÇEKLERİ · 03`), 22pt Serif Italic title,
///   thin `sage` line + "Tamamlandı" or lock icon
/// - 450ms smooth expansion into Exhibition Hall gameplay (or 350ms crossfade with Reduce Motion)
struct CollectionsView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var audioEngine: StringChordEngine
    @EnvironmentObject private var storeKit: StoreKitManager
    @EnvironmentObject private var gameCenter: GameCenterService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var activeLevel: FlowerLevel?
    @State private var showSettings = false
    @Namespace private var galleryNamespace

    var body: some View {
        ZStack {
            if let level = activeLevel {
                PuzzleGameView(
                    level: level,
                    audioEngine: audioEngine,
                    onSelectNextLevel: { next in
                        transition(duration: 0.35) {
                            activeLevel = next
                        }
                    },
                    onDismiss: {
                        transition(duration: 0.35) {
                            activeLevel = nil
                        }
                    }
                )
                .id(level.id)
                .matchedGeometryEffect(
                    id: reduceMotion ? "static" : level.id,
                    in: galleryNamespace,
                    isSource: false
                )
                .transition(.opacity)
            } else if showSettings {
                SettingsView {
                    transition(duration: 0.35) {
                        showSettings = false
                    }
                }
                .transition(.opacity)
            } else {
                galleryContent
                    .transition(.opacity)
            }
        }
        .background(BatonelaTheme.paper.ignoresSafeArea())
    }

    private var galleryContent: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > 680
            let columnCount = geo.size.width > 1000 ? 4 : (isWide ? 3 : 2)
            let columns = Array(
                repeating: GridItem(.flexible(), spacing: 24, alignment: .top),
                count: columnCount
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    headerBar

                    ForEach(FlowerCatalog.groups) { group in
                        groupExhibitionSection(group: group, columns: columns)
                    }

                    footerLinks
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 24)
            }
            .background(BatonelaTheme.paper)
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(progressStore.localized("app_title"))
                    .font(BatonelaTypography.screenTitle)
                    .foregroundStyle(BatonelaTheme.ink)

                Spacer()

                Button {
                    transition(duration: 0.35) {
                        showSettings = true
                    }
                } label: {
                    Text(progressStore.localized("settings_title"))
                }
                .buttonStyle(BatonelaTextButtonStyle())
            }

            BatonelaHairline(thickness: 1)
        }
    }

    // MARK: - Group Section & Locked Group Button (`design.md` §5 & §7)

    private func groupExhibitionSection(group: FlowerGroup, columns: [GridItem]) -> some View {
        let groupUnlocked = progressStore.isGroupUnlocked(group, purchasedProductIDs: storeKit.purchasedProductIDs)

        return VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .bottom, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(format: "%02d", group.order + 1))
                        .font(BatonelaTypography.label)
                        .tracking(0.8)
                        .foregroundStyle(BatonelaTheme.inkSoft)

                    Text(group.title(for: progressStore.language))
                        .font(BatonelaTypography.screenTitle)
                        .foregroundStyle(BatonelaTheme.ink)

                    Text(group.subtitle(for: progressStore.language))
                        .font(BatonelaTypography.body)
                        .foregroundStyle(BatonelaTheme.inkSoft)
                }

                Spacer()

                if !groupUnlocked, let productID = group.iapProductID {
                    Button {
                        Task {
                            await storeKit.purchase(productID: productID)
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Text("\(progressStore.localized("unlock_now")) · \(storeKit.displayPrice(for: productID, language: progressStore.language))")
                            Image(systemName: "lock")
                                .font(.system(size: 13, weight: .regular))
                        }
                    }
                    .buttonStyle(BatonelaSecondaryButtonStyle(height: 44))
                    .disabled(storeKit.isPurchasing)
                }
            }

            LazyVGrid(columns: columns, spacing: 28) {
                ForEach(Array(group.levels.enumerated()), id: \.element.id) { index, level in
                    museumPlacard(
                        group: group,
                        level: level,
                        numberInGroup: index + 1,
                        groupUnlocked: groupUnlocked
                    )
                }
            }

            BatonelaHairline(thickness: 1)
                .padding(.top, 12)
        }
    }

    // MARK: - Museum Label Card (`design.md` §7 & §11)

    private func museumPlacard(
        group: FlowerGroup,
        level: FlowerLevel,
        numberInGroup: Int,
        groupUnlocked: Bool
    ) -> some View {
        let isCompleted = progressStore.completedLevelIDs.contains(level.id)
        let isUnlocked = groupUnlocked && progressStore.isLevelUnlocked(
            level,
            purchasedProductIDs: storeKit.purchasedProductIDs
        )
        let groupUpper = group.title(for: progressStore.language).uppercased(
            with: Locale(identifier: progressStore.language.rawValue)
        )
        let labelLine = String(format: "%@ · %02d", groupUpper, numberInGroup)
        let flowerTitle = level.title(for: progressStore.language)

        let voiceOverStatus: String = {
            if isCompleted {
                return progressStore.localized("completed_badge")
            } else if !isUnlocked {
                return progressStore.localized("locked_badge")
            } else {
                return String(format: progressStore.localized("pieces_format"), level.totalPieces)
            }
        }()

        return Button {
            guard isUnlocked else { return }
            transition(duration: 0.45) {
                activeLevel = level
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                // 1. 4:5 Flower preview on `paper-deep` with 2pt corners, 0.35 opacity when locked
                ZStack {
                    RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                        .fill(BatonelaTheme.paperDeep)

                    if let uiImage = ArtworkLoader.image(named: level.artworkName) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .aspectRatio(4.0 / 5.0, contentMode: .fit)
                            .clipped()
                            .opacity(isUnlocked ? 1.0 : 0.35)
                    } else {
                        SpecimenPlaceholderPlate(isUnlocked: isUnlocked)
                    }
                }
                .aspectRatio(4.0 / 5.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                        .strokeBorder(BatonelaTheme.hairline, lineWidth: 0.5)
                )
                .matchedGeometryEffect(
                    id: reduceMotion ? "static-\(level.id)" : level.id,
                    in: galleryNamespace,
                    isSource: true
                )

                // 2. Museum label line: `BAHAR ÇİÇEKLERİ · 03`
                Text(labelLine)
                    .font(BatonelaTypography.label)
                    .tracking(0.8)
                    .foregroundStyle(BatonelaTheme.inkSoft)
                    .lineLimit(1)

                // 3. Level name: 22pt Cormorant Garamond / Serif Italic
                Text(flowerTitle)
                    .font(BatonelaTypography.levelTitle)
                    .foregroundStyle(BatonelaTheme.ink)
                    .lineLimit(1)

                // 4. Status indicator (line + text for Completed; lock icon + text for Locked)
                statusRow(isCompleted: isCompleted, isUnlocked: isUnlocked, level: level)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(level.globalIndex), \(flowerTitle), \(voiceOverStatus)")
    }

    @ViewBuilder
    private func statusRow(isCompleted: Bool, isUnlocked: Bool, level: FlowerLevel) -> some View {
        if isCompleted {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(BatonelaTheme.sage)
                    .frame(width: 20, height: 1.5)
                Text(progressStore.localized("completed_badge"))
                    .font(BatonelaTypography.label)
                    .foregroundStyle(BatonelaTheme.sageDeep)
            }
        } else if !isUnlocked {
            HStack(spacing: 6) {
                Image(systemName: "lock")
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(BatonelaTheme.inkSoft)
                Text(progressStore.localized("locked_badge"))
                    .font(BatonelaTypography.label)
                    .foregroundStyle(BatonelaTheme.inkSoft)
            }
        } else {
            Text("\(level.rows) × \(level.cols)")
                .font(BatonelaTypography.label)
                .foregroundStyle(BatonelaTheme.inkSoft)
        }
    }

    // MARK: - Footer Text Links (`design.md` §5)

    private var footerLinks: some View {
        HStack(spacing: 24) {
            Button {
                Task {
                    await storeKit.restorePurchases()
                }
            } label: {
                Text(progressStore.localized("restore_purchases"))
            }
            .buttonStyle(BatonelaTextButtonStyle())

            Button {
                transition(duration: 0.35) {
                    showSettings = true
                }
            } label: {
                Text(progressStore.localized("settings_title"))
            }
            .buttonStyle(BatonelaTextButtonStyle())
        }
        .padding(.bottom, 16)
    }

    private func transition(duration: Double, _ changes: @escaping () -> Void) {
        let effectiveDuration = reduceMotion ? 0.35 : duration
        withAnimation(.easeInOut(duration: effectiveDuration)) {
            changes()
        }
    }
}

/// Minimal botanical herbarium plate shown only if an artwork PNG is still pending generation
private struct SpecimenPlaceholderPlate: View {
    let isUnlocked: Bool

    var body: some View {
        ZStack {
            BatonelaTheme.paperDeep
            Image("SplashFlower")
                .resizable()
                .scaledToFit()
                .padding(28)
                .opacity(isUnlocked ? 0.45 : 0.20)
        }
    }
}
