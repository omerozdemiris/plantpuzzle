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
        var indices = Array(0..<total)

        repeat {
            indices.shuffle()
        } while indices == Array(0..<total) && total > 1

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
        // Merge any pieces that happened to start adjacent in correct relative order
        _ = mergeMatchingNeighborsInGrid()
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

        // Snap to nearest hidden grid delta (dRow, dCol)
        var dCol = Int(round(rawDX / max(1, pieceSize.width)))
        var dRow = Int(round(rawDY / max(1, pieceSize.height)))

        // Clamp (dRow, dCol) so every piece in the dragged group stays inside [0..<activeRows] x [0..<activeCols]
        for p in pieces where p.groupID == groupID {
            guard let s = dragStartSlots[p.id] else { continue }
            if s.row + dRow < 0 { dRow = -s.row }
            if s.row + dRow >= activeRows { dRow = (activeRows - 1) - s.row }
            if s.col + dCol < 0 { dCol = -s.col }
            if s.col + dCol >= activeCols { dCol = (activeCols - 1) - s.col }
        }

        let didMoveSlot = (dRow != 0 || dCol != 0)
        var placedSuccessfully = false

        if didMoveSlot {
            placedSuccessfully = applyGridSwap(groupID: groupID, dRow: dRow, dCol: dCol)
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

        guard didMoveSlot && placedSuccessfully else {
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

    /// Moves `groupID` by `(dRow, dCol)` while keeping ALL merged groups 100% atomic & unbreakable.
    /// Displaced singleton pieces swap cleanly into vacated slots; if a merged group is displaced,
    /// it only moves as a complete rigid unit into vacated slots—otherwise the drop snaps back cleanly.
    private func applyGridSwap(groupID: UUID, dRow: Int, dCol: Int) -> Bool {
        let groupIndices = pieces.indices.filter { pieces[$0].groupID == groupID }
        var targetSlots: Set<Int> = []
        var vacatedSlots: [Int] = []

        for idx in groupIndices {
            let p = pieces[idx]
            let nr = p.slotRow + dRow
            let nc = p.slotCol + dCol
            guard nr >= 0, nr < activeRows, nc >= 0, nc < activeCols else { return false }
            targetSlots.insert(nr * activeCols + nc)
            vacatedSlots.append(p.slotRow * activeCols + p.slotCol)
        }

        // Identify every other group that has at least one piece in `targetSlots`
        let touchedGroupIDs = Set(
            pieces
                .filter { $0.groupID != groupID && targetSlots.contains($0.slotRow * activeCols + $0.slotCol) }
                .map(\.groupID)
        )

        // Include ALL members of every touched group so no merged group is ever split!
        let displacedIndices = pieces.indices.filter { touchedGroupIDs.contains(pieces[$0].groupID) }
        let openSlots = vacatedSlots.filter { !targetSlots.contains($0) }

        // Case 1: Only singletons are displaced (or 1-to-1 rigid swap matches openSlots)
        let allDisplacedAreSingletons = touchedGroupIDs.allSatisfy { tid in
            pieces.filter { $0.groupID == tid }.count == 1
        }

        if allDisplacedAreSingletons && displacedIndices.count == openSlots.count {
            for idx in groupIndices {
                pieces[idx].slotRow += dRow
                pieces[idx].slotCol += dCol
            }
            for (dIdx, slotCode) in zip(displacedIndices, openSlots) {
                pieces[dIdx].slotRow = slotCode / activeCols
                pieces[dIdx].slotCol = slotCode % activeCols
            }
            return true
        }

        // Case 2: At least one displaced group is a merged multi-piece unit.
        // Try shifting ALL displaced groups rigidly by (-dRow, -dCol) into the slots vacated by `groupID`.
        let openSlotSet = Set(openSlots)
        var displacedTargets: [(idx: Int, newRow: Int, newCol: Int)] = []

        for idx in displacedIndices {
            let p = pieces[idx]
            let nr = p.slotRow - dRow
            let nc = p.slotCol - dCol
            guard nr >= 0, nr < activeRows, nc >= 0, nc < activeCols else { return false }
            let code = nr * activeCols + nc
            // Must land inside a slot vacated by `groupID` (and not collide with any uninvolved group)
            guard openSlotSet.contains(code) else { return false }
            displacedTargets.append((idx, nr, nc))
        }

        // Verify all displaced pieces map to unique slots
        let uniqueDisplacedCodes = Set(displacedTargets.map { $0.newRow * activeCols + $0.newCol })
        guard uniqueDisplacedCodes.count == displacedTargets.count else { return false }

        for idx in groupIndices {
            pieces[idx].slotRow += dRow
            pieces[idx].slotCol += dCol
        }
        for move in displacedTargets {
            pieces[move.idx].slotRow = move.newRow
            pieces[move.idx].slotCol = move.newCol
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
