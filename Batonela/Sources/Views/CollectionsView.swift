import SwiftUI

/// Top-level Collections gallery showing ONLY framed 4:5 watercolor canvas cards for each collection,
/// with the collection name rendered inside the framed canvas. Tapping a collection opens `CollectionDetailView`.
struct CollectionsView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var storeKit: StoreKitManager

    let onSelectGroup: (FlowerGroup) -> Void
    let onBackToMenu: () -> Void

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > 680
            let columnCount = geo.size.width > 1020 ? 4 : (isWide ? 3 : 2)
            let columns = Array(
                repeating: GridItem(.flexible(), spacing: 20, alignment: .top),
                count: columnCount
            )

            VStack(spacing: 0) {
                headerBar

                BatonelaHairline(thickness: 1)

                ScrollView {
                    LazyVGrid(columns: columns, spacing: 22) {
                        ForEach(FlowerCatalog.groups) { group in
                            framedCollectionCanvas(group: group)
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
            Button(action: onBackToMenu) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 16, weight: .regular))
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
        .padding(.vertical, 10)
        .frame(maxWidth: 1200)
        .frame(maxWidth: .infinity)
    }

    private func framedCollectionCanvas(group: FlowerGroup) -> some View {
        let isUnlocked = progressStore.isGroupUnlocked(group, purchasedProductIDs: storeKit.purchasedProductIDs)
        let isCompleted = progressStore.isGroupCompleted(group)
        let completedInGroup = group.levels.filter { progressStore.completedLevelIDs.contains($0.id) }.count
        let coverLevel = group.levels.first

        return Button {
            onSelectGroup(group)
        } label: {
            ZStack {
                // Outer framed canvas mat
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .fill(BatonelaTheme.paperDeep)

                if let coverLevel, let uiImage = ArtworkLoader.image(for: coverLevel) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .aspectRatio(4.0 / 5.0, contentMode: .fit)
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

                // Museum name plaque inside the framed canvas
                VStack {
                    HStack {
                        Text(String(format: "%02d", group.order + 1))
                            .font(BatonelaTypography.label)
                            .tracking(0.8)
                            .foregroundStyle(BatonelaTheme.ink.opacity(isUnlocked ? 0.78 : 0.55))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(BatonelaTheme.paper.opacity(0.84))

                        Spacer()

                        if !isUnlocked {
                            Image(systemName: "lock")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(BatonelaTheme.inkSoft)
                                .padding(5)
                                .background(BatonelaTheme.paper.opacity(0.84))
                        } else if isCompleted {
                            Rectangle()
                                .fill(BatonelaTheme.sageDeep)
                                .frame(width: 14, height: 2)
                                .padding(5)
                                .background(BatonelaTheme.paper.opacity(0.84))
                        }
                    }
                    .padding(10)

                    Spacer()

                    VStack(alignment: .leading, spacing: 3) {
                        Text(group.title(for: progressStore.language))
                            .font(BatonelaTypography.levelTitle)
                            .foregroundStyle(BatonelaTheme.ink.opacity(isUnlocked ? 1.0 : 0.68))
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
                    .background(BatonelaTheme.paper.opacity(isUnlocked ? 0.90 : 0.78))
                    .overlay(alignment: .top) {
                        BatonelaHairline(thickness: 0.75)
                    }
                }
            }
            .aspectRatio(4.0 / 5.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .strokeBorder(
                        isUnlocked ? BatonelaTheme.ink.opacity(0.45) : BatonelaTheme.hairline,
                        lineWidth: 1
                    )
            )
            .padding(4)
            .overlay(
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .strokeBorder(BatonelaTheme.hairline, lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
    }
}
