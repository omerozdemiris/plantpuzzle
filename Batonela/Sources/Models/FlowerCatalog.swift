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
    /// Relative path inside `Artworks/` (e.g. `01_simple_petals/tulip.png`) discovered at runtime.
    var artworkRelativePath: String?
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
            case ...4: return (3, 2)    // 6 pieces (4 * 1.5)
            case 5...6: return (3, 3)   // 9 pieces (6 * 1.5)
            case 7...9: return (5, 3)   // 15 pieces (~9 * 1.5)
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

    func textChunks(for language: AppLanguage, pieceCount: Int? = nil) -> [String] {
        let count = pieceCount ?? totalPieces
        var fullText = backText(for: language)

        var words = fullText
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)

        if words.count < count {
            let specimenTag = language == .tr
                ? "— \(titleTR) (\(latinName)) · Botanik Etüt No. \(String(format: "%03d", globalIndex))"
                : "— \(titleEN) (\(latinName)) · Botanical Study No. \(String(format: "%03d", globalIndex))"
            fullText += " " + specimenTag
            words = fullText
                .split(whereSeparator: { $0.isWhitespace })
                .map(String.init)
        }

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

/// Optional sidecar JSON that can be dropped next to an artwork (`$artworkname.json`) without touching code.
private struct SidecarArtworkMetadata: Codable {
    let titleEN: String?
    let titleTR: String?
    let latinName: String?
    let backTextEN: String?
    let backTextTR: String?
}

/// Optional folder-level `group.json` that can be dropped inside `$levelnumber_$levelnameslug/` without touching code.
private struct SidecarGroupMetadata: Codable {
    let titleEN: String?
    let titleTR: String?
    let subtitleEN: String?
    let subtitleTR: String?
    let iapProductID: String?
}

/// Zero-Code Dynamic Botanical Discovery Engine:
/// Scans `Bundle.main/Artworks/$levelnumber_$levelnameslug/$artworkname.png` at runtime.
/// - Any newly added folder & `.png` files automatically become playable albums & levels upon Archive/Build.
/// - Enriches known slugs from `BotanicalCatalog.json` or optional sidecar `.json` files,
///   and automatically generates clean titles, grid progressions, and poetic botanical notes for brand-new `.png` files!
enum FlowerCatalog {
    static let groups: [FlowerGroup] = discoverDynamicCatalog()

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

    // MARK: - Dynamic Filesystem Scanner

