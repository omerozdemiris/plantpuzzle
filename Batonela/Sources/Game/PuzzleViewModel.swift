import CoreGraphics
import Foundation
import SwiftUI

struct PuzzlePiece: Identifiable {
    let id: Int
    let targetRow: Int
    let targetCol: Int
    var slotRow: Int
    var slotCol: Int
    var groupID: UUID
    var position: CGPoint // Center point in canvas coordinates
    var zIndex: Double
}

@MainActor
final class PuzzleViewModel: ObservableObject {
    let level: FlowerLevel
    let activeRows: Int
    let activeCols: Int
    let activeTotalPieces: Int

    private let audioEngine: StringChordEngine
    private let hapticManager: HapticManager

    @Published var pieces: [PuzzlePiece] = []
    @Published var isFlipped: Bool = false
    @Published var isCompleted: Bool = false
    @Published var movesCount: Int = 0
    @Published var hadMistake: Bool = false
    @Published var usedBackSide: Bool = false

    @Published private(set) var canvasSize: CGSize = .zero
    @Published private(set) var boardSize: CGSize = .zero
    @Published private(set) var pieceSize: CGSize = .zero

    private let edgeInset: CGFloat = 16
    private var dragStartPositions: [Int: CGPoint] = [:]
    private var dragStartSlots: [Int: (row: Int, col: Int)] = [:]
    private var topZIndex: Double = 10
    private var hasInitializedLayout = false

    init(
        level: FlowerLevel,
        difficulty: DifficultyMode,
        audioEngine: StringChordEngine,
        hapticManager: HapticManager
    ) {
        self.level = level
        let dims = level.gridDimensions(for: difficulty)
        self.activeRows = dims.rows
        self.activeCols = dims.cols
        self.activeTotalPieces = dims.rows * dims.cols
        self.audioEngine = audioEngine
        self.hapticManager = hapticManager
    }

    var mergedGroupCount: Int {
        guard !pieces.isEmpty else { return activeTotalPieces }
        return Set(pieces.map(\.groupID)).count
    }

    var settledPiecesCount: Int {
        max(1, activeTotalPieces - mergedGroupCount + 1)
    }

    var progressRatio: Double {
        let total = activeTotalPieces
        guard total > 1 else { return 1.0 }
        let merged = total - mergedGroupCount
        return Double(merged) / Double(total - 1)
    }

    func mergedEdges(for piece: PuzzlePiece) -> Edge.Set {
        if isCompleted { return .all }
        var set: Edge.Set = []
        for other in pieces where other.groupID == piece.groupID && other.id != piece.id {
            let dr = other.targetRow - piece.targetRow
            let dc = other.targetCol - piece.targetCol
            if dr == -1 && dc == 0 { set.insert(.top) }
            if dr == 1 && dc == 0 { set.insert(.bottom) }
            if dr == 0 && dc == -1 { set.insert(.leading) }
            if dr == 0 && dc == 1 { set.insert(.trailing) }
        }
        return set
    }

    func configureCanvas(size: CGSize) {
        guard size.width > 60, size.height > 60 else { return }
        let sizeChanged = abs(canvasSize.width - size.width) > 2 || abs(canvasSize.height - size.height) > 2
        guard !hasInitializedLayout || sizeChanged else { return }

        canvasSize = size

        let availableW = max(80, size.width - edgeInset * 2)
        let availableH = max(80, size.height - edgeInset * 2)
        let maxW = availableW * 0.84
        let maxH = availableH * 0.84
        let targetAspect: CGFloat = 4.0 / 5.0

        let boardW: CGFloat
        let boardH: CGFloat
        if maxW / maxH > targetAspect {
            boardH = maxH
            boardW = boardH * targetAspect
        } else {
            boardW = maxW
            boardH = boardW / targetAspect
        }

        boardSize = CGSize(width: boardW, height: boardH)
        pieceSize = CGSize(
            width: boardW / CGFloat(activeCols),
            height: boardH / CGFloat(activeRows)
        )

        if !hasInitializedLayout {
            hasInitializedLayout = true
            setupShuffledPieces()
        } else {
            // Re-align every piece cleanly to its current hidden grid slot on rotation/resize
            syncAllPositionsToSlots()
        }
    }

