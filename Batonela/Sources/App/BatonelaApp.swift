import SwiftUI

@main
struct BatonelaApp: App {
    @Environment(\.scenePhase) private var scenePhase

    @StateObject private var progressStore = ProgressStore()
    @StateObject private var audioEngine = StringChordEngine()
    @StateObject private var foregroundAudio = ForegroundAudioLooper()
    @StateObject private var hapticManager = HapticManager()
    @StateObject private var notificationManager = NotificationManager()
    @StateObject private var storeKit = StoreKitManager()
    @StateObject private var gameCenter = GameCenterService()

    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                if showSplash {
                    SplashView()
                        .transition(.opacity)
                } else {
                    MainMenuView()
                        .environmentObject(progressStore)
                        .environmentObject(audioEngine)
                        .environmentObject(foregroundAudio)
                        .environmentObject(hapticManager)
                        .environmentObject(notificationManager)
                        .environmentObject(storeKit)
                        .environmentObject(gameCenter)
                        .transition(.opacity)
                }
            }
            .preferredColorScheme(.light)
            .task {
                gameCenter.authenticate()
                notificationManager.refreshInactivityTimer(language: progressStore.language)
                try? await Task.sleep(nanoseconds: 1_750_000_000)
                withAnimation(.easeInOut(duration: 0.35)) {
                    showSplash = false
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active || newPhase == .background {
                    notificationManager.refreshInactivityTimer(language: progressStore.language)
                }
            }
        }
    }
}
