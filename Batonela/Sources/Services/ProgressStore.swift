import Foundation

@MainActor
final class ProgressStore: ObservableObject {
    @Published var completedLevelIDs: Set<String> = []
    @Published var bestMovesByLevel: [String: Int] = [:]
    @Published var language: AppLanguage = AppLanguage.systemDefault {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "batonela.language")
        }
    }

    private let completedKey = "batonela.completedLevels"
    private let bestMovesKey = "batonela.bestMoves"

    init() {
        if let savedLang = UserDefaults.standard.string(forKey: "batonela.language"),
           let parsed = AppLanguage(rawValue: savedLang) {
            language = parsed
        }
        if let saved = UserDefaults.standard.array(forKey: completedKey) as? [String] {
            completedLevelIDs = Set(saved)
        }
        if let savedMoves = UserDefaults.standard.dictionary(forKey: bestMovesKey) as? [String: Int] {
            bestMovesByLevel = savedMoves
        }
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

    func isGroupCompleted(_ group: FlowerGroup) -> Bool {
        group.levels.allSatisfy { completedLevelIDs.contains($0.id) }
    }

    func isGroupUnlocked(_ group: FlowerGroup, purchasedProductIDs: Set<String>) -> Bool {
        if group.order == 0 { return true }
        if let productID = group.iapProductID, purchasedProductIDs.contains(productID) {
            return true
        }
        // Free sequential unlock: unlocked once the previous group is completed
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
        // Within an unlocked group, first level is open; subsequent levels open sequentially
        if let idx = group.levels.firstIndex(where: { $0.id == level.id }), idx > 0 {
            let prev = group.levels[idx - 1]
            return completedLevelIDs.contains(prev.id) || completedLevelIDs.contains(level.id)
        }
        return true
    }

    func localized(_ key: String) -> String {
        if let path = Bundle.main.path(forResource: language.rawValue, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle.localizedString(forKey: key, value: nil, table: nil)
        }
        return NSLocalizedString(key, comment: "")
    }
}