    func resetPuzzle() {
        isCompleted = false
        isFlipped = false
        movesCount = 0
        hadMistake = false
        usedBackSide = false
        topZIndex = 10
        dragStartPositions.removeAll()
        dragStartSlots.removeAll()
        setupShuffledPieces()
    }

    func toggleFlip(reduceMotion: Bool) {
        guard level.allowsFlip else { return }
        if reduceMotion {
            isFlipped.toggle()
        } else {
            withAnimation(.easeInOut(duration: 0.45)) {
                isFlipped.toggle()
            }
        }
        if isFlipped && !isCompleted {
            usedBackSide = true
        }
    }

    // MARK: - Hidden Grid Geometry

    private func centerPoint(forSlotRow row: Int, col: Int) -> CGPoint {
        let originX = canvasSize.width / 2 - boardSize.width / 2 + pieceSize.width / 2
        let originY = canvasSize.height / 2 - boardSize.height / 2 + pieceSize.height / 2
        return CGPoint(
            x: originX + CGFloat(col) * pieceSize.width,
            y: originY + CGFloat(row) * pieceSize.height
        )
    }

    private func syncAllPositionsToSlots() {
        for i in pieces.indices {
            pieces[i].position = centerPoint(forSlotRow: pieces[i].slotRow, col: pieces[i].slotCol)
        }
    }

    private func setupShuffledPieces() {
        let total = activeTotalPieces
        let indices = generateThoroughlyScrambledIndices(total: total, rows: activeRows, cols: activeCols)

        var newPieces: [PuzzlePiece] = []
        for slotIdx in 0..<total {
            let pieceID = indices[slotIdx]
            let targetRow = pieceID / activeCols
            let targetCol = pieceID % activeCols

            let slotRow = slotIdx / activeCols
            let slotCol = slotIdx % activeCols

            newPieces.append(
                PuzzlePiece(
                    id: pieceID,
                    targetRow: targetRow,
                    targetCol: targetCol,
                    slotRow: slotRow,
                    slotCol: slotCol,
                    groupID: UUID(),
                    position: centerPoint(forSlotRow: slotRow, col: slotCol),
                    zIndex: Double(slotIdx)
                )
            )
        }
        pieces = newPieces
    }

    /// Generates a permutation with 0 pieces in their home slot and 0 pre-adjacent matching neighbors
    /// (for all grids with >= 4 pieces) so every puzzle starts genuinely scrambled.
    private func generateThoroughlyScrambledIndices(total: Int, rows: Int, cols: Int) -> [Int] {
        guard total > 1 else { return [0] }
        if total == 3 && rows == 3 && cols == 1 {
            // Best possible 3-strip scrambles with 0 fixed points
            return Bool.random() ? [1, 2, 0] : [2, 0, 1]
        }

        var bestIndices = Array(0..<total)
        var bestScore = Int.max

        for _ in 0..<400 {
            var candidate = Array(0..<total)
            candidate.shuffle()

            var fixedPoints = 0
            var adjacentMatches = 0

            for slotIdx in 0..<total {
                let pieceID = candidate[slotIdx]
                if pieceID == slotIdx {
                    fixedPoints += 1
                }

                let sr = slotIdx / cols
                let sc = slotIdx % cols
                let tr = pieceID / cols
                let tc = pieceID % cols

                // Check right neighbor
                if sc + 1 < cols {
                    let rightPiece = candidate[slotIdx + 1]
                    if (rightPiece / cols) == tr && (rightPiece % cols) == tc + 1 {
                        adjacentMatches += 1
                    }
                }
                // Check bottom neighbor
                if sr + 1 < rows {
                    let bottomPiece = candidate[slotIdx + cols]
                    if (bottomPiece / cols) == tr + 1 && (bottomPiece % cols) == tc {
                        adjacentMatches += 1
                    }
                }
            }

            let score = fixedPoints * 10 + adjacentMatches
            if score == 0 {
                return candidate
            }
            if score < bestScore {
                bestScore = score
                bestIndices = candidate
            }
        }
        return bestIndices
    }

