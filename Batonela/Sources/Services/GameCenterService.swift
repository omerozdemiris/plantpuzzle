import Foundation
import GameKit
import UIKit

@MainActor
final class GameCenterService: NSObject, ObservableObject, GKGameCenterControllerDelegate {
    @Published private(set) var isAuthenticated = false
    @Published private(set) var playerDisplayName: String?

    enum AchievementID {
        static let firstSprout = "com.omerozdemir.batonela.ach.first_sprout"
        static let betweenTheLines = "com.omerozdemir.batonela.ach.between_lines"
        static let harmonicEar = "com.omerozdemir.batonela.ach.harmonic_ear"
        static let springCollector = "com.omerozdemir.batonela.ach.spring_collector"
        static let masterBotanist = "com.omerozdemir.batonela.ach.master_botanist"
    }

    enum LeaderboardID {
        static let completedFlowers = "com.omerozdemir.batonela.lb.completed_flowers"
    }

    func authenticate() {
        let localPlayer = GKLocalPlayer.local
        localPlayer.authenticateHandler = { [weak self] viewController, _ in
            Task { @MainActor in
                guard let self else { return }
                if let vc = viewController {
                    self.presentViewController(vc)
                } else if localPlayer.isAuthenticated {
                    self.isAuthenticated = true
                    self.playerDisplayName = localPlayer.displayName
                    GKAccessPoint.shared.location = .topTrailing
                    GKAccessPoint.shared.isActive = false
                } else {
                    self.isAuthenticated = false
                }
            }
        }
    }

    func reportLevelCompletion(
        level: FlowerLevel,
        usedBackSide: Bool,
        hadMistake: Bool,
        completedCount: Int,
        springCompleted: Bool,
        allCompleted: Bool
    ) {
        guard isAuthenticated else { return }

        var achievementsToReport: [GKAchievement] = []

        let first = GKAchievement(identifier: AchievementID.firstSprout)
        first.percentComplete = 100
        first.showsCompletionBanner = true
        achievementsToReport.append(first)

        if usedBackSide {
            let lines = GKAchievement(identifier: AchievementID.betweenTheLines)
            lines.percentComplete = 100
            lines.showsCompletionBanner = true
            achievementsToReport.append(lines)
        }

        if !hadMistake {
            let ear = GKAchievement(identifier: AchievementID.harmonicEar)
            ear.percentComplete = 100
            ear.showsCompletionBanner = true
            achievementsToReport.append(ear)
        }

        if springCompleted {
            let spring = GKAchievement(identifier: AchievementID.springCollector)
            spring.percentComplete = 100
            spring.showsCompletionBanner = true
            achievementsToReport.append(spring)
        }

        if allCompleted {
            let master = GKAchievement(identifier: AchievementID.masterBotanist)
            master.percentComplete = 100
            master.showsCompletionBanner = true
            achievementsToReport.append(master)
        }

        GKAchievement.report(achievementsToReport) { _ in }

        GKLeaderboard.submitScore(
            completedCount,
            context: 0,
            player: GKLocalPlayer.local,
            leaderboardIDs: [LeaderboardID.completedFlowers]
        ) { _ in }
    }

    func showDashboard() {
        let gcVC = GKGameCenterViewController(state: .default)
        gcVC.gameCenterDelegate = self
        presentViewController(gcVC)
    }

    nonisolated func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        Task { @MainActor in
            gameCenterViewController.dismiss(animated: true)
        }
    }

    private func presentViewController(_ vc: UIViewController) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            return
        }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        top.present(vc, animated: true)
    }
}
