import SwiftUI

/// Dedicated Language page (`design.md` museum list style, responsive on iPhone & iPad).
struct LanguageView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var notificationManager: NotificationManager

    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header

            BatonelaHairline(thickness: 1)

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(AppLanguage.allCases) { lang in
                        let isSelected = (progressStore.language == lang)

                        Button {
                            progressStore.language = lang
                            notificationManager.refreshInactivityTimer(language: lang)
                        } label: {
                            HStack {
                                Text(lang.fullName)
                                    .font(BatonelaTypography.body)
                                    .foregroundStyle(BatonelaTheme.ink)

                                Spacer()

                                if isSelected {
                                    HStack(spacing: 8) {
                                        Rectangle()
                                            .fill(BatonelaTheme.sage)
                                            .frame(width: 18, height: 1.5)
                                        Text(progressStore.localized("active_badge"))
                                            .font(BatonelaTypography.label)
                                            .tracking(0.8)
                                            .foregroundStyle(BatonelaTheme.sageDeep)
                                    }
                                }
                            }
                            .frame(height: 52)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        BatonelaHairline(thickness: 1)
                    }
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
        .background {
            PaperBackgroundView(showArchivalFrame: true)
        }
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
            .accessibilityLabel(progressStore.localized("back_button"))

            Text(progressStore.localized("language_toggle"))
                .font(BatonelaTypography.screenTitle)
                .foregroundStyle(BatonelaTheme.ink)

            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
    }
}