    // MARK: - Drag & Auto-Alignment

    func beginDrag(pieceID: Int) {
        guard !isCompleted else { return }
        guard let dragged = pieces.first(where: { $0.id == pieceID }) else { return }

        if dragStartPositions.isEmpty {
            hapticManager.prepare()
            hapticManager.piecePickedUp()
            topZIndex += 1
            for i in pieces.indices where pieces[i].groupID == dragged.groupID {
                dragStartPositions[pieces[i].id] = pieces[i].position
                dragStartSlots[pieces[i].id] = (pieces[i].slotRow, pieces[i].slotCol)
                pieces[i].zIndex = topZIndex
            }
        }
    }

    func updateDrag(pieceID: Int, translation: CGSize) {
        guard !isCompleted else { return }
        if dragStartPositions.isEmpty {
            beginDrag(pieceID: pieceID)
        }
        guard let dragged = pieces.first(where: { $0.id == pieceID }) else { return }

        // Keep dragged group strictly inside the hidden board/tuval bounds
        let boardLeft = canvasSize.width / 2 - boardSize.width / 2 + pieceSize.width / 2 - 10
        let boardRight = canvasSize.width / 2 + boardSize.width / 2 - pieceSize.width / 2 + 10
        let boardTop = canvasSize.height / 2 - boardSize.height / 2 + pieceSize.height / 2 - 10
        let boardBottom = canvasSize.height / 2 + boardSize.height / 2 - pieceSize.height / 2 + 10

        var dx = translation.width
        var dy = translation.height

        for piece in pieces where piece.groupID == dragged.groupID {
            guard let start = dragStartPositions[piece.id] else { continue }
            if start.x + dx < boardLeft { dx = boardLeft - start.x }
            if start.x + dx > boardRight { dx = boardRight - start.x }
            if start.y + dy < boardTop { dy = boardTop - start.y }
            if start.y + dy > boardBottom { dy = boardBottom - start.y }
        }

        for i in pieces.indices where pieces[i].groupID == dragged.groupID {
            if let start = dragStartPositions[pieces[i].id] {
                pieces[i].position = CGPoint(x: start.x + dx, y: start.y + dy)
            }
        }
    }

    func endDrag(pieceID: Int, reduceMotion: Bool) {
        defer {
            dragStartPositions.removeAll()
            dragStartSlots.removeAll()
        }
        guard !isCompleted else { return }
        guard let dragged = pieces.first(where: { $0.id == pieceID }),
              let startPos = dragStartPositions[pieceID] else { return }

        let groupID = dragged.groupID
        let rawDX = dragged.position.x - startPos.x
        let rawDY = dragged.position.y - startPos.y

        // Preferred target delta from user's release point
        let idealDCol = rawDX / max(1, pieceSize.width)
        let idealDRow = rawDY / max(1, pieceSize.height)
        let movedNoticeably = abs(idealDCol) > 0.35 || abs(idealDRow) > 0.35

        // Build candidate (dRow, dCol) grid offsets sorted by proximity to user's release point,
        // so dragging a multi-piece group over another multi-piece group seamlessly finds the nearest valid rigid swap!
        var candidates: [(dRow: Int, dCol: Int, dist: Double)] = []
        for rOff in -(activeRows - 1)...(activeRows - 1) {
            for cOff in -(activeCols - 1)...(activeCols - 1) {
                if rOff == 0 && cOff == 0 { continue }
                // Verify the dragged group stays within [0..<activeRows] x [0..<activeCols]
                let fitsInGrid = pieces.allSatisfy { p in
                    guard p.groupID == groupID, let s = dragStartSlots[p.id] else { return true }
                    let nr = s.row + rOff
                    let nc = s.col + cOff
                    return nr >= 0 && nr < activeRows && nc >= 0 && nc < activeCols
                }
                guard fitsInGrid else { continue }
                let dist = hypot(Double(cOff) - Double(idealDCol), Double(rOff) - Double(idealDRow))
                candidates.append((rOff, cOff, dist))
            }
        }
        candidates.sort { $0.dist < $1.dist }

        var placedSuccessfully = false
        if movedNoticeably {
            for cand in candidates {
                // Only accept reasonably close candidates unless it's a 1D/narrow swap
                if applyRigidGridPlacement(groupID: groupID, dRow: cand.dRow, dCol: cand.dCol) {
                    placedSuccessfully = true
                    break
                }
            }
        }

        let applySnapAnimation = {
            self.syncAllPositionsToSlots()
        }

        if reduceMotion {
            applySnapAnimation()
        } else {
            withAnimation(.easeInOut(duration: 0.20)) {
                applySnapAnimation()
            }
        }

        guard movedNoticeably && placedSuccessfully else {
            return
        }

        movesCount += 1
        let newlyMerged = mergeMatchingNeighborsInGrid()
        hapticManager.pieceDropped(didMerge: newlyMerged)

        if isPuzzleSolved() {
            completePuzzle(reduceMotion: reduceMotion)
        } else if newlyMerged {
            audioEngine.playPositiveArpeggio(progressRatio: progressRatio)
        } else {
            hadMistake = true
            audioEngine.playNegativeArpeggio()
        }
    }

