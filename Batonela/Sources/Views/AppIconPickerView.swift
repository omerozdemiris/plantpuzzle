import SwiftUI
import UIKit

/// 4-column iPhone AppIcon preview picker listing the default Batonela icon
/// plus all unlocked botanical artworks that can be set as the Home Screen icon.
struct AppIconPickerView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var storeKit: StoreKitManager

    let onDismiss: () -> Void

    @State private var activeIconName: String? = UIApplication.shared.alternateIconName

    private var unlockedLevelsWithArtwork: [FlowerLevel] {
        FlowerCatalog.allLevels.filter { level in
            progressStore.isLevelUnlocked(level, purchasedProductIDs: storeKit.purchasedProductIDs) &&
            ArtworkLoader.image(for: level) != nil
        }
    }

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: 4)

        VStack(spacing: 0) {
            header

            BatonelaHairline(thickness: 1)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(progressStore.localized("app_icon_subtitle"))
                        .font(BatonelaTypography.body)
                        .foregroundStyle(BatonelaTheme.inkSoft)

                    LazyVGrid(columns: columns, spacing: 18) {
                        // Default Batonela AppIcon
                        iconTile(
                            title: progressStore.localized("app_icon_default"),
                            iconName: nil,
                            previewImage: defaultAppIconPreview()
                        )

                        // All unlocked botanical artworks
                        ForEach(unlockedLevelsWithArtwork) { level in
                            iconTile(
                                title: level.title(for: progressStore.language),
                                iconName: "Icon_\(level.artworkName)",
                                previewImage: ArtworkLoader.image(for: level)
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 22)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
        .background {
            PaperBackgroundView()
        }
        .onAppear {
            activeIconName = UIApplication.shared.alternateIconName
        }
    }

    private var header: some View {
        HStack {
            Button(action: onDismiss) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(BatonelaTheme.ink)
                    .frame(width: 44, height: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(progressStore.localized("back_button"))

            Text(progressStore.localized("app_icon_row"))
                .font(BatonelaTypography.screenTitle)
                .foregroundStyle(BatonelaTheme.ink)

            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
    }

    private func iconTile(title: String, iconName: String?, previewImage: UIImage?) -> some View {
        let isSelected = (activeIconName == iconName)

        return Button {
            selectIcon(named: iconName)
        } label: {
            VStack(spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            if let previewImage {
                                Image(uiImage: previewImage)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                ZStack {
                                    BatonelaTheme.splashCream
                                    Image("SplashFlower")
                                        .resizable()
                                        .scaledToFit()
                                        .padding(10)
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .strokeBorder(
                                    isSelected ? BatonelaTheme.coral : BatonelaTheme.hairline,
                                    lineWidth: isSelected ? 2 : 0.75
                                )
                        )
                        .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 2)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(BatonelaTheme.coral)
                            .background(Circle().fill(BatonelaTheme.paper).padding(2))
                            .offset(x: 4, y: -4)
                    }
                }

                Text(title)
                    .font(BatonelaTypography.label)
                    .foregroundStyle(isSelected ? BatonelaTheme.ink : BatonelaTheme.inkSoft)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func selectIcon(named iconName: String?) {
        guard UIApplication.shared.supportsAlternateIcons else { return }
        UIApplication.shared.setAlternateIconName(iconName) { error in
            if error == nil {
                Task { @MainActor in
                    activeIconName = iconName
                }
            }
        }
    }

    private func defaultAppIconPreview() -> UIImage? {
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let files = primary["CFBundleIconFiles"] as? [String],
           let last = files.last,
           let img = UIImage(named: last) {
            return img
        }
        return nil
    }
}
