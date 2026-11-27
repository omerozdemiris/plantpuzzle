import SwiftUI

enum AppRoute: Equatable {
    case menu
    case albums
    case playing(FlowerLevel, isOnboarding: Bool)
    case onboardingDifficulty
    case difficulty
    case language
    case settings
}

/// Root navigation container & Artistic Botanical Main Menu.
/// On very first launch, asks the player to choose a difficulty, plays Level 1, then transitions to Main Menu.
struct MainMenuView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var audioEngine: StringChordEngine
    @EnvironmentObject private var hapticManager: HapticManager
    @EnvironmentObject private var storeKit: StoreKitManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var route: AppRoute = .menu
    @State private var didCheckOnboarding = false

    var body: some View {
        ZStack {
            switch route {
            case .menu:
                menuBody
                    .transition(.opacity)

            case .albums:
                CollectionsView(
                    onSelectLevel: { level in
                        navigate(to: .playing(level, isOnboarding: false), duration: 0.42)
                    },
                    onBackToMenu: {
                        navigate(to: .menu)
                    }
                )
                .transition(.opacity)

            case .playing(let level, let isOnboarding):
                PuzzleGameView(
                    level: level,
                    difficulty: progressStore.difficulty,
                    isOnboardingFirstLevel: isOnboarding,
                    audioEngine: audioEngine,
                    hapticManager: hapticManager,
                    onSelectNextLevel: { next in
                        navigate(to: .playing(next, isOnboarding: false))
                    },
                    onDismiss: {
                        if isOnboarding {
                            progressStore.hasCompletedOnboarding = true
                            navigate(to: .menu)
                        } else {
                            navigate(to: .albums)
                        }
                    }
                )
                .id("\(level.id)-\(progressStore.difficulty.rawValue)")
                .transition(.opacity)

            case .onboardingDifficulty:
                DifficultyView(
                    isOnboarding: true,
                    onConfirmAndPlay: { firstLevel in
                        if let firstLevel {
                            navigate(to: .playing(firstLevel, isOnboarding: true), duration: 0.42)
                        } else {
                            progressStore.hasCompletedOnboarding = true
                            navigate(to: .menu)
                        }
                    },
                    onDismiss: {
                        progressStore.hasCompletedOnboarding = true
                        navigate(to: .menu)
                    }
                )
                .transition(.opacity)

            case .difficulty:
                DifficultyView(
                    isOnboarding: false,
                    onConfirmAndPlay: { targetLevel in
                        if let targetLevel {
                            navigate(to: .playing(targetLevel, isOnboarding: false), duration: 0.42)
                        } else {
                            navigate(to: .menu)
                        }
                    },
                    onDismiss: {
                        navigate(to: .menu)
                    }
                )
                .transition(.opacity)

            case .language:
                LanguageView {
                    navigate(to: .menu)
                }
                .transition(.opacity)

            case .settings:
                SettingsView {
                    navigate(to: .menu)
                }
                .transition(.opacity)
            }
        }
        .background {
            PaperBackgroundView()
        }
        .onAppear {
            guard !didCheckOnboarding else { return }
            didCheckOnboarding = true
            if !progressStore.hasCompletedOnboarding && !FlowerCatalog.allLevels.isEmpty {
                route = .onboardingDifficulty
            }
        }
    }

    // MARK: - Responsive Artistic Main Menu

    private var menuBody: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height
            let isPad = min(geo.size.width, geo.size.height) >= 680

            if isLandscape {
                HStack(spacing: isPad ? 60 : 36) {
                    Spacer(minLength: 16)

                    brandPlaque(
                        flowerWidth: min(geo.size.height * 0.42, isPad ? 240 : 160),
                        isCompact: !isPad
                    )
                    .frame(maxWidth: isPad ? 340 : 250)

                    BatonelaHairline(thickness: 1)
                        .frame(width: 1, height: min(geo.size.height * 0.64, 310))

                    ScrollView(showsIndicators: false) {
                        menuButtonsStack(buttonWidth: isPad ? 300 : 246)
                            .padding(.vertical, 20)
                    }
                    .frame(maxWidth: isPad ? 330 : 260)

                    Spacer(minLength: 16)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: isPad ? 36 : 26) {
                        Spacer(minLength: isPad ? 48 : 20)

                        brandPlaque(
                            flowerWidth: min(geo.size.width * 0.34, isPad ? 220 : 152),
                            isCompact: false
                        )

                        menuButtonsStack(buttonWidth: isPad ? 310 : 262)

                        Spacer(minLength: 24)
                    }
                    .padding(.horizontal, 24)
                    .frame(minHeight: geo.size.height)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func brandPlaque(flowerWidth: CGFloat, isCompact: Bool) -> some View {
        let completedCount = progressStore.completedLevelIDs.count
        let totalCount = FlowerCatalog.allLevels.count

        return VStack(spacing: isCompact ? 8 : 12) {
            Image("SplashFlower")
                .resizable()
                .scaledToFit()
                .frame(width: flowerWidth)

            Text(progressStore.localized("app_title"))
                .font(BatonelaTypography.splashTitle)
                .foregroundStyle(BatonelaTheme.ink)

            Text(progressStore.localized("app_subtitle"))
                .font(BatonelaTypography.body)
                .foregroundStyle(BatonelaTheme.inkSoft)
                .multilineTextAlignment(.center)

            HStack(spacing: 8) {
                Rectangle()
                    .fill(BatonelaTheme.sage)
                    .frame(width: 16, height: 1.5)
                Text("\(completedCount) / \(totalCount)")
                    .font(BatonelaTypography.label)
                    .tracking(0.8)
                    .foregroundStyle(BatonelaTheme.inkSoft)
                    .monospacedDigit()
                Rectangle()
                    .fill(BatonelaTheme.sage)
                    .frame(width: 16, height: 1.5)
            }
            .padding(.top, 2)
        }
    }

    private func menuButtonsStack(buttonWidth: CGFloat) -> some View {
        VStack(spacing: 11) {
            Button {
                navigate(to: .albums)
            } label: {
                Text(progressStore.localized("menu_play"))
            }
            .buttonStyle(BatonelaArtisticMenuButtonStyle(isPrimary: true))
            .frame(width: buttonWidth)

            Button {
                navigate(to: .difficulty)
            } label: {
                HStack(spacing: 6) {
                    Text(progressStore.localized("difficulty_title"))
                    Text("· \(progressStore.difficulty.title(for: progressStore.language))")
                        .foregroundStyle(BatonelaTheme.inkSoft)
                }
            }
            .buttonStyle(BatonelaArtisticMenuButtonStyle())
            .frame(width: buttonWidth)

            Button {
                navigate(to: .language)
            } label: {
                HStack(spacing: 6) {
                    Text(progressStore.localized("language_toggle"))
                    Text("· \(progressStore.language.displayName)")
                        .foregroundStyle(BatonelaTheme.inkSoft)
                }
            }
            .buttonStyle(BatonelaArtisticMenuButtonStyle())
            .frame(width: buttonWidth)

            Button {
                navigate(to: .settings)
            } label: {
                Text(progressStore.localized("settings_title"))
            }
            .buttonStyle(BatonelaArtisticMenuButtonStyle())
            .frame(width: buttonWidth)
        }
    }

    private func navigate(to destination: AppRoute, duration: Double = 0.35) {
        let effective = reduceMotion ? 0.25 : duration
        withAnimation(.easeInOut(duration: effective)) {
            route = destination
        }
    }
}
