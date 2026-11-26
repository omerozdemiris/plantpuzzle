import SwiftUI

@main
struct BatonelaApp: App {
    @StateObject private var progressStore = ProgressStore()
    @StateObject private var audioEngine = StringChordEngine()
    @StateObject private var storeKit = StoreKitManager()
    @StateObject private var gameCenter = GameCenterService()

    var body: some Scene {
        WindowGroup {
            CollectionsView()
                .environmentObject(progressStore)
                .environmentObject(audioEngine)
                .environmentObject(storeKit)
                .environmentObject(gameCenter)
                .preferredColorScheme(.light)
                .onAppear {
                    gameCenter.authenticate()
                }
        }
    }
}