    /// Places `groupID` at `(slotRow + dRow, slotCol + dCol)` while keeping ALL merged groups 100% rigid and unbreakable.
    /// Other displaced multi-piece groups are shifted rigidly to the nearest free grid region,
    /// and any remaining singletons fill the open slots cleanly.
    private func applyRigidGridPlacement(groupID: UUID, dRow: Int, dCol: Int) -> Bool {
        let groupIndices = pieces.indices.filter { pieces[$0].groupID == groupID }
        var occupiedByPrimary: Set<Int> = []
        var primaryNewSlots: [(idx: Int, row: Int, col: Int)] = []

        for idx in groupIndices {
            let p = pieces[idx]
            let nr = p.slotRow + dRow
            let nc = p.slotCol + dCol
            guard nr >= 0, nr < activeRows, nc >= 0, nc < activeCols else { return false }
            occupiedByPrimary.insert(nr * activeCols + nc)
            primaryNewSlots.append((idx, nr, nc))
        }

        // Group all OTHER pieces by their groupID
        var otherGroupsMap: [UUID: [Int]] = [:]
        for idx in pieces.indices where pieces[idx].groupID != groupID {
            otherGroupsMap[pieces[idx].groupID, default: []].append(idx)
        }

        // Separate multi-piece rigid groups from singletons; place larger rigid groups first
        let multiGroups = otherGroupsMap.values.filter { $0.count > 1 }.sorted { $0.count > $1.count }
        let singletonIndices = otherGroupsMap.values.filter { $0.count == 1 }.flatMap { $0 }

        var occupied = occupiedByPrimary
        var plannedMoves: [(idx: Int, row: Int, col: Int)] = primaryNewSlots

        // Place each multi-piece group rigidly: prefer keeping its current position if free,
        // otherwise try (-dRow, -dCol) swap, otherwise nearest valid rigid offset in grid.
        for memberIndices in multiGroups {
            let currentCollides = memberIndices.contains { idx in
                occupied.contains(pieces[idx].slotRow * activeCols + pieces[idx].slotCol)
            }

            if !currentCollides {
                for idx in memberIndices {
                    let p = pieces[idx]
                    occupied.insert(p.slotRow * activeCols + p.slotCol)
                    plannedMoves.append((idx, p.slotRow, p.slotCol))
                }
                continue
            }

            // Build candidate offsets for this displaced rigid group: prefer exact inverse (-dRow, -dCol) first
            var offsets: [(dr: Int, dc: Int, dist: Double)] = []
            for rOff in -(activeRows - 1)...(activeRows - 1) {
                for cOff in -(activeCols - 1)...(activeCols - 1) {
                    if rOff == 0 && cOff == 0 { continue }
                    let isInverse = (rOff == -dRow && cOff == -dCol)
                    let dist = isInverse ? -1.0 : hypot(Double(cOff), Double(rOff))
                    offsets.append((rOff, cOff, dist))
                }
            }
            offsets.sort { $0.dist < $1.dist }

            var placedThisGroup = false
            for off in offsets {
                var valid = true
                var proposed: [(idx: Int, row: Int, col: Int, code: Int)] = []
                for idx in memberIndices {
                    let nr = pieces[idx].slotRow + off.dr
                    let nc = pieces[idx].slotCol + off.dc
                    let code = nr * activeCols + nc
                    if nr < 0 || nr >= activeRows || nc < 0 || nc >= activeCols || occupied.contains(code) {
                        valid = false
                        break
                    }
                    proposed.append((idx, nr, nc, code))
                }
                if valid {
                    for item in proposed {
                        occupied.insert(item.code)
                        plannedMoves.append((item.idx, item.row, item.col))
                    }
                    placedThisGroup = true
                    break
                }
            }

            if !placedThisGroup {
                return false
            }
        }

        // Finally, place singletons: keep stationary if free, otherwise assign nearest open slot
        var displacedSingletons: [Int] = []
        for idx in singletonIndices {
            let code = pieces[idx].slotRow * activeCols + pieces[idx].slotCol
            if !occupied.contains(code) {
                occupied.insert(code)
                plannedMoves.append((idx, pieces[idx].slotRow, pieces[idx].slotCol))
            } else {
                displacedSingletons.append(idx)
            }
        }

        var openSlotCodes: [Int] = []
        for r in 0..<activeRows {
            for c in 0..<activeCols {
                let code = r * activeCols + c
                if !occupied.contains(code) {
                    openSlotCodes.append(code)
                }
            }
        }

        guard openSlotCodes.count == displacedSingletons.count else { return false }

        for idx in displacedSingletons {
            let p = pieces[idx]
            // Pick closest open slot to this singleton's current position
            let bestOpen = openSlotCodes.enumerated().min { a, b in
                let ar = a.element / activeCols, ac = a.element % activeCols
                let br = b.element / activeCols, bc = b.element % activeCols
                return hypot(Double(ac - p.slotCol), Double(ar - p.slotRow)) <
                       hypot(Double(bc - p.slotCol), Double(br - p.slotRow))
            }
            guard let chosen = bestOpen else { return false }
            openSlotCodes.remove(at: chosen.offset)
            plannedMoves.append((idx, chosen.element / activeCols, chosen.element % activeCols))
        }

        // Commit all planned moves atomically
        for move in plannedMoves {
            pieces[move.idx].slotRow = move.row
            pieces[move.idx].slotCol = move.col
        }
        return true
    }

