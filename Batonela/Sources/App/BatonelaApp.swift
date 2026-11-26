import SwiftUI

@main
struct BatonelaApp: App {
    @StateObject private var progressStore = ProgressStore()
    @StateObject private var audioEngine = StringChordEngine()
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
                    CollectionsView()
                        .environmentObject(progressStore)
                        .environmentObject(audioEngine)
                        .environmentObject(storeKit)
                        .environmentObject(gameCenter)
                        .transition(.opacity)
                }
            }
            .preferredColorScheme(.light)
            .task {
                gameCenter.authenticate()
                try? await Task.sleep(nanoseconds: 1_750_000_000) // ~1.75s splash (design.md §10)
                withAnimation(.easeInOut(duration: 0.35)) {
                    showSplash = false
                }
            }
        }
    }
}
