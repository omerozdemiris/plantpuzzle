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

    var fullName: String {
        switch self {
        case .en: return "English"
        case .tr: return "Türkçe"
        }
    }

    static var systemDefault: AppLanguage {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        return code == "tr" ? .tr : .en
    }
}

enum DifficultyMode: String, CaseIterable, Identifiable {
    case relax
    case normal
    case difficult
    case confused

    var id: String { rawValue }

    func title(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.relax, .tr): return "Relax"
        case (.relax, .en): return "Relax"
        case (.normal, .tr): return "Normal"
        case (.normal, .en): return "Normal"
        case (.difficult, .tr): return "Zor (Difficult)"
        case (.difficult, .en): return "Difficult"
        case (.confused, .tr): return "Karmaşık (Confused)"
        case (.confused, .en): return "Confused"
        }
    }

    func description(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.relax, .tr):
            return "Tüm bölümlerde minimal parça sayısı ve yalnızca satır bazlı sakin sıralama."
        case (.relax, .en):
            return "Minimal piece count across all artworks with calm, row-only arrangement."
        case (.normal, .tr):
            return "Satırlarla başlayıp kademeli olarak satır ve sütun düzeninde zorlaşan varsayılan akış."
        case (.normal, .en):
            return "Starts with simple rows and gradually expands into row-and-column grids."
        case (.difficult, .tr):
            return "Varsayılan parça artışıyla ilerler ancak ilk bölümden itibaren satır ve sütun birlikte çalışır."
        case (.difficult, .en):
            return "Follows standard piece progression while engaging both rows and columns from the first artwork."
        case (.confused, .tr):
            return "İlk bölümden itibaren satır + sütun düzeni ve mevcut parça artışının ×1.5 katı yoğunluk."
        case (.confused, .en):
            return "Row-and-column grids from the very beginning at ×1.5 piece density."
        }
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

    func gridDimensions(for difficulty: DifficultyMode) -> (rows: Int, cols: Int) {
        switch difficulty {
        case .relax:
            return globalIndex <= 3 ? (3, 1) : (4, 1)
        case .normal:
            return (rows, cols)
        case .difficult:
            if cols == 1 {
                return (2, 2)
            }
            return (rows, cols)
        case .confused:
            let baseTotal = rows * cols
            switch baseTotal {
            case ...4: return (3, 2)   // 6 pieces (4 * 1.5)
            case 5...6: return (3, 3)  // 9 pieces (6 * 1.5)
            case 7...9: return (5, 3)  // 15 pieces (~9 * 1.5)
            case 10...12: return (6, 3) // 18 pieces (12 * 1.5)
            case 13...16: return (6, 4) // 24 pieces (16 * 1.5)
            case 17...20: return (6, 5) // 30 pieces (20 * 1.5)
            default: return (6, 6)      // 36 pieces (~25 * 1.5)
            }
        }
    }

    func totalPieces(for difficulty: DifficultyMode) -> Int {
        let dims = gridDimensions(for: difficulty)
        return dims.rows * dims.cols
    }

    var totalPieces: Int { rows * cols }

    func title(for language: AppLanguage) -> String {
        language == .tr ? titleTR : titleEN
    }

    func backText(for language: AppLanguage) -> String {
        language == .tr ? backTextTR : backTextEN
    }

    /// Splits the botanical description into `count` balanced, readable chunks
    /// so each tile on the back face holds meaningful words even at ×1.5 (`Confused`) density.
    func textChunks(for language: AppLanguage, pieceCount: Int? = nil) -> [String] {
        let count = pieceCount ?? totalPieces
        var fullText = backText(for: language)

        var words = fullText
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)

        // If Confused mode has more tiles than words in the short poem, append botanical specimen colophon
        if words.count < count {
            let specimenTag = language == .tr
                ? "— \(titleTR) (\(latinName)) · Botanik Etüt No. \(String(format: "%03d", globalIndex))"
                : "— \(titleEN) (\(latinName)) · Botanical Study No. \(String(format: "%03d", globalIndex))"
            fullText += " " + specimenTag
            words = fullText
                .split(whereSeparator: { $0.isWhitespace })
                .map(String.init)
        }

        // If still fewer tokens than tiles (e.g. 36 tiles), split long words into hyphenated halves cleanly
        while words.count < count {
            if let longestIdx = words.indices.max(by: { words[$0].count < words[$1].count }),
               words[longestIdx].count >= 4 {
                let target = words[longestIdx]
                let mid = target.index(target.startIndex, offsetBy: target.count / 2)
                let firstHalf = String(target[..<mid]) + "-"
                let secondHalf = String(target[mid...])
                words.replaceSubrange(longestIdx...longestIdx, with: [firstHalf, secondHalf])
            } else {
                words.append("·")
            }
        }

        guard count > 0, !words.isEmpty else {
            return Array(repeating: "", count: max(1, count))
        }

        var chunks: [String] = []
        let base = words.count / count
        let remainder = words.count % count
        var cursor = 0

        for index in 0..<count {
            let take = base + (index < remainder ? 1 : 0)
            let slice = words[cursor..<(cursor + take)]
            chunks.append(slice.joined(separator: " "))
            cursor += take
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
