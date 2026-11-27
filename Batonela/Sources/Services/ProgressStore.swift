import Foundation

@MainActor
final class ProgressStore: ObservableObject {
    @Published var completedLevelIDs: Set<String> = []
    @Published var bestMovesByLevel: [String: Int] = [:]
    @Published var language: AppLanguage = AppLanguage.systemDefault {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: languageKey)
        }
    }
    @Published var difficulty: DifficultyMode = .normal {
        didSet {
            UserDefaults.standard.set(difficulty.rawValue, forKey: difficultyKey)
        }
    }
    @Published var hasCompletedOnboarding: Bool = false {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: onboardingKey)
        }
    }

    private let completedKey = "batonela.completedLevels"
    private let bestMovesKey = "batonela.bestMoves"
    private let languageKey = "batonela.language"
    private let difficultyKey = "batonela.difficulty"
    private let onboardingKey = "batonela.hasCompletedOnboarding"

    init() {
        if let savedLang = UserDefaults.standard.string(forKey: languageKey),
           let parsed = AppLanguage(rawValue: savedLang) {
            language = parsed
        }
        if let savedDiff = UserDefaults.standard.string(forKey: difficultyKey),
           let parsedDiff = DifficultyMode(rawValue: savedDiff) {
            difficulty = parsedDiff
        }
        if let saved = UserDefaults.standard.array(forKey: completedKey) as? [String] {
            completedLevelIDs = Set(saved)
        }
        if let savedMoves = UserDefaults.standard.dictionary(forKey: bestMovesKey) as? [String: Int] {
            bestMovesByLevel = savedMoves
        }
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: onboardingKey)
    }

    func markCompleted(level: FlowerLevel, moves: Int) {
        completedLevelIDs.insert(level.id)
        if let prev = bestMovesByLevel[level.id] {
            bestMovesByLevel[level.id] = min(prev, moves)
        } else {
            bestMovesByLevel[level.id] = moves
        }
        UserDefaults.standard.set(Array(completedLevelIDs), forKey: completedKey)
        UserDefaults.standard.set(bestMovesByLevel, forKey: bestMovesKey)
    }

    /// Updates difficulty and optionally resets level completion progress while preserving IAP unlocks.
    func applyDifficultyChange(_ newDifficulty: DifficultyMode, resetProgress: Bool) {
        difficulty = newDifficulty
        if resetProgress {
            completedLevelIDs.removeAll()
            bestMovesByLevel.removeAll()
            UserDefaults.standard.removeObject(forKey: completedKey)
            UserDefaults.standard.removeObject(forKey: bestMovesKey)
        }
    }

    func isGroupCompleted(_ group: FlowerGroup) -> Bool {
        group.levels.allSatisfy { completedLevelIDs.contains($0.id) }
    }

    func isGroupUnlocked(_ group: FlowerGroup, purchasedProductIDs: Set<String>) -> Bool {
        if group.order == 0 { return true }
        if purchasedProductIDs.contains(StoreKitManager.unlockAllProductID) {
            return true
        }
        if let productID = group.iapProductID, purchasedProductIDs.contains(productID) {
            return true
        }
        if let prevGroup = FlowerCatalog.groups.first(where: { $0.order == group.order - 1 }) {
            return isGroupCompleted(prevGroup)
        }
        return false
    }

    func isLevelUnlocked(_ level: FlowerLevel, purchasedProductIDs: Set<String>) -> Bool {
        guard let group = FlowerCatalog.groups.first(where: { $0.id == level.groupID }) else {
            return false
        }
        guard isGroupUnlocked(group, purchasedProductIDs: purchasedProductIDs) else {
            return false
        }
        if purchasedProductIDs.contains(StoreKitManager.unlockAllProductID) {
            return true
        }
        if let productID = group.iapProductID, purchasedProductIDs.contains(productID) {
            return true
        }
        // Within an unlocked album, artworks unlock sequentially 1 -> 10
        if let idx = group.levels.firstIndex(where: { $0.id == level.id }), idx > 0 {
            let prev = group.levels[idx - 1]
            return completedLevelIDs.contains(prev.id) || completedLevelIDs.contains(level.id)
        }
        return true
    }

    /// Returns the next uncompleted unlocked artwork (or the very first artwork if starting fresh).
    func currentContinueLevel(purchasedProductIDs: Set<String>) -> FlowerLevel? {
        for level in FlowerCatalog.allLevels {
            if !completedLevelIDs.contains(level.id) && isLevelUnlocked(level, purchasedProductIDs: purchasedProductIDs) {
                return level
            }
        }
        return FlowerCatalog.allLevels.first
    }

    func localized(_ key: String) -> String {
        if let path = Bundle.main.path(forResource: language.rawValue, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle.localizedString(forKey: key, value: nil, table: nil)
        }
        return NSLocalizedString(key, comment: "")
    }
}
