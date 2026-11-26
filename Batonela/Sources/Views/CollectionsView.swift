import SwiftUI

struct CollectionsView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var audioEngine: StringChordEngine
    @EnvironmentObject private var storeKit: StoreKitManager
    @EnvironmentObject private var gameCenter: GameCenterService

    @State private var selectedLevel: FlowerLevel?

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let isWide = geo.size.width > 650
                let columns = Array(
                    repeating: GridItem(.flexible(), spacing: 16),
                    count: isWide ? (geo.size.width > 950 ? 4 : 3) : 2
                )

                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        headerBar

                        ForEach(FlowerCatalog.groups) { group in
                            groupSection(group: group, columns: columns)
                        }

                        footerActions
                    }
                    .padding(.horizontal, isWide ? 32 : 18)
                    .padding(.vertical, 20)
                }
                .background(BatonelaTheme.paperBackground.ignoresSafeArea())
            }
            .navigationDestination(item: $selectedLevel) { level in
                PuzzleGameView(
                    level: level,
                    audioEngine: audioEngine,
                    onSelectNextLevel: { next in
                        selectedLevel = next
                    },
                    onDismiss: {
                        selectedLevel = nil
                    }
                )
                .id(level.id)
            }
        }
    }

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(progressStore.localized("app_title"))
                    .font(.system(size: 32, weight: .regular, design: .serif))
                    .foregroundStyle(BatonelaTheme.forestInk)
                Text(progressStore.localized("app_subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(BatonelaTheme.mutedSage)
            }

            Spacer()

            Button {
                progressStore.language = (progressStore.language == .tr) ? .en : .tr
            } label: {
                Text(progressStore.language.displayName)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(BatonelaTheme.forestInk)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(BatonelaTheme.cardPaper, in: Capsule())
                    .overlay(Capsule().stroke(BatonelaTheme.softBorder, lineWidth: 1))
            }

            Button {
                audioEngine.isSoundEnabled.toggle()
            } label: {
                Image(systemName: audioEngine.isSoundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.subheadline)
                    .foregroundStyle(BatonelaTheme.forestInk)
                    .frame(width: 36, height: 36)
                    .background(BatonelaTheme.cardPaper, in: Circle())
                    .overlay(Circle().stroke(BatonelaTheme.softBorder, lineWidth: 1))
            }

            Button {
                gameCenter.showDashboard()
            } label: {
                Image(systemName: "trophy.fill")
                    .font(.subheadline)
                    .foregroundStyle(BatonelaTheme.antiqueGold)
                    .frame(width: 36, height: 36)
                    .background(BatonelaTheme.cardPaper, in: Circle())
                    .overlay(Circle().stroke(BatonelaTheme.softBorder, lineWidth: 1))
            }
        }
    }

    private func groupSection(group: FlowerGroup, columns: [GridItem]) -> some View {
        let unlocked = progressStore.isGroupUnlocked(group, purchasedProductIDs: storeKit.purchasedProductIDs)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(group.title(for: progressStore.language))
                        .font(.system(.title3, design: .serif).weight(.semibold))
                        .foregroundStyle(BatonelaTheme.forestInk)
                    Text(group.subtitle(for: progressStore.language))
                        .font(.caption)
                        .foregroundStyle(BatonelaTheme.mutedSage)
                }

                Spacer()

                if !unlocked, let productID = group.iapProductID {
                    Button {
                        Task {
                            await storeKit.purchase(productID: productID)
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "lock.open.fill")
                            Text("\(progressStore.localized("unlock_now")) • \(storeKit.displayPrice(for: productID, language: progressStore.language))")
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(BatonelaTheme.antiqueGold)
                    .disabled(storeKit.isPurchasing)
                }
            }

            if !unlocked {
                Text(progressStore.localized("group_locked_description"))
                    .font(.caption)
                    .foregroundStyle(BatonelaTheme.forestInk.opacity(0.72))
            }

            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(group.levels) { level in
                    levelCard(level: level, groupUnlocked: unlocked)
                }
            }
        }
        .padding(16)
        .background(BatonelaTheme.cardPaper.opacity(0.75), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(BatonelaTheme.softBorder, lineWidth: 1)
        )
    }

    private func levelCard(level: FlowerLevel, groupUnlocked: Bool) -> some View {
        let isCompleted = progressStore.completedLevelIDs.contains(level.id)
        let isUnlocked = groupUnlocked && progressStore.isLevelUnlocked(
            level,
            purchasedProductIDs: storeKit.purchasedProductIDs
        )

        return Button {
            if isUnlocked {
                selectedLevel = level
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                ZStack {
                    if let uiImage = ArtworkLoader.image(named: level.artworkName) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .aspectRatio(4.0 / 5.0, contentMode: .fit)
                            .clipped()
                            .saturation(isUnlocked ? 1.0 : 0.25)
                            .opacity(isUnlocked ? 1.0 : 0.55)
                            .blur(radius: isUnlocked ? 0 : 2)
                    } else {
                        Rectangle()
                            .fill(BatonelaTheme.paperBackground)
                            .aspectRatio(4.0 / 5.0, contentMode: .fit)
                    }

                    if !isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.title2)
                            .foregroundStyle(BatonelaTheme.forestInk.opacity(0.75))
                            .padding(12)
                            .background(.ultraThinMaterial, in: Circle())
                    } else if isCompleted {
                        VStack {
                            HStack {
                                Spacer()
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.title3)
                                    .foregroundStyle(BatonelaTheme.antiqueGold)
                                    .background(Circle().fill(.white).padding(2))
                            }
                            Spacer()
                        }
                        .padding(8)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(BatonelaTheme.softBorder, lineWidth: 1)
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(level.title(for: progressStore.language))
                        .font(.system(.subheadline, design: .serif).weight(.medium))
                        .foregroundStyle(BatonelaTheme.forestInk)
                        .lineLimit(1)
                    Text("\(level.rows)×\(level.cols) • \(String(format: progressStore.localized("pieces_format"), level.totalPieces))")
                        .font(.caption2)
                        .foregroundStyle(BatonelaTheme.mutedSage)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
    }

    private var footerActions: some View {
        HStack {
            Spacer()
            Button {
                Task {
                    await storeKit.restorePurchases()
                }
            } label: {
                Text(progressStore.localized("restore_purchases"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(BatonelaTheme.mutedSage)
            }
            Spacer()
        }
        .padding(.top, 8)
    }
}
