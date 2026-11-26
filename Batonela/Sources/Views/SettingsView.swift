import SwiftUI

/// Settings & auxiliary list screen (`design.md` §9):
/// - List layout, each row 52pt height with 1pt `hairline` underneath
/// - Rows: Language, Sound (`coral` toggle), Restore Purchases, Game Center, About
struct SettingsView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var audioEngine: StringChordEngine
    @EnvironmentObject private var storeKit: StoreKitManager
    @EnvironmentObject private var gameCenter: GameCenterService

    let onDismiss: () -> Void
    @State private var showAboutDetails = false

    var body: some View {
        VStack(spacing: 0) {
            header

            BatonelaHairline(thickness: 1)

            ScrollView {
                VStack(spacing: 0) {
                    // 1. Language
                    Button {
                        progressStore.language = (progressStore.language == .tr) ? .en : .tr
                    } label: {
                        settingsRow {
                            Text(progressStore.localized("language_toggle"))
                                .font(BatonelaTypography.body)
                                .foregroundStyle(BatonelaTheme.ink)
                            Spacer()
                            Text(progressStore.language == .tr ? "Türkçe" : "English")
                                .font(BatonelaTypography.body)
                                .foregroundStyle(BatonelaTheme.inkSoft)
                        }
                    }
                    .buttonStyle(.plain)

                    BatonelaHairline(thickness: 1)

                    // 2. Sound (iOS Toggle with `coral` tint)
                    settingsRow {
                        Text(progressStore.localized("sound_row"))
                            .font(BatonelaTypography.body)
                            .foregroundStyle(BatonelaTheme.ink)
                        Spacer()
                        Toggle("", isOn: $audioEngine.isSoundEnabled)
                            .labelsHidden()
                            .tint(BatonelaTheme.coral)
                    }

                    BatonelaHairline(thickness: 1)

                    // 3. Restore Purchases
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

                    // 4. Game Center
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

                    // 5. About
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            showAboutDetails.toggle()
                        }
                    } label: {
                        settingsRow {
                            Text(progressStore.localized("about_row"))
                                .font(BatonelaTypography.body)
                                .foregroundStyle(BatonelaTheme.ink)
                            Spacer()
                            Text("1.0")
                                .font(BatonelaTypography.body)
                                .foregroundStyle(BatonelaTheme.inkSoft)
                        }
                    }
                    .buttonStyle(.plain)

                    BatonelaHairline(thickness: 1)

                    if showAboutDetails {
                        Text(progressStore.localized("about_description"))
                            .font(BatonelaTypography.body)
                            .foregroundStyle(BatonelaTheme.inkSoft)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 20)
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, 24)
            }
        }
        .background(BatonelaTheme.paper.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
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
            .accessibilityLabel(progressStore.localized("back_to_collections"))

            Text(progressStore.localized("settings_title"))
                .font(BatonelaTypography.screenTitle)
                .foregroundStyle(BatonelaTheme.ink)

            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    private func settingsRow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack {
            content()
        }
        .frame(height: 52)
        .contentShape(Rectangle())
    }
}
