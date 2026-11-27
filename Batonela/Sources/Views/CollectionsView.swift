import SwiftUI

/// Museum gallery screen (`CollectionsView`) supporting iPhone & iPad across all orientations.
struct CollectionsView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var storeKit: StoreKitManager

    let onSelectLevel: (FlowerLevel) -> Void
    let onBackToMenu: () -> Void

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > 680
            let columnCount = geo.size.width > 1020 ? 4 : (isWide ? 3 : 2)
            let columns = Array(
                repeating: GridItem(.flexible(), spacing: 24, alignment: .top),
                count: columnCount
            )

            VStack(spacing: 0) {
                headerBar

                BatonelaHairline(thickness: 1)

                ScrollView {
                    VStack(alignment: .leading, spacing: 32) {
                        ForEach(FlowerCatalog.groups) { group in
                            groupExhibitionSection(group: group, columns: columns)
                        }

                        footerLinks
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 24)
                    .frame(maxWidth: 1240)
                    .frame(maxWidth: .infinity)
                }
            }
            .background {
                PaperBackgroundView(showArchivalFrame: true)
            }
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            Button(action: onBackToMenu) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(BatonelaTheme.ink)
                    .frame(width: 44, height: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(progressStore.localized("back_button"))

            Text(progressStore.localized("back_to_collections"))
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
        .padding(.vertical, 12)
        .frame(maxWidth: 1240)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Group Section & Locked Album Button (29,99 TL / $1.99)

    private func groupExhibitionSection(group: FlowerGroup, columns: [GridItem]) -> some View {
        let groupUnlocked = progressStore.isGroupUnlocked(group, purchasedProductIDs: storeKit.purchasedProductIDs)
        let purchasableProductID: String? = {
            guard !groupUnlocked, let pid = group.iapProductID, storeKit.isProductAvailable(pid) else {
                return nil
            }
            return pid
        }()

        return VStack(alignment: .leading, spacing: 20) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .bottom, spacing: 16) {
                    groupTitleBlock(group: group)
                    Spacer()
                    if let productID = purchasableProductID {
                        albumUnlockButton(productID: productID)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    groupTitleBlock(group: group)
                    if let productID = purchasableProductID {
                        albumUnlockButton(productID: productID)
                    }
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

    private func groupTitleBlock(group: FlowerGroup) -> some View {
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
    }

    private func albumUnlockButton(productID: String) -> some View {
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

    // MARK: - Museum Label Card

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
        let dims = level.gridDimensions(for: progressStore.difficulty)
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
                return String(format: progressStore.localized("pieces_format"), dims.rows * dims.cols)
            }
        }()

        return Button {
            guard isUnlocked else { return }
            onSelectLevel(level)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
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
                        SpecimenPlaceholderPlate(isUnlocked: isUnlocked)
                    }
                }
                .aspectRatio(4.0 / 5.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                        .strokeBorder(BatonelaTheme.hairline, lineWidth: 0.5)
                )

                Text(labelLine)
                    .font(BatonelaTypography.label)
                    .tracking(0.8)
                    .foregroundStyle(BatonelaTheme.inkSoft)
                    .lineLimit(1)

                Text(flowerTitle)
                    .font(BatonelaTypography.levelTitle)
                    .foregroundStyle(BatonelaTheme.ink)
                    .lineLimit(1)

                statusRow(isCompleted: isCompleted, isUnlocked: isUnlocked, dims: dims)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(level.globalIndex), \(flowerTitle), \(voiceOverStatus)")
    }

    @ViewBuilder
    private func statusRow(isCompleted: Bool, isUnlocked: Bool, dims: (rows: Int, cols: Int)) -> some View {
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
            Text("\(dims.rows) × \(dims.cols)")
                .font(BatonelaTypography.label)
                .foregroundStyle(BatonelaTheme.inkSoft)
        }
    }

    private var footerLinks: some View {
        HStack {
            Button {
                Task {
                    await storeKit.restorePurchases()
                }
            } label: {
                Text(progressStore.localized("restore_purchases"))
            }
            .buttonStyle(BatonelaTextButtonStyle())
        }
        .padding(.bottom, 16)
    }
}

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
