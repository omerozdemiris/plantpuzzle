import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case en
    case tr

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .en: return "EN"
        case .tr: return "TR"
        }
    }

    static var systemDefault: AppLanguage {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        return code == "tr" ? .tr : .en
    }
}

struct FlowerLevel: Identifiable, Hashable, Codable {
    let id: String
    let groupID: String
    let globalIndex: Int
    let artworkName: String
    let rows: Int
    let cols: Int
    let allowsFlip: Bool
    let titleEN: String
    let titleTR: String
    let latinName: String
    let backTextEN: String
    let backTextTR: String

    var totalPieces: Int { rows * cols }

    func title(for language: AppLanguage) -> String {
        language == .tr ? titleTR : titleEN
    }

    func backText(for language: AppLanguage) -> String {
        language == .tr ? backTextTR : backTextEN
    }

    /// Splits the botanical description into `rows * cols` balanced, readable word chunks
    /// so each tile on the back face holds meaningful words to order by comprehension.
    func textChunks(for language: AppLanguage) -> [String] {
        let words = backText(for: language)
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        let count = totalPieces
        guard count > 0, !words.isEmpty else {
            return Array(repeating: "", count: max(1, count))
        }

        var chunks: [String] = []
        let base = words.count / count
        let remainder = words.count % count
        var cursor = 0

        for index in 0..<count {
            let take = base + (index < remainder ? 1 : 0)
            if take == 0 {
                chunks.append("·")
            } else {
                let slice = words[cursor..<(cursor + take)]
                chunks.append(slice.joined(separator: " "))
                cursor += take
            }
        }
        return chunks
    }
}

struct FlowerGroup: Identifiable, Hashable, Codable {
    let id: String
    let order: Int
    let titleEN: String
    let titleTR: String
    let subtitleEN: String
    let subtitleTR: String
    let iapProductID: String?
    let levels: [FlowerLevel]

    func title(for language: AppLanguage) -> String {
        language == .tr ? titleTR : titleEN
    }

    func subtitle(for language: AppLanguage) -> String {
        language == .tr ? subtitleTR : subtitleEN
    }
}

private struct BotanicalCatalogPayload: Codable {
    let groups: [FlowerGroup]
}

enum FlowerCatalog {
    static let groups: [FlowerGroup] = loadCatalog()

    private static func loadCatalog() -> [FlowerGroup] {
        guard let url = Bundle.main.url(forResource: "BotanicalCatalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(BotanicalCatalogPayload.self, from: data) else {
            return []
        }
        return decoded.groups
    }

    static var allLevels: [FlowerLevel] {
        groups.flatMap(\.levels)
    }

    static func level(withID id: String) -> FlowerLevel? {
        allLevels.first { $0.id == id }
    }

    static func nextLevel(after current: FlowerLevel) -> FlowerLevel? {
        let all = allLevels
        guard let idx = all.firstIndex(where: { $0.id == current.id }), idx + 1 < all.count else {
            return nil
        }
        return all[idx + 1]
    }
}
