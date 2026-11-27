import SwiftUI

/// Inner page for a selected Collection, listing all artworks belonging to that collection.
struct CollectionDetailView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var storeKit: StoreKitManager

    let group: FlowerGroup
    let onSelectLevel: (FlowerLevel) -> Void
    let onBack: () -> Void

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > 680
            let columnCount = geo.size.width > 1020 ? 4 : (isWide ? 3 : 2)
            let columns = Array(
                repeating: GridItem(.flexible(), spacing: 22, alignment: .top),
                count: columnCount
            )

            let groupUnlocked = progressStore.isGroupUnlocked(group, purchasedProductIDs: storeKit.purchasedProductIDs)
            let purchasableProductID: String? = {
                guard !groupUnlocked, let pid = group.iapProductID, storeKit.isProductAvailable(pid) else {
                    return nil
                }
                return pid
            }()

            VStack(spacing: 0) {
                headerBar

                BatonelaHairline(thickness: 1)

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .bottom, spacing: 16) {
                                subtitleHeader
                                Spacer()
                                if let productID = purchasableProductID {
                                    albumUnlockButton(productID: productID)
                                }
                            }

                            VStack(alignment: .leading, spacing: 12) {
                                subtitleHeader
                                if let productID = purchasableProductID {
                                    albumUnlockButton(productID: productID)
                                }
                            }
                        }

                        LazyVGrid(columns: columns, spacing: 24) {
                            ForEach(Array(group.levels.enumerated()), id: \.element.id) { index, level in
                                artworkCard(
                                    level: level,
                                    numberInGroup: index + 1,
                                    groupUnlocked: groupUnlocked
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 24)
                    .frame(maxWidth: 1200)
                    .frame(maxWidth: .infinity)
                }
            }
            .background {
                PaperBackgroundView()
            }
        }
    }

    private var headerBar: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(BatonelaTheme.ink)
                    .frame(width: 44, height: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(progressStore.localized("back_button"))

            Text(group.title(for: progressStore.language))
                .font(BatonelaTypography.screenTitle)
                .foregroundStyle(BatonelaTheme.ink)
                .lineLimit(1)

            Spacer()

            Text(String(format: "%02d", group.order + 1))
                .font(BatonelaTypography.label)
                .tracking(0.8)
                .foregroundStyle(BatonelaTheme.inkSoft)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
        .frame(maxWidth: 1200)
        .frame(maxWidth: .infinity)
    }

    private var subtitleHeader: some View {
        Text(group.subtitle(for: progressStore.language))
            .font(BatonelaTypography.body)
            .foregroundStyle(BatonelaTheme.inkSoft)
    }

    private func albumUnlockButton(productID: String) -> some View {
        Button {
            Task {
                await storeKit.purchase(productID: productID)
            }
        } label: {
            HStack(spacing: 8) {
                Text("\(progressStore.localized("unlock_now")) · \(storeKit.displayPrice(for: productID, language: progressStore.language))")
                Image(systemName: "lock")
                    .font(.system(size: 12, weight: .regular))
            }
        }
        .buttonStyle(BatonelaSecondaryButtonStyle(height: 44))
        .disabled(storeKit.isPurchasing)
    }

    private func artworkCard(level: FlowerLevel, numberInGroup: Int, groupUnlocked: Bool) -> some View {
        let isCompleted = progressStore.completedLevelIDs.contains(level.id)
        let isUnlocked = groupUnlocked && progressStore.isLevelUnlocked(
            level,
            purchasedProductIDs: storeKit.purchasedProductIDs
        )
        let dims = level.gridDimensions(for: progressStore.difficulty)
        let flowerTitle = level.title(for: progressStore.language)

        return Button {
            guard isUnlocked else { return }
            onSelectLevel(level)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                        .fill(BatonelaTheme.paperDeep)

                    if let uiImage = ArtworkLoader.image(for: level) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .aspectRatio(4.0 / 5.0, contentMode: .fit)
                            .clipped()
                            .opacity(isUnlocked ? 1.0 : 0.35)
                    } else {
                        Image("SplashFlower")
                            .resizable()
                            .scaledToFit()
                            .padding(28)
                            .opacity(isUnlocked ? 0.45 : 0.20)
                    }
                }
                .aspectRatio(4.0 / 5.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                        .strokeBorder(BatonelaTheme.hairline, lineWidth: 0.75)
                )

                Text(String(format: "%02d", numberInGroup))
                    .font(BatonelaTypography.label)
                    .tracking(0.8)
                    .foregroundStyle(BatonelaTheme.inkSoft)

                Text(flowerTitle)
                    .font(BatonelaTypography.levelTitle)
                    .foregroundStyle(BatonelaTheme.ink)
                    .lineLimit(1)

                if isCompleted {
                    HStack(spacing: 6) {
                        Rectangle()
                            .fill(BatonelaTheme.sage)
                            .frame(width: 18, height: 1.5)
                        Text(progressStore.localized("completed_badge"))
                            .font(BatonelaTypography.label)
                            .foregroundStyle(BatonelaTheme.sageDeep)
                    }
                } else if !isUnlocked {
                    HStack(spacing: 5) {
                        Image(systemName: "lock")
                            .font(.system(size: 10, weight: .regular))
                            .foregroundStyle(BatonelaTheme.inkSoft)
                        Text(progressStore.localized("locked_badge"))
                            .font(BatonelaTypography.label)
                            .foregroundStyle(BatonelaTheme.inkSoft)
                    }
                } else {
                    Text("\(dims.rows) × \(dims.cols)")
                        .font(BatonelaTypography.label)
                        .foregroundStyle(BatonelaTheme.inkSoft)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
    }
}