    private static func discoverDynamicCatalog() -> [FlowerGroup] {
        let referencePayload = loadReferenceJSON()
        var refGroupByID: [String: FlowerGroup] = [:]
        var refLevelByKey: [String: FlowerLevel] = [:]
        var refLevelOrderInGroup: [String: [String: Int]] = [:]

        for group in referencePayload {
            refGroupByID[group.id] = group
            var orderMap: [String: Int] = [:]
            for (idx, lvl) in group.levels.enumerated() {
                refLevelByKey[lvl.artworkName.lowercased()] = lvl
                orderMap[lvl.artworkName.lowercased()] = idx
            }
            refLevelOrderInGroup[group.id] = orderMap
        }

        let fm = FileManager.default
        guard let artworksRoot = Bundle.main.resourceURL?.appendingPathComponent("Artworks"),
              let folderURLs = try? fm.contentsOfDirectory(
                  at: artworksRoot,
                  includingPropertiesForKeys: [.isDirectoryKey],
                  options: [.skipsHiddenFiles]
              ) else {
            return referencePayload
        }

        // Filter directories and sort by `$levelnumber` prefix (e.g. `01_simple_petals`, `21_autumn_leaves`)
        let parsedFolders: [(url: URL, folderName: String, number: Int, slug: String)] = folderURLs.compactMap { url in
            let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            guard isDir else { return nil }
            let name = url.lastPathComponent
            let (num, slug) = parseNumberAndSlug(from: name)
            return (url, name, num, slug)
        }
        .sorted { lhs, rhs in
            if lhs.number != rhs.number {
                return lhs.number < rhs.number
            }
            return lhs.folderName.localizedStandardCompare(rhs.folderName) == .orderedAscending
        }

        let supportedExtensions: Set<String> = ["png", "jpg", "jpeg", "webp"]
        var discoveredGroups: [FlowerGroup] = []
        var globalCounter = 0

        for folder in parsedFolders {
            guard let fileURLs = try? fm.contentsOfDirectory(
                at: folder.url,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            ) else {
                continue
            }

            let imageFiles = fileURLs.filter {
                supportedExtensions.contains($0.pathExtension.lowercased())
            }
            // Skip empty folders that do not have any artwork files yet
            guard !imageFiles.isEmpty else { continue }

            let catalogOrder = refLevelOrderInGroup[folder.folderName] ?? [:]

            let sortedImages = imageFiles.sorted { a, b in
                let stemA = a.deletingPathExtension().lastPathComponent
                let stemB = b.deletingPathExtension().lastPathComponent
                let (_, cleanA) = parseOptionalOrderAndSlug(from: stemA)
                let (_, cleanB) = parseOptionalOrderAndSlug(from: stemB)

                let (explicitNumA, _) = parseOptionalOrderAndSlug(from: stemA)
                let (explicitNumB, _) = parseOptionalOrderAndSlug(from: stemB)

                if let nA = explicitNumA, let nB = explicitNumB, nA != nB {
                    return nA < nB
                }
                if let cA = catalogOrder[cleanA.lowercased()], let cB = catalogOrder[cleanB.lowercased()], cA != cB {
                    return cA < cB
                }
                if catalogOrder[cleanA.lowercased()] != nil && catalogOrder[cleanB.lowercased()] == nil {
                    return true
                }
                if catalogOrder[cleanA.lowercased()] == nil && catalogOrder[cleanB.lowercased()] != nil {
                    return false
                }
                return stemA.localizedStandardCompare(stemB) == .orderedAscending
            }

            let groupOrderIndex = discoveredGroups.count
            let refGroup = refGroupByID[folder.folderName]
            let sidecarGroup = loadSidecarGroup(in: folder.url)

            let groupTitleEN = sidecarGroup?.titleEN ?? refGroup?.titleEN ?? humanizeSlug(folder.slug)
            let groupTitleTR = sidecarGroup?.titleTR ?? refGroup?.titleTR ?? humanizeSlug(folder.slug)
            let groupSubEN = sidecarGroup?.subtitleEN ?? refGroup?.subtitleEN ?? "Botanical watercolor collection"
            let groupSubTR = sidecarGroup?.subtitleTR ?? refGroup?.subtitleTR ?? "Suluboya botanik koleksiyonu"

            let computedIAP: String? = {
                if groupOrderIndex == 0 { return nil }
                if let custom = sidecarGroup?.iapProductID { return custom }
                if let existing = refGroup?.iapProductID { return existing }
                return String(format: "com.omerozdemir.batonela.section.%02d", folder.number)
            }()

            var builtLevels: [FlowerLevel] = []

            for (idxInFolder, imgURL) in sortedImages.enumerated() {
                globalCounter += 1
                let rawStem = imgURL.deletingPathExtension().lastPathComponent
                let (_, cleanSlug) = parseOptionalOrderAndSlug(from: rawStem)
                let lookupKey = cleanSlug.lowercased()

                let refLevel = refLevelByKey[lookupKey]
                let sidecarLevel = loadSidecarArtwork(for: imgURL)
                let relativePath = "\(folder.folderName)/\(imgURL.lastPathComponent)"

                // Deterministic difficulty progression computed automatically by position!
                let autoDims = baseGridDimensions(
                    globalIndex: globalCounter,
                    groupOrder: groupOrderIndex,
                    indexInGroup: idxInFolder
                )

                let humanized = humanizeSlug(cleanSlug)
                let tEN = sidecarLevel?.titleEN ?? refLevel?.titleEN ?? humanized
                let tTR = sidecarLevel?.titleTR ?? refLevel?.titleTR ?? humanized
                let latin = sidecarLevel?.latinName ?? refLevel?.latinName ?? "Flora botanica · \(String(format: "%02d", globalCounter))"

                let fallbackNotes = autoGeneratedBotanicalNotes(
                    titleEN: tEN,
                    titleTR: tTR,
                    seed: globalCounter
                )

                let bEN = sidecarLevel?.backTextEN ?? refLevel?.backTextEN ?? fallbackNotes.en
                let bTR = sidecarLevel?.backTextTR ?? refLevel?.backTextTR ?? fallbackNotes.tr

                // Unique ID: keep existing ID if matched so user save progress stays intact across updates!
                let uniqueID = refLevel?.id ?? "\(folder.folderName)__\(cleanSlug)"

                builtLevels.append(
                    FlowerLevel(
                        id: uniqueID,
                        groupID: folder.folderName,
                        globalIndex: globalCounter,
                        artworkName: rawStem,
                        artworkRelativePath: relativePath,
                        rows: autoDims.rows,
                        cols: autoDims.cols,
                        allowsFlip: globalCounter >= 4,
                        titleEN: tEN,
                        titleTR: tTR,
                        latinName: latin,
                        backTextEN: bEN,
                        backTextTR: bTR
                    )
                )
            }

            discoveredGroups.append(
                FlowerGroup(
                    id: folder.folderName,
                    order: groupOrderIndex,
                    titleEN: groupTitleEN,
                    titleTR: groupTitleTR,
                    subtitleEN: groupSubEN,
                    subtitleTR: groupSubTR,
                    iapProductID: computedIAP,
                    levels: builtLevels
                )
            )
        }

        return discoveredGroups.isEmpty ? referencePayload : discoveredGroups
    }

