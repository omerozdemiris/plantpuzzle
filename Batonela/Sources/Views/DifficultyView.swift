import SwiftUI

/// Difficulty selection screen with 4 modes (`Relax`, `Normal`, `Difficult`, `Confused`)
/// and a confirmation modal asking whether to restart from Level 1 or continue current progress.
struct DifficultyView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var storeKit: StoreKitManager

    var isOnboarding: Bool = false
    let onConfirmAndPlay: (FlowerLevel?) -> Void
    let onDismiss: () -> Void

    @State private var pendingDifficulty: DifficultyMode?

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                header

                BatonelaHairline(thickness: 1)

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(DifficultyMode.allCases) { mode in
                            difficultyCard(for: mode)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 28)
                    .frame(maxWidth: 680)
                    .frame(maxWidth: .infinity)
                }
            }
            .background {
                PaperBackgroundView()
            }

            if let pending = pendingDifficulty {
                confirmationModal(for: pending)
                    .transition(.opacity)
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    private var header: some View {
        HStack {
            if !isOnboarding {
                Button(action: onDismiss) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(BatonelaTheme.ink)
                        .frame(width: 44, height: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(progressStore.localized("back_button"))
            }

            Text(progressStore.localized(isOnboarding ? "onboarding_difficulty_title" : "difficulty_title"))
                .font(BatonelaTypography.screenTitle)
                .foregroundStyle(BatonelaTheme.ink)

            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
    }

    private func difficultyCard(for mode: DifficultyMode) -> some View {
        let isSelected = !isOnboarding && (progressStore.difficulty == mode)

        return Button {
            if isOnboarding {
                progressStore.difficulty = mode
                onConfirmAndPlay(FlowerCatalog.allLevels.first)
                return
            }
            guard mode != progressStore.difficulty else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                pendingDifficulty = mode
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(mode.title(for: progressStore.language))
                        .font(BatonelaTypography.levelTitle)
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

                Text(mode.description(for: progressStore.language))
                    .font(BatonelaTypography.body)
                    .foregroundStyle(BatonelaTheme.inkSoft)
                    .multilineTextAlignment(.leading)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .fill(isSelected ? BatonelaTheme.paperDeep : BatonelaTheme.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .strokeBorder(
                        isSelected ? BatonelaTheme.ink : BatonelaTheme.hairline,
                        lineWidth: isSelected ? 1 : 0.75
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Confirmation Modal

    private func confirmationModal(for newMode: DifficultyMode) -> some View {
        ZStack {
            BatonelaTheme.ink.opacity(0.32)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        pendingDifficulty = nil
                    }
                }

            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(newMode.title(for: progressStore.language))
                        .font(BatonelaTypography.label)
                        .tracking(0.8)
                        .textCase(.uppercase)
                        .foregroundStyle(BatonelaTheme.inkSoft)

                    Text(progressStore.localized("difficulty_modal_title"))
                        .font(BatonelaTypography.screenTitle)
                        .foregroundStyle(BatonelaTheme.ink)

                    Text(progressStore.localized("difficulty_modal_message"))
                        .font(BatonelaTypography.body)
                        .foregroundStyle(BatonelaTheme.inkSoft)
                }

                VStack(spacing: 10) {
                    // Continue from current level with new difficulty mechanics
                    Button {
                        progressStore.applyDifficultyChange(newMode, resetProgress: false)
                        let target = progressStore.currentContinueLevel(purchasedProductIDs: storeKit.purchasedProductIDs)
                        pendingDifficulty = nil
                        onConfirmAndPlay(target)
                    } label: {
                        Text(progressStore.localized("difficulty_continue_current"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BatonelaPrimaryButtonStyle(fullWidth: true))

                    // Restart from Level 1 (preserving IAP unlocks)
                    Button {
                        progressStore.applyDifficultyChange(newMode, resetProgress: true)
                        let first = FlowerCatalog.allLevels.first
                        pendingDifficulty = nil
                        onConfirmAndPlay(first)
                    } label: {
                        Text(progressStore.localized("difficulty_restart_from_beginning"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BatonelaSecondaryButtonStyle(height: 48))

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            pendingDifficulty = nil
                        }
                    } label: {
                        Text(progressStore.localized("cancel_action"))
                    }
                    .buttonStyle(BatonelaTextButtonStyle())
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(24)
            .frame(maxWidth: 420)
            .background(
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .fill(BatonelaTheme.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .strokeBorder(BatonelaTheme.ink, lineWidth: 1)
            )
            .padding(.horizontal, 24)
        }
    }
}