    /// Scans the hidden grid and merges any orthogonal neighbors whose `(slotRow, slotCol)`
    /// relative offset matches their true `(targetRow, targetCol)` relative offset.
    @discardableResult
    private func mergeMatchingNeighborsInGrid() -> Bool {
        var didMerge = false
        var changed = true

        while changed {
            changed = false
            for i in pieces.indices {
                for j in pieces.indices where i < j {
                    let a = pieces[i]
                    let b = pieces[j]
                    guard a.groupID != b.groupID else { continue }

                    let tdr = a.targetRow - b.targetRow
                    let tdc = a.targetCol - b.targetCol
                    guard abs(tdr) + abs(tdc) == 1 else { continue }

                    let sdr = a.slotRow - b.slotRow
                    let sdc = a.slotCol - b.slotCol

                    if sdr == tdr && sdc == tdc {
                        let keepID = a.groupID
                        let dropID = b.groupID
                        for k in pieces.indices where pieces[k].groupID == dropID {
                            pieces[k].groupID = keepID
                        }
                        didMerge = true
                        changed = true
                    }
                }
            }
        }
        return didMerge
    }

    private func isPuzzleSolved() -> Bool {
        pieces.allSatisfy { $0.slotRow == $0.targetRow && $0.slotCol == $0.targetCol }
    }

    private func completePuzzle(reduceMotion: Bool) {
        isCompleted = true
        let applyCompletion = {
            self.isFlipped = false
            self.syncAllPositionsToSlots()
        }

        if reduceMotion {
            applyCompletion()
        } else {
            withAnimation(.easeInOut(duration: 0.45)) {
                applyCompletion()
            }
        }

        audioEngine.playCompletionCadence()
    }
}