    // MARK: - Automatic Progression Curve

    /// Computes `Normal` mode `(rows, cols)` automatically for any number of folders & artworks.
    /// `Relax`, `Difficult`, and `Confused (×1.5)` automatically transform these base dimensions!
    private static func baseGridDimensions(
        globalIndex: Int,
        groupOrder: Int,
        indexInGroup: Int
    ) -> (rows: Int, cols: Int) {
        if globalIndex == 1 { return (3, 1) }
        if globalIndex == 2 { return (4, 1) }
        if globalIndex == 3 { return (2, 2) }
        if globalIndex <= 5 { return (3, 2) }

        // Smooth progression across albums AND within each album (1 -> N)
        let complexityScore = groupOrder * 2 + (indexInGroup / 3)
        switch complexityScore {
        case 0...2: return (3, 3)   // 9 pieces
        case 3...6: return (4, 3)   // 12 pieces
        case 7...13: return (4, 4)  // 16 pieces
        case 14...22: return (5, 4) // 20 pieces
        default: return (5, 5)      // 25 pieces (scales to 6x6 = 36 in Confused!)
        }
    }

    // MARK: - Slug Parsers & Fallbacks

    /// Parses `$levelnumber_$levelnameslug` (e.g. `01_simple_petals` -> `(1, "simple_petals")`)
    private static func parseNumberAndSlug(from folderName: String) -> (Int, String) {
        let parts = folderName.split(separator: "_", maxSplits: 1).map(String.init)
        if parts.count == 2, let num = Int(parts[0]) {
            return (num, parts[1])
        }
        return (999, folderName)
    }

    /// Parses optional numeric prefix on artwork files (e.g. `03_red_maple` -> `(3, "red_maple")`, `tulip` -> `(nil, "tulip")`)
    private static func parseOptionalOrderAndSlug(from fileStem: String) -> (Int?, String) {
        let parts = fileStem.split(separator: "_", maxSplits: 1).map(String.init)
        if parts.count == 2, let num = Int(parts[0]) {
            return (num, parts[1])
        }
        return (nil, fileStem)
    }

    private static func humanizeSlug(_ slug: String) -> String {
        slug
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .split(whereSeparator: { $0.isWhitespace })
            .map { word in
                guard let first = word.first else { return "" }
                return String(first).uppercased() + word.dropFirst().lowercased()
            }
            .joined(separator: " ")
    }

    private static func autoGeneratedBotanicalNotes(
        titleEN: String,
        titleTR: String,
        seed: Int
    ) -> (en: String, tr: String) {
        let templatesEN = [
            "\(titleEN) unfolds its delicate watercolor form in quiet light, carrying the calm rhythm of living foliage across textured paper.",
            "Painted in soft washes of pigment and water, \(titleEN) reveals balanced veins and gentle botanical grace in morning stillness.",
            "Each leaf and petal of \(titleEN) holds patient seasonal harmony, resting quietly like a pressed study in a sunlit herbarium.",
            "\(titleEN) gathers warm light along its contours, tracing nature's quiet geometry from slender stem to outer edge."
        ]
        let templatesTR = [
            "\(titleTR), dokulu kağıt üzerinde sakin ışıkla açılır ve canlı yaprakların dingin ritmini her fırça izinde taşır.",
            "Su ve pigmentin yumuşak geçişleriyle betimlenen \(titleTR), sabah sessizliğinde dengeli damarlarını ve doğal zarafetini gösterir.",
            "\(titleTR) üzerindeki her yaprak ve kıvrım mevsimlerin sabırlı uyumunu saklar, güneşli bir herbaryum etüdü gibi huzurla durur.",
            "\(titleTR) ince gövdesinden uç kenarlarına dek sıcak ışığı toplar, doğanın sessiz geometrisini suluboya dokusuyla izler."
        ]
        let idx = abs(seed) % templatesEN.count
        return (templatesEN[idx], templatesTR[idx])
    }

    private static func loadReferenceJSON() -> [FlowerGroup] {
        guard let url = Bundle.main.url(forResource: "BotanicalCatalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(BotanicalCatalogPayload.self, from: data) else {
            return []
        }
        return decoded.groups
    }

    private static func loadSidecarGroup(in folderURL: URL) -> SidecarGroupMetadata? {
        let metaURL = folderURL.appendingPathComponent("group.json")
        guard let data = try? Data(contentsOf: metaURL) else { return nil }
        return try? JSONDecoder().decode(SidecarGroupMetadata.self, from: data)
    }

    private static func loadSidecarArtwork(for imageURL: URL) -> SidecarArtworkMetadata? {
        let jsonURL = imageURL.deletingPathExtension().appendingPathExtension("json")
        guard let data = try? Data(contentsOf: jsonURL) else { return nil }
        return try? JSONDecoder().decode(SidecarArtworkMetadata.self, from: data)
    }
}
