import SwiftUI

/// Settings screen with Haptic Touches, Foreground Sounds, Audio Feedback,
/// 24h Notifications, App Icon Picker, Unlock All Arts (250 TL / $14.99), Restore Purchases, and Game Center.
struct SettingsView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var audioEngine: StringChordEngine
    @EnvironmentObject private var foregroundAudio: ForegroundAudioLooper
    @EnvironmentObject private var hapticManager: HapticManager
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var storeKit: StoreKitManager
    @EnvironmentObject private var gameCenter: GameCenterService

    let onDismiss: () -> Void
    @State private var showAppIconPicker = false

    var body: some View {
        ZStack {
            if showAppIconPicker {
                AppIconPickerView {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        showAppIconPicker = false
                    }
                }
                .transition(.opacity)
            } else {
                settingsContent
                    .transition(.opacity)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            notificationManager.currentLanguage = progressStore.language
        }
    }

    private var settingsContent: some View {
        VStack(spacing: 0) {
            header

            BatonelaHairline(thickness: 1)

            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    // 1. Experience Toggles (52pt rows)
                    VStack(spacing: 0) {
                        settingsRow {
                            Text(progressStore.localized("haptic_touches_row"))
                                .font(BatonelaTypography.body)
                                .foregroundStyle(BatonelaTheme.ink)
                            Spacer()
                            Toggle("", isOn: $hapticManager.isHapticsEnabled)
                                .labelsHidden()
                                .tint(BatonelaTheme.coral)
                        }

                        BatonelaHairline(thickness: 1)

                        settingsRow {
                            Text(progressStore.localized("foreground_sounds_row"))
                                .font(BatonelaTypography.body)
                                .foregroundStyle(BatonelaTheme.ink)
                            Spacer()
                            Toggle("", isOn: $foregroundAudio.isForegroundEnabled)
                                .labelsHidden()
                                .tint(BatonelaTheme.coral)
                        }

                        BatonelaHairline(thickness: 1)

                        settingsRow {
                            Text(progressStore.localized("piece_sounds_row"))
                                .font(BatonelaTypography.body)
                                .foregroundStyle(BatonelaTheme.ink)
                            Spacer()
                            Toggle("", isOn: $audioEngine.isSoundEnabled)
                                .labelsHidden()
                                .tint(BatonelaTheme.coral)
                        }

                        BatonelaHairline(thickness: 1)

                        settingsRow {
                            Text(progressStore.localized("notifications_row"))
                                .font(BatonelaTypography.body)
                                .foregroundStyle(BatonelaTheme.ink)
                            Spacer()
                            Toggle("", isOn: $notificationManager.isNotificationsEnabled)
                                .labelsHidden()
                                .tint(BatonelaTheme.coral)
                        }

                        BatonelaHairline(thickness: 1)

                        // App Icon Selector Row
                        Button {
                            withAnimation(.easeInOut(duration: 0.28)) {
                                showAppIconPicker = true
                            }
                        } label: {
                            settingsRow {
                                Text(progressStore.localized("app_icon_row"))
                                    .font(BatonelaTypography.body)
                                    .foregroundStyle(BatonelaTheme.ink)
                                Spacer()
                                currentIconMiniPreview
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .regular))
                                    .foregroundStyle(BatonelaTheme.inkSoft)
                                    .padding(.leading, 6)
                            }
                        }
                        .buttonStyle(.plain)

                        BatonelaHairline(thickness: 1)
                    }

                    // 2. Unlock All Arts Plaque (250 TL / $14.99)
                    unlockAllPlaque

                    // 3. Auxiliary Actions (Restore & Game Center)
                    VStack(spacing: 0) {
                        BatonelaHairline(thickness: 1)

                        Button {
                            Task {
                                await storeKit.restorePurchases()
                            }
                        } label: {
                            settingsRow {
                                Text(progressStore.localized("restore_purchases"))
                                    .font(BatonelaTypography.body)
                                    .foregroundStyle(BatonelaTheme.ink)
                                Spacer()
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 14, weight: .regular))
                                    .foregroundStyle(BatonelaTheme.inkSoft)
                            }
                        }
                        .buttonStyle(.plain)

                        BatonelaHairline(thickness: 1)

                        Button {
                            gameCenter.showDashboard()
                        } label: {
                            settingsRow {
                                Text(progressStore.localized("game_center"))
                                    .font(BatonelaTypography.body)
                                    .foregroundStyle(BatonelaTheme.ink)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .regular))
                                    .foregroundStyle(BatonelaTheme.inkSoft)
                            }
                        }
                        .buttonStyle(.plain)

                        BatonelaHairline(thickness: 1)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 24)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
        .background {
            PaperBackgroundView()
        }
    }

    @ViewBuilder
    private var currentIconMiniPreview: some View {
        let alt = UIApplication.shared.alternateIconName
        let artName = alt?.replacingOccurrences(of: "Icon_", with: "")
        Group {
            if let artName, let img = ArtworkLoader.image(named: artName) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    BatonelaTheme.splashCream
                    Image("SplashFlower")
                        .resizable()
                        .scaledToFit()
                        .padding(3)
                }
            }
        }
        .frame(width: 28, height: 28)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(BatonelaTheme.hairline, lineWidth: 0.75)
        )
    }

    private var unlockAllPlaque: some View {
        let unlockedAll = storeKit.hasUnlockedAllArts
        let priceText = storeKit.displayPrice(
            for: StoreKitManager.unlockAllProductID,
            language: progressStore.language
        )

        return VStack(alignment: .leading, spacing: 14) {
            Text(progressStore.localized("unlock_all_arts_title"))
                .font(BatonelaTypography.levelTitle)
                .foregroundStyle(BatonelaTheme.ink)

            Text(progressStore.localized("unlock_all_arts_description"))
                .font(BatonelaTypography.body)
                .foregroundStyle(BatonelaTheme.inkSoft)

            if unlockedAll {
                HStack(spacing: 8) {
                    Rectangle()
                        .fill(BatonelaTheme.sage)
                        .frame(width: 22, height: 1.5)
                    Text(progressStore.localized("all_arts_unlocked_badge"))
                        .font(BatonelaTypography.label)
                        .tracking(0.8)
                        .foregroundStyle(BatonelaTheme.sageDeep)
                }
                .padding(.top, 4)
            } else {
                Button {
                    Task {
                        await storeKit.purchase(productID: StoreKitManager.unlockAllProductID)
                    }
                } label: {
                    Text("\(progressStore.localized("unlock_all_arts_title")) · \(priceText)")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BatonelaPrimaryButtonStyle(fullWidth: true))
                .disabled(storeKit.isPurchasing)
                .padding(.top, 4)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                .fill(BatonelaTheme.paperDeep)
        )
        .overlay(
            RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                .strokeBorder(BatonelaTheme.hairline, lineWidth: 1)
        )
    }

    private var header: some View {
        HStack {
            Button(action: onDismiss) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(BatonelaTheme.ink)
                    .frame(width: 44, height: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(progressStore.localized("back_button"))

            Text(progressStore.localized("settings_title"))
                .font(BatonelaTypography.screenTitle)
                .foregroundStyle(BatonelaTheme.ink)

            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
    }

    private func settingsRow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack {
            content()
        }
        .frame(height: 52)
        .contentShape(Rectangle())
    }
}
